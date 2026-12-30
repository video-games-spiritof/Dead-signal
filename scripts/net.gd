extends Node
## Multiplayer (autoload "Net"): host + up to 2 friends over direct IP (ENet).
##
## Model: the host is authoritative. It simulates the area the team is in
## (see Game.refresh_hosting) and runs every player from their inputs. Clients build the
## same maps from the shared seed, send their inputs, and display "puppets" driven by:
##   - snapshots (up to 20 Hz, unreliable): players, monsters, wolves, computer, boss. Each friend is only sent
##     what changed since his last ones (Sent)
##   - events (reliable, per area): spawns / deaths / pickups / effects / sounds / messages
##   - a full dump when they start viewing an area (dead monsters stay dead, etc.)
## The team is always in the same area: the metro only leaves once everyone still alive is in it (request_ride);
## those already inside look at the others meanwhile. A player who
## drops is *down*: teammates have BLEED_TIME s to hold Interact next to them for REVIVE_TIME s
## (World._tick_revives), which brings them back at half health. Otherwise they die for good and
## spectate a living friend for the rest of the run (riding the subway no longer brings them back).
## Offline (solo), everything here is a no-op and Net.is_host() is true.

signal lobby_changed
signal connection_failed(reason: String)

const BUILD := "dev"  ## which version this is: tools/stamp_build.sh writes it in the exported games. Friends need the same
const PORT := 24680
const MAX_CLIENTS := 2
const SNAP_RATE := 0.05

var online := false
var my_id := 1
## peer -> {"name", "char", "prog" (Game.shared_progress: key halves, unlocks, perks), "area", "view", "dead", "down", "gone", "spectate", "ride", "hp", "mhp"}
## ride: he's in the metro, waiting for the others to go there ("" = he isn't)
## dead: not standing (down or gone); down: seconds left to be revived (0 = not down);
## gone: died for good this run
var players: Dictionary = {}
var my_name := "Player"
var _snap_t := 0.0
var _global_dirty := false
var _global_t := 0.0
var _sent: Dictionary = {}  ## host: friend -> Sent, once he has the area's dump
var _told: Dictionary = {}  ## host: friend -> {part of the shared state: hash of what he was last told}
var _global: Dictionary = {}  ## client: the shared state, put together from the parts received
var _input_last := PackedByteArray()
var _input_same := 0  ## ticks since the controls changed
var _client_area_ready := ""  ## client: area whose dump has been applied
var invite: Invite  ## invite codes: UPnP + relay server
var _joining := false  ## client: trying addresses, failures are handled by `invite`


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	invite = Invite.new()
	add_child(invite)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connect_failed)
	multiplayer.server_disconnected.connect(_on_server_lost)
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_build
	api.peer_authenticating.connect(_say_build)
	api.peer_authentication_failed.connect(_on_no_build)


func _say_build(id: int) -> void:
	(multiplayer as SceneMultiplayer).send_auth(id, BUILD.to_utf8_buffer())


## Both sides tell each other their build before anything else, even hello: two versions don't have the same messages.
func _on_build(id: int, data: PackedByteArray) -> void:
	var theirs := data.get_string_from_utf8().left(12)
	if theirs == BUILD:
		(multiplayer as SceneMultiplayer).complete_auth(id)
	elif id == 1:
		join_failed.call_deferred("You and the host have different versions (yours: %s, theirs: %s).\nBoth of you should download the latest one." % [BUILD, theirs])
	else:
		invite.status.emit("A friend tried to join with another version (yours: %s, theirs: %s).\nBoth of you should download the latest one." % [BUILD, theirs])


## a version from before this check never says which it is
func _on_no_build(id: int) -> void:
	if id == 1 and online:
		join_failed.call_deferred("The host has another version of the game.\nBoth of you should download the latest one.")


func is_host() -> bool:
	return not online or multiplayer.is_server()


# ------------------------------------------------------------------ lobby
func host_game(player_name: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip("0.0.0.0")  # plain IPv4: the default dual-stack socket fails where IPv6 is off
	var err := peer.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		return err
	_squeeze(peer)
	multiplayer.multiplayer_peer = peer
	online = true
	my_id = 1
	my_name = player_name
	players = {1: _new_player(player_name, Game.character, Game.shared_progress())}
	lobby_changed.emit()
	invite.start_host()
	return OK


## `address` is an invite code, an IP or a host name.
func join_game(address: String, player_name: String) -> Error:
	my_name = player_name
	invite.join(address)
	return OK


## invite: try this client connection (replaces any previous attempt)
func use_peer(peer: ENetMultiplayerPeer) -> void:
	drop_peer()
	_squeeze(peer)
	multiplayer.multiplayer_peer = peer
	online = true
	_joining = true


## packets are compressed (both sides have to agree)
func _squeeze(peer: ENetMultiplayerPeer) -> void:
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)


func drop_peer() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	online = false


func join_failed(reason: String) -> void:
	leave()
	connection_failed.emit(reason)


func leave() -> void:
	invite.stop()
	_joining = false
	if online:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	online = false
	my_id = 1
	players = {}
	_client_area_ready = ""


## lobby: my character / name changed
func update_me(player_name: String, char_id: String) -> void:
	my_name = player_name
	if not online:
		return
	if is_host():
		players[1]["name"] = _own_name(player_name, 1)
		players[1]["char"] = char_id
		players[1]["prog"] = Game.shared_progress()
		_h_lobby.rpc(players)
		lobby_changed.emit()
	elif not _joining:
		_c_hello.rpc_id(1, player_name, char_id, Game.shared_progress())


func _new_player(player_name: String, char_id: String, prog: Dictionary) -> Dictionary:
	return {"name": player_name, "char": char_id, "prog": prog, "area": "dormitory", "view": "dormitory",
		"dead": false, "down": 0.0, "gone": false, "spectate": 0, "ride": "", "hp": 0.0, "mhp": 0.0}


func _on_connected() -> void:
	_joining = false
	my_id = multiplayer.get_unique_id()
	_c_hello.rpc_id(1, my_name, Game.character, Game.shared_progress())


func _on_connect_failed() -> void:
	if _joining:
		return  # invite tries the next way in
	leave()
	connection_failed.emit("Could not reach the host.")


func _on_peer_connected(_id: int) -> void:
	pass  # the client introduces itself with _c_hello


## the window closes: the friends are told, and the router's port is given back
func _exit_tree() -> void:
	leave()


func _on_peer_disconnected(id: int) -> void:
	if not is_host() or not players.has(id):
		return
	var area := str(players[id]["area"])
	players.erase(id)
	_sent.erase(id)
	_told.erase(id)
	_loading.erase(id)
	for dict: Dictionary in [Game.chips, Game.spins, Game.rerolls, Game.redraws]:
		dict.erase(id)
	Game.medkits.erase(id)
	Game.shields.erase(id)
	Game.cells_of.erase(id)
	Game.overcharged.erase(id)
	Game.boxes.erase(id)
	Game.special.erase(id)
	Game.mastery.erase(id)
	Game.deals.erase(id)  # a team malus doesn't outlive whoever took it
	var w := Game.areas.get(area) as World
	if w:
		w.remove_player(id)
	for peer in players:  # spectators of the leaver pick someone else
		if int(players[peer]["spectate"]) == id:
			_retarget_spectator(peer)
	Game.refresh_hosting()
	_h_lobby.rpc(players)
	lobby_changed.emit()
	Game.say("A PLAYER LEFT", Color(1.0, 0.6, 0.4))


func _on_server_lost() -> void:
	Game.quit_to_title()
	Game.say("CONNECTION TO THE HOST LOST", Color(1.0, 0.4, 0.3))


@rpc("any_peer", "reliable")
func _c_hello(player_name: String, char_id: String, prog: Dictionary) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id) and not Game.areas.is_empty():  # the run has begun without him: the metro would wait for him for ever
		_h_too_late.rpc_id(id)
		return
	player_name = _own_name(player_name, id)
	if players.has(id):
		players[id]["name"] = player_name
		players[id]["char"] = char_id
		players[id]["prog"] = prog
	else:
		players[id] = _new_player(player_name, char_id, prog)
	_h_lobby.rpc(players)
	lobby_changed.emit()


@rpc("authority", "reliable")
func _h_too_late() -> void:
	if Game.areas.is_empty():
		join_failed.call_deferred("Too late: their run has already started.")
	else:
		_on_server_lost.call_deferred()  # he had just arrived when it began


## host: two players can't have the same name, a saved run knows them by it
func _own_name(wanted: String, id: int) -> String:
	wanted = wanted.left(16)
	var free := wanted
	var n := 2
	while players.keys().any(func(other: int) -> bool: return other != id and players[other]["name"] == free):
		free = "%s %d" % [wanted, n]
		n += 1
	return free


@rpc("authority", "reliable")
func _h_lobby(all: Dictionary) -> void:
	players = all
	lobby_changed.emit()


## host: everybody into the dormitory with a fresh run
func start_game() -> void:
	if is_host():
		_h_start.rpc(randi() | 1)


@rpc("authority", "reliable", "call_local")
func _h_start(seed_value: int) -> void:
	Game.start_run(seed_value)


## host: resume the online save (Game.save_run): everyone starts at its area's station
func resume_game() -> void:
	if not is_host():
		return
	var save := Game.load_save(true)
	if save.is_empty():
		return
	for id in players:  # whoever was in the saved run gets their character back
		var c := Game.saved_char(save, name_of(id))
		if c != "":
			players[id]["char"] = c
	_h_lobby.rpc(players)
	_h_resume.rpc(int(save["seed"]), str(save["area"]))
	Game.start_run(int(save["seed"]), str(save["area"]), save)


@rpc("authority", "reliable")
func _h_resume(seed_value: int, area: String) -> void:
	Game.start_run(seed_value, area)


## somebody else is in this run: nothing may stop the game (a host all alone can pause it, as in solo)
func shared() -> bool:
	return online and players.size() > 1


func player_ids() -> Array:
	return players.keys() if online else [1]


func char_of(peer: int) -> String:
	if not online:
		return Game.character
	return str(players.get(peer, {}).get("char", "red"))


func name_of(peer: int) -> String:
	if not online:
		return ""
	return str(players.get(peer, {}).get("name", "?"))


func on_run_started(start_area: String = "dormitory") -> void:
	_client_area_ready = ""
	_sent = {}
	_told = {}
	_global = {}
	for id in players:
		players[id]["area"] = start_area
		players[id]["view"] = start_area
		players[id]["dead"] = false
		players[id]["down"] = 0.0
		players[id]["gone"] = false
		players[id]["spectate"] = 0
		players[id]["ride"] = ""
	_loading = {}


## host: does any player still stand in (or look at) this area?
func area_needed(area: String) -> bool:
	if not online:
		return false
	for id in players:
		var p: Dictionary = players[id]
		if (str(p["area"]) == area and not bool(p["dead"])) or str(p["view"]) == area:
			return true
	return false


# ------------------------------------------------------------------ travel
## The local player picks a station (Game.request_travel), gets into the metro that waits, or gets off ("").
## Alone, it leaves at once
func request_ride(dest: String) -> void:
	if is_host():
		_ride(my_id, dest)
	else:
		_c_ride.rpc_id(1, dest)


@rpc("any_peer", "reliable")
func _c_ride(dest: String) -> void:
	if is_host():
		_ride(multiplayer.get_remote_sender_id(), dest)


## where the metro that waits is going ("" = none waits)
func train() -> String:
	for id in players:
		if str(players[id]["ride"]) != "":
			return players[id]["ride"]
	return ""


func waiting(peer: int) -> bool:
	return str(players.get(peer, {}).get("ride", "")) != ""


## [in the metro, everyone it waits for: those who are down count, not those who died for good]
func riders() -> Vector2i:
	var n := Vector2i.ZERO
	for id in players:
		if not bool(players[id]["gone"]):
			n += Vector2i(int(waiting(id)), 1)
	return n


## host
func _ride(peer: int, dest: String) -> void:
	if not online:
		if dest in Game.subway_links(Game.current_area):
			_depart(dest)
		return
	if not players.has(peer) or bool(players[peer]["dead"]):
		return
	var w := Game.areas.get(str(players[peer]["area"])) as World
	var p: Player = w.player_by_peer(peer) if w else null
	if p == null or w.state != "play":
		return
	if dest == "":
		if waiting(peer):
			players[peer]["ride"] = ""
			players[peer]["spectate"] = 0
			p.step_off(w.station.arrival_point())
			if peer == my_id:
				w.view_player(peer)
			mark_global_dirty()
		return
	if p.aboard or p.global_position.distance_to(w.station.global_position) > w.station.reach * 2.0:
		return
	if train() != "":
		dest = train()  # it's already going somewhere
	elif not dest in Game.subway_links(w.area):
		return  # not a direct ride from there
	players[peer]["ride"] = dest
	p.board(w.station.arrival_point())
	mark_global_dirty()
	var n := riders()
	if n.x < n.y:
		global_say("%s IS IN THE METRO TO %s  ·  %d / %d" % [name_of(peer), str(Game.AREAS[dest]["name"]).to_upper(), n.x, n.y], Color(0.5, 0.85, 1.0))


## host: whoever waits in the metro looks at someone still out there; it leaves once nobody is
func _tick_train() -> void:
	var dest := train()
	if dest == "":
		return
	var out := _outside()
	if out.is_empty():
		_depart(dest)
		return
	for id in players:
		if waiting(id):
			if not int(players[id]["spectate"]) in out:
				players[id]["spectate"] = out[0]
				mark_global_dirty()
			if id == my_id:
				(Game.areas[Game.current_area] as World).view_player(int(players[id]["spectate"]))


## who the metro waits for: those on their feet first
func _outside() -> Array:
	var up := []
	var down := []
	for id in players:
		if not bool(players[id]["gone"]) and not waiting(id):
			(down if bool(players[id]["dead"]) else up).append(id)
	return up + down


## host: the whole team goes to `dest`, those who died for good too (they watch)
func _depart(dest: String) -> void:
	var from := Game.current_area
	var src := Game.areas[from] as World
	var states := {}
	for id in player_ids():
		var p := src.player_by_peer(id)
		if p and not (online and bool(players[id]["gone"])):
			states[id] = p.export_state()
		src.remove_player(id)
		if online:
			players[id].merge({"area": dest, "view": dest, "ride": ""}, true)
			if not bool(players[id]["gone"]):
				players[id]["spectate"] = 0
	Game.player_state = states.get(my_id, {})
	Game.ride(from, dest)  # host_arrived() is called after the ride
	for id in player_ids():
		if id == my_id:
			continue
		if states.has(id):  # nothing reaches him until his own ride is over (_c_ready)
			var p := Game.host_area(dest).add_player(id, char_of(id), states[id])
			p.board(p.position)
			_loading[id] = true
		_h_goto.rpc_id(id, dest, true, id if states.has(id) else int(players[id]["spectate"]))
	mark_global_dirty()


## host: our own subway ride ended
func host_arrived(dest: String) -> void:
	Game.show_area(dest)
	var w := Game.areas[dest] as World
	if online and bool(players[my_id]["gone"]):
		w.view_player(int(players[my_id]["spectate"]))
	else:
		w.add_player(my_id, char_of(my_id), Game.player_state)
		w.view_player(my_id)
	Game.refresh_hosting()
	mark_global_dirty()


## client: switch the displayed area (after a ride, or to spectate someone)
@rpc("authority", "reliable")
func _h_goto(area: String, with_ride: bool, view_peer: int) -> void:
	_client_area_ready = ""
	_view_peer = view_peer
	if with_ride and area != Game.current_area:
		Game.ride(Game.current_area, area)
	else:
		Game.show_area(area)
		client_ready(area)


var _loading: Dictionary = {}  ## host: friends whose ride isn't over yet
var _view_peer := 0  ## client: whose puppet the camera follows


## client: the area is built, ask for its full state
func client_ready(area: String) -> void:
	if _view_peer == 0:
		_view_peer = my_id
	_c_ready.rpc_id(1, area)


@rpc("any_peer", "reliable")
func _c_ready(area: String) -> void:
	if not is_host() or not Game.AREAS.has(area):
		return
	var w := Game.host_area(area)
	Game.refresh_hosting()
	var id := multiplayer.get_remote_sender_id()
	_h_dump.rpc_id(id, area, w.build_dump())
	_sent[id] = Sent.new()
	(_sent[id] as Sent).area = area
	var p := w.player_by_peer(id)
	if p and _loading.erase(id):
		p.step_off(p.position)


@rpc("authority", "reliable")
func _h_dump(area: String, dump: Dictionary) -> void:
	var w := Game.areas.get(area) as World
	if w == null or Game.current_area != area:
		return
	w.apply_dump(dump)
	_client_area_ready = area


# ------------------------------------------------------------------ per-frame sync
func _physics_process(delta: float) -> void:
	if not online or Game.areas.is_empty():
		return
	if is_host():
		_host_tick(delta)
	else:
		_client_tick()


func _host_tick(delta: float) -> void:
	var here := Game.areas.get(Game.current_area) as World
	if here and here.is_inside_tree() and here.state == "play":
		_tick_down(delta)
		if _alive_ids().is_empty():  # the last one died, or left
			_lose()
	_tick_train()
	# events: reliable, every frame, to everyone looking at that area
	for area in Game.areas:
		var w := Game.areas[area] as World
		if not is_instance_valid(w) or w.events.is_empty():
			continue
		var evs := w.events
		w.events = []
		for id in players:
			if id != my_id and str(players[id]["view"]) == area:
				_h_events.rpc_id(id, area, evs)
	# snapshots
	_snap_t -= delta
	if _snap_t <= 0.0:
		_snap_t = SNAP_RATE
		_send_snapshots()
	# shared state (XP, computers, team health): on change, and twice a second anyway
	_global_t -= delta
	if _global_dirty or _global_t <= 0.0:
		_global_dirty = false
		_global_t = 0.5
		_refresh_player_health()
		_send_global()


## host: what moves, to each friend who has the area he looks at
func _send_snapshots() -> void:
	var cache := {}
	for id in players:
		var sent := _sent.get(id) as Sent
		var area := str(players[id]["view"])
		var w := Game.areas.get(area) as World
		if id == my_id or sent == null or sent.area != area or w == null or not w.is_inside_tree():
			continue
		if not cache.has(area):
			cache[area] = w.build_snapshot()
		var view: int = id if not bool(players[id]["dead"]) and not waiting(id) else int(players[id]["spectate"])
		var news := w.snapshot_for(cache[area], sent, view)
		if sent.tick == 1:  # the first one holds everything: too long for a packet that may get lost
			_h_snap_first.rpc_id(id, area, news, view)
		else:
			_h_snap.rpc_id(id, area, news, view)


## host: the shared state. Each friend only gets the parts that changed since he was last told
func _send_global() -> void:
	var rows := {}
	var health := {}
	for id in players:
		rows[id] = (players[id] as Dictionary).duplicate()
		health[id] = []
		for k: String in ["hp", "mhp", "down"]:
			health[id].append(snappedf(float(players[id][k]), 0.25))
			rows[id].erase(k)
	var all := {"xp": Game.xp, "kills": Game.kills, "time": roundf(Game.run_time),
		"online": Game.terminals_online, "players": rows, "hp": health, "ups": Game.upgrades, "picks": Game.picks, "chips": Game.chips, "spins": Game.spins, "rr": Game.rerolls,
		"relics": Game.relics, "mask": Game.mask_this_run, "vault": Game.vault_open, "pw": Game.purple_won, "gh": Game.gold_here, "gk": Game.gold_kills,
		"rs": Game.res_stone_used, "bosses": Game.bosses_killed, "deals": Game.deals, "med": Game.medkits, "shl": Game.shields, "ovc": Game.cells_of, "amb": Game.boxes, "spc": Game.special, "mst": Game.mastery, "loot": Game.loot, "srch": Game.searched, "drops": Game.drops, "rd": Game.redraws,
		"keys": Game.keys, "kt": Game.keys_taken, "do": Game.doors_open, "safes": Game.safes_open,
		"cells": Game.cells, "hf": Game.halves_found, "rb": Game.rivals_beaten,
		"tape": [Game.tape_found, roundf(Game.tape_left), Game.tape_credits, Game.tape_ready]}
	var marks := {}
	for k: String in all:
		marks[k] = hash(all[k])
	for id in players:
		if id == my_id:
			continue
		var told: Dictionary = _told.get_or_add(id, {})
		var news := {}
		for k: String in all:
			if told.get(k) != marks[k]:
				told[k] = marks[k]
				news[k] = all[k]
		if not news.is_empty():
			_h_global.rpc_id(id, news)


func _refresh_player_health() -> void:
	for id in players:
		var w := Game.areas.get(str(players[id]["area"])) as World
		var p: Player = w.player_by_peer(id) if w else null
		if p:
			players[id]["hp"] = p.hp
			players[id]["mhp"] = float(p.max_hp)


func mark_global_dirty() -> void:
	_global_dirty = true


func _client_tick() -> void:
	var w := Game.areas.get(Game.current_area) as World
	if w == null or not w.is_inside_tree() or not w.is_node_ready():
		return
	var me := w.player_by_peer(my_id)
	if me == null or me.dead or me.aboard:
		return
	me.inp.read_local(me)  # the local puppet keeps its input too (grenade reticle)
	var controls := me.inp.pack()
	_input_same = _input_same + 1 if controls == _input_last else 0
	_input_last = controls
	if _input_same < 4 or _input_same % 10 == 0:  # nothing new: a reminder is enough
		_c_input.rpc_id(1, controls)
	var presses := me.inp.take_presses()
	if not presses.is_empty():
		_c_press.rpc_id(1, presses)


@rpc("any_peer", "unreliable_ordered")
func _c_input(d: PackedByteArray) -> void:
	var p := _remote_player(multiplayer.get_remote_sender_id())
	if p and not p.aboard:
		p.inp.unpack(d)


@rpc("any_peer", "reliable")
func _c_press(list: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id) and (bool(players[id]["dead"]) or waiting(id)):
		for a in list:  # gone, or in the metro: LB / RB switch who you spectate (down: nothing to do but wait)
			if a == "next_weapon" or a == "prev_weapon":
				cycle_spectate(id, 1 if a == "next_weapon" else -1)
		return
	var p := _remote_player(id)
	if p:
		for a in list:
			p.inp.presses.append(str(a))


func _remote_player(id: int) -> Player:
	if not is_host() or not players.has(id):
		return null
	var w := Game.areas.get(str(players[id]["area"])) as World
	return w.player_by_peer(id) if w else null


@rpc("authority", "reliable")
func _h_snap_first(area: String, snap: Array, view_peer: int) -> void:
	_h_snap(area, snap, view_peer)


@rpc("authority", "unreliable_ordered")
func _h_snap(area: String, snap: Array, view_peer: int) -> void:
	if area != Game.current_area or _client_area_ready != area:
		return
	var w := Game.areas.get(area) as World
	if w:
		_view_peer = view_peer
		w.apply_snapshot(snap, view_peer)


@rpc("authority", "reliable")
func _h_events(area: String, evs: Array) -> void:
	if area != Game.current_area or _client_area_ready != area:
		return
	var w := Game.areas.get(area) as World
	if w:
		for ev in evs:
			w.apply_event(ev)


@rpc("authority", "reliable")
func _h_global(news: Dictionary) -> void:
	_global.merge(news, true)
	var d := _global
	if not d.has("tape"):
		return  # the first one holds everything
	if int(d["xp"]) != Game.xp:
		Game.set_xp(int(d["xp"]))
	Game.kills = int(d["kills"])
	Game.run_time = float(d["time"])
	var before := Game.terminals_online.size()
	Game.terminals_online = d["online"]
	if Game.terminals_online.size() > before:
		Sfx.play("online", 0.0, 0.0)
	players = (d["players"] as Dictionary).duplicate(true)
	for id in players:
		var row: Array = d["hp"].get(id, [0.0, 0.0, 0.0])
		players[id].merge({"hp": row[0], "mhp": row[1], "down": row[2]})
	Game.upgrades = d["ups"]
	Game.picks = d["picks"]
	Game.chips = d["chips"]
	Game.spins = d["spins"]
	Game.rerolls = d["rr"]
	if news.has("ups") or news.has("picks"):
		Game.upgrades_version += 1
	Game.mask_this_run = bool(d.get("mask", false))
	Game.vault_open = bool(d.get("vault", false))
	Game.res_stone_used = bool(d.get("rs", false))
	Game.bosses_killed = d.get("bosses", {})
	Game.keys = int(d.get("keys", 0))
	Game.keys_taken = d.get("kt", {})
	Game.doors_open = d.get("do", {})
	Game.safes_open = d.get("safes", {})
	Game.cells = d["cells"]
	Game.sync_rivals(d["hf"], d["rb"])  # everyone who was there keeps the halves and the unlocks
	if bool(d.get("pw", false)) and not Game.purple_won:
		Game.purple_won = true
		Game.unlock_purple()  # everyone who was there gets Purple
	Game.gold_here = d["gh"]
	Game.gold_kills = d["gk"]
	Game.medkits = d["med"]
	Game.shields = d["shl"]
	Game.cells_of = d["ovc"]
	Game.boxes = d["amb"]
	Game.special = d["spc"]
	if d["mst"] != Game.mastery:
		Game.mastery = d["mst"]
		Game.relics_version += 1
	Game.loot = d["loot"]
	Game.searched = d["srch"]
	Game.drops = d["drops"]
	var tape: Array = d["tape"]
	Game.tape_found = tape[0]
	Game.tape_credits = tape[2]
	Game.tape_ready = tape[3]
	if float(tape[1]) <= 0.0 or absf(float(tape[1]) - Game.tape_left) > 0.6:  # else ours runs on, without jolts
		Game.tape_left = tape[1]
	Game.redraws = d["rd"]
	var deals: Dictionary = d.get("deals", {})
	if deals != Game.deals:
		Game.deals = deals
		Game.relics_version += 1
	var relics: Dictionary = d.get("relics", {})
	if relics.size() != Game.relics.size():
		Game.relics = relics
		Game.relics_version += 1


# ------------------------------------------------------------------ skill upgrades
func request_upgrade(tool_i: int) -> void:
	if is_host():
		Game.choose_upgrade(my_id, tool_i)
	else:
		_c_upgrade.rpc_id(1, tool_i)


@rpc("any_peer", "reliable")
func _c_upgrade(tool_i: int) -> void:
	if is_host():
		Game.choose_upgrade(multiplayer.get_remote_sender_id(), tool_i)


## host: `peer` pays with the credits saved on their machine (Gold's work)
func charge(peer: int, n: int) -> void:
	if peer == my_id:
		Game.spend_credits(n)
	elif online:
		_h_charge.rpc_id(peer, n)


@rpc("authority", "reliable")
func _h_charge(n: int) -> void:
	Game.spend_credits(n)


## the local player and an item of the inventory. `what`: "use" (a medkit, a shield, or ammo for the tool `tool_i`) | "drop" | "bought" (at the dispenser,
## already paid here: credits are each player's own)
func request_item(what: String, kind: String, tool_i: int = 0) -> void:
	if is_host():
		var w := Game.areas.get(Game.current_area) as World
		_item(w.player_by_peer(my_id) if w else null, what, kind, tool_i)
	else:
		_c_item.rpc_id(1, what, kind, tool_i)


@rpc("any_peer", "reliable")
func _c_item(what: String, kind: String, tool_i: int) -> void:
	_item(_remote_player(multiplayer.get_remote_sender_id()), what, kind, tool_i)


func _item(p: Player, what: String, kind: String, tool_i: int) -> void:
	if what == "play" and p != null and not p.dead and p.world.state == "play" and Game.tape_ready:
		Game.start_tape()
		global_say("MUSIC TAPE  ·  +20%% SPEED  ·  %d CREDITS A KILL" % Game.TAPE_CREDITS, Game.TAPE_COLOR)
		return
	if p == null or not Game.valid_kind(kind):
		return
	if what == "bought" and Game.SOLD_AS.has(kind):  # even if he just went down: it's paid
		Game.add_item(p.peer_id, kind, Game.sold_count(kind))
		if Game.save_area != "":
			Game.save_run(Game.save_area)
	elif p.dead or p.world.state != "play":
		return
	elif what == "drop":
		Game.drop_item(p.peer_id, kind, p.world.area, p.global_position + Vector2(randf_range(-4, 4), randf_range(-3, 3)))
		p.world.sfx_from(p, "drag", -12.0, 0.5)
	elif what == "use" and kind == "shield":
		p.use_shield()
	elif what == "use" and kind == "overcharge":
		p.use_overcharge()
	elif what == "use" and Game.base_kind(kind) == "ammo":
		p.use_ammo(tool_i, kind)
	elif what == "use" and Game.base_kind(kind) == "medkit":
		p.use_medkit(kind)


## the local player looks into a locker ("") or takes something out of it (Stashes)
func request_loot(id: int, kind: String) -> void:
	if is_host():
		var w := Game.areas.get(Game.current_area) as World
		_loot(w.player_by_peer(my_id) if w else null, id, kind)
	else:
		_c_loot.rpc_id(1, id, kind)


@rpc("any_peer", "reliable")
func _c_loot(id: int, kind: String) -> void:
	_loot(_remote_player(multiplayer.get_remote_sender_id()), id, kind)


func _loot(p: Player, id: int, kind: String) -> void:
	if p:
		p.world.stashes.take(p, id, kind)


## the local player pays the slot machine, or draws again
func request_spin(discount: bool) -> void:
	if is_host():
		_spin(my_id, discount)
	else:
		_c_spin.rpc_id(1, discount)


@rpc("any_peer", "reliable")
func _c_spin(discount: bool) -> void:
	if is_host():
		_spin(multiplayer.get_remote_sender_id(), discount)


## only next to the machine
func _spin(peer: int, discount: bool) -> void:
	var w := Game.areas.get(Game.current_area) as World
	var p := w.player_by_peer(peer) if w else null
	if p and not p.dead and w.slots and p.global_position.distance_to(w.slots.global_position) < w.slots.reach + 24.0:
		Game.spin(peer, discount)


func request_reroll() -> void:
	if is_host():
		Game.reroll(my_id)
	else:
		_c_reroll.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_reroll() -> void:
	if is_host():
		Game.reroll(multiplayer.get_remote_sender_id())


## the local player picks a deal from the merchant of the area they're in
func request_deal(id: String) -> void:
	if is_host():
		_take_deal(my_id, id)
	else:
		_c_deal.rpc_id(1, id)


@rpc("any_peer", "reliable")
func _c_deal(id: String) -> void:
	if is_host():
		_take_deal(multiplayer.get_remote_sender_id(), id)


func _take_deal(peer: int, id: String) -> void:
	var area := _merchant_area(peer)
	if area != "":
		Game.choose_deal(peer, area, id)


## the area a living player is in, if a merchant is there ("" otherwise)
func _merchant_area(peer: int) -> String:
	var area := str(players.get(peer, {}).get("area", "")) if online else Game.current_area
	var w := Game.areas.get(area) as World
	var p: Player = w.player_by_peer(peer) if w else null
	return area if p and not p.dead and w.merchant else ""


## the local player asks that merchant for other deals
func request_redraw() -> void:
	if is_host():
		_redraw(my_id)
	else:
		_c_redraw.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_redraw() -> void:
	if is_host():
		_redraw(multiplayer.get_remote_sender_id())


func _redraw(peer: int) -> void:
	var area := _merchant_area(peer)
	if area != "":
		Game.redraw_deals(peer, area)


# ------------------------------------------------------------------ messages
## host: everyone just got a chip. Said after what's on screen (the computer that gave it)
func chip_won() -> void:
	_h_chip()
	if online and is_host():
		_h_chip.rpc()


@rpc("authority", "reliable")
func _h_chip() -> void:
	Game.message_next.emit("You won a chip, go spend it at the slot machine (Cantina)", Color(1.0, 0.45, 0.8))


func global_say(text: String, color: Color) -> void:
	Game.say(text, color)
	if online and is_host():
		_h_say.rpc(text, color)


@rpc("authority", "reliable")
func _h_say(text: String, color: Color) -> void:
	Game.say(text, color)


func _area_say(area: String, text: String, color: Color) -> void:
	var w := Game.areas.get(area) as World
	if w:
		w.say(text, color)


# ------------------------------------------------------------------ down, revive, death, spectating, end
const BLEED_TIME := 30.0  ## seconds a downed player can wait for a revive
const REVIVE_TIME := 2.0  ## seconds a teammate holds Interact next to them
const REVIVE_HP := 0.5  ## fraction of max health they get back up with


## host: a player dropped. Solo: game over. Multiplayer: down, waiting for a teammate.
## The run is lost when nobody is left standing.
func on_player_died(peer: int) -> void:
	if not online:
		return
	players[peer]["dead"] = true
	players[peer]["down"] = BLEED_TIME
	players[peer]["spectate"] = peer  # a downed player keeps watching their own body
	mark_global_dirty()
	if _alive_ids().is_empty():
		_lose()
		return
	global_say("%s IS DOWN — %d S TO REVIVE THEM" % [name_of(peer), int(BLEED_TIME)], Color(1.0, 0.45, 0.3))


## host: nobody is left standing. Everyone still waiting to be revived dies here
func _lose() -> void:
	for id in players:
		if not bool(players[id]["gone"]):
			award(id, "deaths")
	end_game(false)


## host: a teammate finished reviving `peer`
func revive(peer: int) -> void:
	if not players.has(peer) or float(players[peer]["down"]) <= 0.0:
		return
	var w := Game.areas.get(str(players[peer]["area"])) as World
	var body := w.player_by_peer(peer) if w else null
	if body == null:
		return
	body.revive(REVIVE_HP)
	players[peer]["dead"] = false
	players[peer]["down"] = 0.0
	players[peer]["spectate"] = 0
	mark_global_dirty()
	_area_say(str(players[peer]["area"]), "%s IS BACK UP" % name_of(peer), Color(0.5, 1.0, 0.6))


## host: who the Crypt's resurrection stone would bring back: someone dead for good first, else
## someone who's down anywhere; 0 = nobody
func resurrection_target() -> int:
	for id in players:
		if bool(players[id]["gone"]):
			return id
	for id in players:
		if bool(players[id]["dead"]) and float(players[id]["down"]) > 0.0:
			return id
	return 0


## host: `peer` rises again in `area` at `at`, at half health (the resurrection stone)
func resurrect(peer: int, area: String, at: Vector2) -> void:
	if not players.has(peer):
		return
	var old := Game.areas.get(str(players[peer]["area"])) as World
	var state := {}
	if old:
		var body := old.player_by_peer(peer)
		if body:
			state = body.export_state()
		old.remove_player(peer)
	var w := Game.host_area(area)
	var p := w.add_player(peer, char_of(peer), state)
	p.position = at
	p.revive(REVIVE_HP)
	players[peer]["dead"] = false
	players[peer]["gone"] = false
	players[peer]["down"] = 0.0
	players[peer]["spectate"] = 0
	players[peer]["area"] = area
	players[peer]["view"] = area
	if peer == my_id:
		if Game.current_area != area:
			Game.show_area(area)
		w.view_player(my_id)
	else:
		_h_goto.rpc_id(peer, area, false, peer)
	for id in players:  # whoever was watching them keeps watching from the right area
		if id != peer and bool(players[id]["gone"]) and int(players[id]["spectate"]) == peer:
			_set_spectate(id, peer)
	Game.refresh_hosting()
	mark_global_dirty()
	global_say("%s RISES FROM THE STONE" % name_of(peer), Color(0.6, 0.85, 1.0))


## host: nobody came in time — dead for good, spectating a living friend until the run ends
func _bleed_out(peer: int) -> void:
	players[peer]["down"] = 0.0
	players[peer]["gone"] = true
	award(peer, "deaths")
	var w := Game.areas.get(str(players[peer]["area"])) as World
	var body := w.player_by_peer(peer) if w else null
	if body:
		body.bleed_out()
	global_say("%s DIED" % name_of(peer), Color(1.0, 0.25, 0.2))
	mark_global_dirty()
	_retarget_spectator(peer)
	for id in players:  # whoever was watching them switches too
		if int(players[id]["spectate"]) == peer and id != peer and bool(players[id]["gone"]):
			_retarget_spectator(id)


## host: downed players bleed out
func _tick_down(delta: float) -> void:
	for id in players.keys():
		var left := float(players[id]["down"])
		if left <= 0.0:
			continue
		players[id]["down"] = left - delta
		if int(left) != int(left - delta):
			mark_global_dirty()  # clients show the countdown
		if left - delta <= 0.0:
			_bleed_out(id)


func _alive_ids() -> Array:
	var out := []
	for id in players:
		if not bool(players[id]["dead"]):
			out.append(id)
	return out


func _retarget_spectator(peer: int) -> void:
	var alive := _alive_ids()
	if alive.is_empty() or not players.has(peer):
		return
	var cur := int(players[peer]["spectate"])
	var target: int = alive[0]
	if alive.has(cur):
		target = cur
	_set_spectate(peer, target)


## host: a player who died for good, or who waits in the metro, cycles through the others
func cycle_spectate(peer: int, dir: int) -> void:
	var alive := _outside() if waiting(peer) else _alive_ids()
	if alive.is_empty() or not (bool(players[peer]["gone"]) or waiting(peer)):
		return
	var i := alive.find(int(players[peer]["spectate"]))
	_set_spectate(peer, alive[wrapi(i + dir, 0, alive.size())])


func _set_spectate(peer: int, target: int) -> void:
	var area := str(players[target]["area"])
	players[peer]["spectate"] = target
	players[peer]["view"] = area
	if peer == my_id:
		if Game.current_area != area:
			Game.show_area(area)
		(Game.areas[area] as World).view_player(target)
	else:
		_h_goto.rpc_id(peer, area, false, target)
	Game.refresh_hosting()
	mark_global_dirty()


## local dead player pressed LB / RB
func request_spectate(dir: int) -> void:
	if is_host():
		cycle_spectate(my_id, dir)
	else:
		_c_press.rpc_id(1, ["next_weapon" if dir > 0 else "prev_weapon"])


func spectating_name() -> String:
	if not online:
		return ""
	var target: int = int(players.get(my_id, {}).get("spectate", 0)) if is_host() else _view_peer
	return name_of(target) if target != my_id else ""


## players still on their feet, in any area
func living() -> int:
	return _alive_ids().size()


func end_game(won: bool) -> void:
	if online:
		_send_global()  # the last kills and seconds count in everyone's credits
		_h_end.rpc(won)
	_h_end(won)


@rpc("authority", "reliable")
func _h_end(won: bool) -> void:
	var w := Game.areas.get(Game.current_area) as World
	if w:
		w.end_screen(won)


## host: this player earned an achievement, or one more of what some of them count (Awards)
func award(peer: int, what: String) -> void:
	if not online or peer == my_id:
		_h_award(what)
	elif is_host() and players.has(peer):
		_h_award.rpc_id(peer, what)


func award_all(what: String) -> void:
	for peer in player_ids():
		award(peer, what)


@rpc("authority", "reliable")
func _h_award(what: String) -> void:
	if Awards.LIST.has(what):
		Awards.unlock(what)
	else:
		Awards.count(what)


## host: new run for the same group
func restart() -> void:
	if is_host():
		start_game()
