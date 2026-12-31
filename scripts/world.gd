class_name World
extends Node2D
## One area of the facility (Dormitory, Laboratory, Prison, Cantina, Junkyard, Bridge, Asylum or Crypt), or the city,
## set by `area`.
## Builds its map (ShipMaps), lighting, monsters, its boss, its computer and its subway
## station. Areas are kept alive by Game while nobody is there.
## Multiplayer: on the host this is the real simulation (any number of players);
## on a client it's a `puppet` copy driven by Net (snapshots + events + dump).

const TILE := 16
const SCREEN := Vector2(190, 165)  ## what's further than this from a player isn't on his screen
const MAX_ENEMIES := 75
const MAX_IN_CITY := 110
const MAX_STAINS := 400

# floor and wall tiles (View3D draws them)
const T_WALL := 6
const T_PLATFORM := 14
const T_SLAB := 18
const T_GRAVEYARD := 23
const T_RAILS := 22
## the city, outdoors
const T_ROAD := 24
const T_PAVING := 25
const T_LINE_H := 26  ## the dashes in the middle of a road, along x
const T_LINE_V := 27
const T_CROSSING := 28
const T_PAD := 29  ## the landing pad
const T_TILE := 13
const T_CHECKER := 11
const LAYER_LOW := 64  ## low props (chairs, candles...): in the way of feet, not of shots or sight

@export var area := "dormitory"
var puppet := false  ## client copy: no simulation, mirrors the host

## every player standing in this area; `player` is the one the camera / HUD follow
var players: Array[Player] = []
var events: Array = []  ## host: things that happened this frame, sent to clients by Net
var enemy_by_id: Dictionary = {}
var struct_by_id: Dictionary = {}
var bat_by_id: Dictionary = {}
var melee_kills := 0  ## set by melee()
var _next_id := 0
var _built := false

var data: Dictionary  ## Game.AREAS[area]
var gen := MapGen.new()
var rng := RandomNumberGenerator.new()
var astar := AStarGrid2D.new()
var decals: Node2D
var entities: Node2D
var glow: Node2D  ## shots and effects
var hud: Hud
var player: Player
var _told_of: Dictionary = {}  ## host: the monsters of the last snapshot
var _net_rest: Dictionary = {}  ## client: the last known state of the rest of the area (build_snapshot's "rest")
var strike: Strike  ## what that attack does on top (special ammo, creatine), or null
var attacker := 0  ## peer whose attack is being resolved (0 = nobody's): damage deals, kills, noise
var station: Station
var enemies: Array[Enemy] = []
var terminals: Array[Terminal] = []
var relic: Relic = null  ## hidden team bonus (every area but the dormitory)
var res_stone: ResStone = null  ## Crypt only: brings a dead teammate back, once
var locked_doors: Array[LockedDoor] = []
var memorial: Memorial = null  ## the city
var gold: GoldNpc = null  ## standing in front of it
var extraction: Extraction = null  ## the pod, in the city
var stashes: Stashes  ## the lockers, and what lies in them
var dispenser: Dispenser = null  ## of drugs (Asylum) or ammo (extraction site)
var _drop_nodes: Dictionary = {}  ## Game.drops id -> DroppedItem
var slots: SlotMachine = null  ## Cantina
var safe: Safe = null  ## Cantina and Bridge
var _keep_clear: Array[Vector2i] = []  ## cells random furniture stays away from (computer, keys, relic...)
var _spawned: Array[bool] = []  ## per zone (MapGen.zones): its monsters are out
var _vents: Array[Dictionary] = []  ## hounds waiting for their moment: {"t", "n", "peer"}
var _vents_used: Array[int] = []
var vents: Array[Dictionary] = []  ## for each of gen.vents: {"wall": cell, "out": Vector2i away from it} ({} = none fits)
var merchant: Merchant = null  ## the devil deal merchant (3 areas per run, Game.merchant_areas)
var merchant_room := -1
var vault_room := -1  ## the Dormitory vault (RoomTemplates.VAULTS), sealed until the disks open it
var vault_door: VaultDoor = null
var jail := Rect2()  ## the police station's cell, px (the city)
var dark := false  ## the pale rider put the lights out (synced): only flashlights are left
var active_boss: Enemy = null
var _idle: Dictionary = {}  ## host: peer -> [where he stands, how long he's been there]
var _called: Array[Enemy] = []  ## host: those who come when a boss rings for them (call_in)
var _late: Array[Dog] = []  ## host: the dogs sent after those who stand still; the shutters let them in
## the boss of this area's boss room and the shutters on that room's entrances (BossDoor): they
## lock DOOR_LOCK_DELAY s after a player walks in (if still inside) and open again once nobody
## living is inside or the boss is dead
const DOOR_LOCK_DELAY := 3.0
## whoever stands still that long (s, within IDLE_ROOM px) in a boss fight has two dogs sent after him
const IDLE_TIME := 8.0
const IDLE_ROOM := 10.0
const IDLE_DOGS := 2
const DOOR_ALLY_WAIT := 1.0  ## a teammate waiting this long outside a locked shutter gets it opened
var room_boss: Enemy = null
var cocoons: Array[Cocoon] = []  ## the Brood Queen's
var cleaver: ThrownCleaver = null  ## the Prisoner's, while it's out of his hand
var boss_doors: Array[BossDoor] = []
var boss_room_rect := Rect2()
var doors_locked := false
var _inside_t := 0.0
var boss_name := ""
var state := "play"  # play | dead | won
var shake := 0.0
var kitchen := Rect2i()  ## cantina: the corner of the big hall where they cooked (cells)
var hall_room := -1  ## cantina: the big hall whose zombies stay inside until you've entered it
var _own_light: Array[int] = []  ## rooms RoomLayouts gave a lamp
var grates: Array[Vector2i] = []  ## grates in the floor put there by RoomLayouts
var stains: Array = []  ## blood on the floor: [position, green, size]
var _structures: Dictionary = {}  ## occultist builds by type -> Array[Node]
var _teleport_cd: Dictionary = {}  ## instance id -> msec when it may use a mirror again
var _fx_budget := 6  ## blood bursts allowed per frame (chainsaw hits many times a second)
var pings: Array[Dictionary] = []  ## minimap pings {pos, t, color}
var _visited := false

## the floor and wall of each cell: a tile number (T_*), drawn by View3D
var tiles := PackedInt32Array()
var view: View3D  ## what's on screen (only once this area has been shown on this machine)


func _ready() -> void:
	data = Game.AREAS[area]
	if Game.run_seed == 0:
		Game.reset_run()
	var seed_value := hash(str(Game.run_seed) + area)
	rng.seed = seed_value
	gen.load_area(area)
	merchant_room = gen.room_with("item", "merchant")
	var vst := gen.stamp_of("vault")
	if not vst.is_empty() and bool(vst["carved"]):  # only a properly sealed vault counts
		vault_room = int(vst["room"])
	_build_layers()
	_build_tiles()
	_build_astar()
	_spawn_station()
	if area == "city":
		_pave()
	_apply_stamps()
	_spawn_doors()
	_spawn_items()
	_spawn_boss()
	_spawn_vault()
	_spawn_merchant()
	_spawn_extraction()
	_spawn_memorial()
	for n: Node in [station, relic, safe, slots, dispenser, res_stone, merchant] + terminals:
		_block_body(n)
	_set_up_kitchen()
	_lay_out()
	_plan_vents()
	_dress_rooms()
	stashes.fill()
	_light_cells()
	_spawn_reachable()
	_spawn_props()
	_built = true


func _enter_tree() -> void:
	if not Game.leveled_up.is_connected(_on_level_up):
		Game.leveled_up.connect(_on_level_up)


func _exit_tree() -> void:
	if Game.leveled_up.is_connected(_on_level_up):
		Game.leveled_up.disconnect(_on_level_up)


## The area became the displayed one (3D view, ambience, name).
func on_shown() -> void:
	if view == null:
		view = View3D.new()
		view.world = self
	if view.get_parent() == null:
		add_child(view)
	Sfx.ambient(true)
	Game.say(str(data["name"]), Color(0.75, 0.8, 0.85))


## It isn't any more: the simulation may go on (host), without the picture.
func on_hidden() -> void:
	hud.shut()
	if view and view.get_parent() == self:
		remove_child(view)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(view) and view.get_parent() == null:
		view.free()


## Host: a player gets off the subway here (`state` carries health / ammo between areas).
func add_player(peer: int, char_id: String, saved: Dictionary) -> Player:
	var p := Player.new()
	p.world = self
	p.peer_id = peer
	p.char_id = char_id
	p.position = station.arrival_point() + Vector2(players.size() * 12, 0)
	entities.add_child(p)
	players.append(p)
	if not saved.is_empty():
		p.import_state(saved)
	if peer == Net.my_id and not _visited:
		_visited = true
		_first_visit_hint()
	return p


func _first_visit_hint() -> void:
	var left := Game.AREA_ORDER.size() - Game.online_count()
	await get_tree().create_timer(2.5).timeout
	if area == "city":
		if is_inside_tree() and state == "play" and Game.all_online():
			Game.say("REACH THE EXTRACTION POD  ·  %s LOCATOR" % Game.btn_for("locator"), Color(0.6, 0.9, 1.0))
		return
	if Game.all_online():
		return
	if is_inside_tree() and state == "play":
		Game.say("REBOOT THIS AREA'S COMPUTER  ·  %d LEFT  ·  %s LOCATOR" % [left, Game.btn_for("locator")],
			Color(0.6, 0.9, 1.0))


func remove_player(peer: int) -> void:
	var p := player_by_peer(peer)
	if p == null:
		return
	if not puppet:
		_remove_builds_of(p)
		p._drop_chain()  # or whoever it was on would keep its bonus
	players.erase(p)
	if p == player:
		player = null
	p.queue_free()


## White's mines, turrets, mirrors and wolves don't stay behind when White leaves the area
func _remove_builds_of(p: Player) -> void:
	for what in ["mine", "turret", "mirror", "clone"]:
		for n in structure_list(what):
			if int(n.get_meta("owner", 0)) == p.peer_id:
				n.queue_free()
	for wf in structure_list("wolf") + structure_list("helper"):
		if (wf as Wolf).owner_player == p:
			wf.queue_free()


func player_by_peer(peer: int) -> Player:
	for p in players:
		if is_instance_valid(p) and p.peer_id == peer:
			return p
	return null


## the camera / HUD follow this player (yourself, or the friend you spectate)
func view_player(peer: int) -> void:
	var p := player_by_peer(peer)
	if p:
		player = p


func alive_players() -> Array[Player]:
	var out: Array[Player] = []
	for p in players:
		if is_instance_valid(p) and not p.dead:
			out.append(p)
	return out


## closest living player (monsters chase this one)
func nearest_player(pos: Vector2) -> Player:
	var best: Player = null
	var best_d := INF
	for p in players:
		if not is_instance_valid(p) or p.dead:
			continue
		if p.invisible or p.aboard or is_smoked(p.global_position):
			continue  # Purple unseen: monsters lose him
		var d := p.global_position.distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = p
	return best


func new_id() -> int:
	_next_id += 1
	return _next_id


## is this the area shown on this machine's screen?
func is_displayed() -> bool:
	return is_inside_tree() and get_tree().current_scene == self


# ------------------------------------------------------------------ sounds, messages, effects (networked)
## host: record something for the clients looking at this area
func emit(ev: Array) -> void:
	if _built and not puppet and Net.online:
		events.append(ev)


## area-wide sound (not positional)
func sfx(sound: String, vol: float = 0.0, pitch: float = 0.08) -> void:
	if is_displayed():
		Sfx.play(sound, vol, pitch)
	emit(["sfx", sound, null, vol, pitch])


func sfx_at(sound: String, pos: Vector2, vol: float = 0.0, pitch: float = 0.1) -> void:
	if is_displayed():
		Sfx.play_at(sound, pos, vol, pitch)
	emit(["sfx", sound, pos, vol, pitch])


## a player's own sound: full volume for whoever is that player, positional for others
func sfx_from(p: Player, sound: String, vol: float = 0.0, pitch: float = 0.08) -> void:
	if is_displayed():
		if p == player:
			Sfx.play(sound, vol, pitch)
		else:
			Sfx.play_at(sound, p.global_position, vol, pitch)
	emit(["sfx_p", p.peer_id, sound, p.global_position, vol, pitch])


func say(text: String, color: Color) -> void:
	if is_displayed():
		Game.say(text, color)
	emit(["say", text, color])


## message for one player only
func say_to(p: Player, text: String, color: Color) -> void:
	if is_displayed() and p == player:
		Game.say(text, color)
	emit(["say_p", p.peer_id, text, color])


# ------------------------------------------------------------------ build
func _build_layers() -> void:
	decals = Node2D.new()
	add_child(decals)
	entities = Node2D.new()
	add_child(entities)
	stashes = Stashes.new()  # after everything one can use (its prompt comes last), before the HUD
	stashes.world = self
	add_child(stashes)
	glow = Node2D.new()
	add_child(glow)
	hud = Hud.new()
	hud.world = self
	add_child(hud)


func set_tile(c: Vector2i, t: int) -> void:
	tiles[gen.idx(c.x, c.y)] = t


func _build_tiles() -> void:
	tiles.resize(MapGen.W * MapGen.H)
	tiles.fill(-1)
	var floors: Array = data["floor"]
	var corridor := int(data["corridor"])
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	for y in MapGen.H:
		var run := -1  # walls: one box for each run along a row
		for x in MapGen.W + 1:
			var wall := x < MapGen.W and gen.is_wall(x, y)
			if wall and run < 0:
				run = x
			elif not wall and run >= 0:
				var shape := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2(x - run, 1) * TILE
				shape.shape = rect
				shape.position = Vector2(run + (x - run) / 2.0, y + 0.5) * TILE
				walls.add_child(shape)
				run = -1
			if x == MapGen.W:
				continue
			var c := Vector2i(x, y)
			var v := gen.cell(x, y)
			if v == MapGen.ROOM:
				set_tile(c, int(floors[rng.randi() % floors.size()]))
			elif v == MapGen.CORR:
				set_tile(c, corridor)
			elif wall:
				set_tile(c, T_WALL)
	var own: Dictionary = RoomLayouts.FLOORS.get(area, {})
	for i in gen.rooms.size():
		if own.has(gen.names[i]):
			var r := gen.rooms[i]
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					set_tile(Vector2i(x, y), own[gen.names[i]])


## random spot in a random room: where dog packs with no post wander to
func random_room_point() -> Vector2:
	var i := rng.randi() % gen.rooms.size()
	return cell_center(random_cell_in_room(i))


func _build_astar() -> void:
	astar.region = Rect2i(0, 0, MapGen.W, MapGen.H)
	astar.cell_size = Vector2(TILE, TILE)
	astar.offset = Vector2(TILE / 2.0, TILE / 2.0)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in MapGen.H:
		for x in MapGen.W:
			if not gen.is_floor(x, y):
				astar.set_point_solid(Vector2i(x, y), true)


func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c) * TILE + Vector2(TILE, TILE) * 0.5


func room_rect_px(i: int) -> Rect2:
	var r := gen.rooms[i]
	return Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE)


## random floor cell inside a room, away from its walls and from what must stay in reach
func random_cell_in_room(i: int, margin: int = 1) -> Vector2i:
	return _random_cell(gen.rooms[i], margin)


func _random_cell(r: Rect2i, margin: int = 1) -> Vector2i:
	var mx := mini(margin, (r.size.x - 1) / 2)
	var my := mini(margin, (r.size.y - 1) / 2)
	var c := r.get_center()
	for k in 30:
		c = Vector2i(rng.randi_range(r.position.x + mx, r.end.x - 1 - mx),
			rng.randi_range(r.position.y + my, r.end.y - 1 - my))
		if is_open(c) and not _kept_clear(c):
			return c
	return _open_spot(r)


## floor with nothing solid on it
func is_open(c: Vector2i) -> bool:
	return gen.is_floor(c.x, c.y) and not astar.is_point_solid(c)


func _kept_clear(c: Vector2i) -> bool:
	for k in _keep_clear:
		if absi(k.x - c.x) <= 1 and absi(k.y - c.y) <= 1:
			return true
	return false


## where a run begins (the Dormitory's own room, else the platform)
func start_point(platform: Vector2) -> Vector2:
	var i := gen.room_with("tag", "start")
	return platform if i < 0 else cell_center(gen.rooms[i].get_center()) + (platform - station.arrival_point())


## The start room is the subway station: the track along the north wall, a parked car, the platform and the route console.
func _spawn_station() -> void:
	var r := gen.rooms[gen.start_room]
	for x in range(r.position.x, r.end.x):  # the track, then the platform's edge
		set_tile(Vector2i(x, r.position.y), T_RAILS)
		set_tile(Vector2i(x, r.position.y + 1), T_PLATFORM)
	var car := Prop.make("train", cell_center(Vector2i(r.get_center().x, r.position.y)) + Vector2(0, -1))
	entities.add_child(car)
	if area == "city":  # the last train: it never left, and its doors are open
		car.variant = 1
		_add_body(car, Vector2.ZERO, Vector2(130, 14), false)
		for x: float in [-2.7, 0.0, 2.7]:
			var tube := Flicker.new()
			tube.color = Color(.80, .92, 1.0)
			tube.reach = 5.0
			tube.energy = 1.9
			tube.nerves = 1.4 if x != 0.0 else 3.0
			tube.position = car.position + Vector2(x * TILE, 9)
			tube.set_meta("inside", car.position + Vector2(x * TILE, 0))
			add_child(tube)
	else:
		_add_body(car, Vector2.ZERO, Vector2(54, 14), false)
	station = Station.new()
	station.world = self
	station.position = cell_center(Vector2i(r.position.x + 1, r.position.y + 1)) + Vector2(0, 6)
	entities.add_child(station)
	if gen.infos[gen.start_room].get("ammo", false):  # on the platform too, past the train, its back to the track
		var at := Vector2i(r.end.x - 4, r.position.y + 1)
		for y in 4:
			for x in range(-2, 3):
				_keep_clear.append(at + Vector2i(x, y))
		dispenser = Dispenser.new()
		dispenser.sells = "ammo"
		dispenser.world = self
		dispenser.position = cell_center(at) + Vector2(0, 5)
		entities.add_child(dispenser)
	if area != "city":
		var l := Lamp.make(Color(0.6, 0.8, 1.0), 6.4, 0.8)
		l.position = car.position + Vector2(0, 12)
		add_child(l)


## The computer against the north wall of its room. Never locked, and never in the boss room.
func _spawn_terminal(room: int) -> void:
	var c := _wall_spot(room, Vector2i(RoomLayouts.spot(gen.rooms[room], gen.infos[room]["console"]).floor()).x if gen.infos[room].has("console") else -1)
	var t := Terminal.new()
	t.world = self
	if Game.terminals_online.has(area):  # a resumed run: already rebooted
		t.state = Terminal.ONLINE
	t.position = cell_center(c) + Vector2(0, 6)
	entities.add_child(t)
	terminals.append(t)


## a cell against the north wall, the nearest to the middle with solid wall behind it (never in a
## corridor's mouth). The room's centre if there is none.
func _wall_spot(room: int, near_x: int = -1) -> Vector2i:
	var r := gen.rooms[room]
	var mid := near_x if near_x >= 0 else r.get_center().x
	var best := -1
	var behind := r.position.y - 1
	for x in range(r.position.x + 1, r.end.x - 1):
		if gen.is_wall(x - 1, behind) and gen.is_wall(x, behind) and gen.is_wall(x + 1, behind) \
				and (best < 0 or absi(x - mid) < absi(best - mid)):
			best = x
	var c := Vector2i(best, r.position.y) if best >= 0 else r.get_center()
	_keep_clear.append(c)
	_keep_clear.append(c + Vector2i(0, 1))
	return c


## what stands in the rooms: the computer, the relic (or floppy disk), the safe. The rest is in the lockers (Stashes)
func _spawn_items() -> void:
	for i in gen.rooms.size():
		if gen.infos[i].get("stone", false):
			_spawn_res_stone(i)
		if gen.infos[i].has("slot"):
			var sc := Vector2i(RoomLayouts.spot(gen.rooms[i], gen.infos[i]["slot"]).floor())
			for y in range(0, 3):
				for x in range(-1, 2):
					_keep_clear.append(sc + Vector2i(x, y))
			slots = SlotMachine.new()
			slots.world = self
			slots.position = cell_center(sc)
			entities.add_child(slots)
		if gen.infos[i].get("drugs", false):
			dispenser = Dispenser.new()
			dispenser.world = self
			dispenser.position = cell_center(_wall_spot(i, gen.rooms[i].position.x + 2)) + Vector2(0, 2)  # clear of the shelves
			entities.add_child(dispenser)
		match str(gen.infos[i].get("item", "")):
			"computer":
				_spawn_terminal(i)
			"relic":
				_spawn_relic(i)
			"safe":
				safe = Safe.new()
				safe.world = self
				safe.position = cell_center(_wall_spot(i)) + Vector2(0, 6)
				entities.add_child(safe)


## the floor cell nearest a room's middle
func _open_spot(r: Rect2i) -> Vector2i:
	var best := r.get_center()
	var best_d := INF
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var d := Vector2(Vector2i(x, y) - r.get_center()).length()
			if d < best_d and is_open(Vector2i(x, y)):
				best_d = d
				best = Vector2i(x, y)
	return best


func _spawn_doors() -> void:
	for i in gen.doors.size():
		var r: Rect2i = gen.doors[i]["rect"]
		var d := LockedDoor.new()
		d.world = self
		d.index = i
		d.key = str(gen.doors[i]["key"])
		d.size = Vector2(r.size) * TILE
		d.position = (Vector2(r.position) + Vector2(r.size) / 2.0) * TILE
		entities.add_child(d)
		locked_doors.append(d)
		if not d.is_open():
			_set_door_solid(d, true)


func _set_door_solid(d: LockedDoor, on: bool) -> void:
	_door_cells(d, on)
	forget_widths()


func _door_cells(d: LockedDoor, on: bool) -> void:
	var r: Rect2i = gen.doors[d.index]["rect"]
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			astar.set_point_solid(Vector2i(x, y), on)


## every machine: a door just opened. The host lets out what was waiting behind it.
func on_door_opened(d: LockedDoor) -> void:
	_set_door_solid(d, false)
	if puppet:
		return
	sfx_at("clank", d.global_position, 2.0, -0.2)
	sfx_at("drag", d.global_position, 0.0, 0.0)
	_spawn_reachable(d.global_position)


## The area's boss, in its own room; the Cantina's has none and starts as far from the station as it can.
## Dead for good once killed in this run.
func _spawn_boss() -> void:
	if Game.bosses_killed.has(area) or data["boss"] == "":
		return
	if data["boss"] == "ravener":
		_spawn_ravener()
		return
	var ri := gen.boss_room
	var r := gen.rooms[ri]
	var arena := room_rect_px(ri).grow(-20)
	var at := cell_center(r.get_center() + Vector2i(0, 2))
	var st := gen.stamp_of("arena")
	if not st.is_empty():  # the arena layout says where the boss stands
		var b_cells := RoomTemplates.cells({"rows": st["rows"]}, "B")
		if not b_cells.is_empty():
			at = cell_center(Vector2i(st["origin"]) + b_cells[0])
	room_boss = create_enemy(str(data["boss"]))
	room_boss.world = self
	room_boss.position = at
	if room_boss is Boss:
		(room_boss as Boss).arena = arena
	else:
		room_boss.leashed = true
		room_boss.home = arena
	add_enemy(room_boss)
	_build_boss_doors(ri)


func _spawn_ravener() -> void:
	var from := cell_center(gen.rooms[gen.start_room].get_center())
	var best := from
	var most := 0.0
	for i in gen.rooms.size():
		var at := cell_center(_open_spot(gen.rooms[i]))
		var way := find_path(from, at)
		if way.size() > most and way[-1].distance_to(at) < 24.0:  # not behind a shut door
			most = way.size()
			best = at
	var b := create_enemy("ravener")
	b.world = self
	b.position = best
	_keep_clear.append(Vector2i((best / TILE).floor()))
	add_enemy(b)


## this spot, or the nearest free one if something solid stands there
func open_near(at: Vector2) -> Vector2:
	var c := Vector2i((at / TILE).floor())
	if is_open(c):
		return at
	var best := at
	var best_d := INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var n := c + Vector2i(x, y)
			if is_open(n) and cell_center(n).distance_to(at) < best_d:
				best_d = cell_center(n).distance_to(at)
				best = cell_center(n)
	return best


## a room the Ravener can walk to from `from`, not the station
func prowl_point(from: Vector2) -> Vector2:
	for k in 8:
		var i := randi() % gen.rooms.size()
		if i == gen.start_room or i == merchant_room:
			continue
		var at := cell_center(random_cell_in_room(i, 2))
		var way := find_path(from, at)
		if not way.is_empty() and way[-1].distance_to(at) < 24.0:
			return at
	return from


## a shutter on every corridor mouth of the boss room (the floor cells just outside its edges)
func _build_boss_doors(ri: int) -> void:
	var r := gen.rooms[ri]
	boss_room_rect = room_rect_px(ri)
	var sides := []  # [cells along the side, true if the side is horizontal]
	for y in [r.position.y - 1, r.end.y]:
		var row: Array[Vector2i] = []
		for x in range(r.position.x, r.end.x):
			row.append(Vector2i(x, y))
		sides.append([row, true])
	for x in [r.position.x - 1, r.end.x]:
		var col: Array[Vector2i] = []
		for y in range(r.position.y, r.end.y):
			col.append(Vector2i(x, y))
		sides.append([col, false])
	for side in sides:
		var run: Array[Vector2i] = []
		for c: Vector2i in side[0] + [Vector2i(-99, -99)]:  # a sentinel closes the last run
			if c.x >= 0 and gen.is_floor(c.x, c.y):
				run.append(c)
			elif not run.is_empty():
				_add_boss_door(run)
				run = []


func _add_boss_door(cells: Array[Vector2i]) -> void:
	var lo := cells[0]
	var hi := cells[cells.size() - 1]
	var d := BossDoor.new()
	d.world = self
	d.size = Vector2(hi - lo + Vector2i.ONE) * TILE
	d.position = (Vector2(lo) * TILE + Vector2(hi + Vector2i.ONE) * TILE) / 2.0
	entities.add_child(d)
	boss_doors.append(d)


## host: lock the boss room once a player has stayed inside for a moment, open it when it's over
func _tick_boss_doors(delta: float) -> void:
	if boss_doors.is_empty():
		return
	var boss_alive := is_instance_valid(room_boss) and not room_boss.dead
	var inside := false
	var in_doorway := false
	for p in alive_players():
		if boss_room_rect.has_point(p.global_position):
			inside = true
		for d in boss_doors:
			if Rect2(d.position - d.size / 2.0, d.size).grow(6.0).has_point(p.global_position):
				in_doorway = true
	_inside_t = _inside_t + delta if inside else 0.0
	var lock := doors_locked
	if not boss_alive or not inside:
		lock = false
	elif _inside_t >= DOOR_LOCK_DELAY and not in_doorway:
		lock = true
	if lock != doors_locked:
		_set_doors_locked(lock)
		if lock:
			sfx("slam", 2.0, -0.2)
			say("THE DOORS SEAL BEHIND YOU", Color(1.0, 0.45, 0.3))
		else:
			sfx("servo", 0.0, 0.1)
			if not boss_alive:
				say("THE DOORS OPEN", Color(0.6, 1.0, 0.7))
	_update_door_shutters(delta)


func _set_doors_locked(on: bool) -> void:
	doors_locked = on
	_update_door_shutters(0.0)


## each shutter follows the lock, except that it opens for a teammate waiting outside it
## (DOOR_ALLY_WAIT s) and stays open until they're through
func _update_door_shutters(delta: float) -> void:
	for d in boss_doors:
		var rect := Rect2(d.position - d.size / 2.0, d.size)
		var waiting := false
		var in_way := false
		for p in alive_players():
			var at := p.global_position
			if rect.grow(6.0).has_point(at):
				in_way = true
			if not boss_room_rect.has_point(at) and rect.grow(30.0).has_point(at):
				waiting = true
		d.wait_t = d.wait_t + delta if waiting and doors_locked else 0.0
		var dogs := false
		for q: Variant in _late + _called:  # some may be dead and gone
			var e := (q as Enemy) if is_instance_valid(q) else null
			if e and not e.dead and (rect.grow(6.0).has_point(e.global_position) \
					or (rect.grow(30.0).has_point(e.global_position) and not boss_room_rect.has_point(e.global_position))):
				dogs = true
		var was := d.for_ally
		d.for_ally = doors_locked and (dogs or d.wait_t >= DOOR_ALLY_WAIT or (d.for_ally and (waiting or in_way)))
		d.set_locked(doors_locked and not d.for_ally)
		if d.for_ally and not was and dogs:
			sfx_at("servo", d.position, 2.0, 0.1)


## The relic (or floppy disk): where the room's own layout wants it, else against the north wall.
func _spawn_relic(room: int) -> void:
	var st := gen.stamp_of("relic", room)
	var spot: Vector2i
	if gen.infos[room].has("at"):
		spot = Vector2i(RoomLayouts.spot(gen.rooms[room], gen.infos[room]["at"]).floor())
	elif st.is_empty():
		spot = _wall_spot(room)
	else:
		spot = Vector2i(st["origin"]) + RoomTemplates.cells({"rows": st["rows"]}, "R")[0]
	_keep_clear.append(spot)
	relic = Relic.new()
	relic.world = self
	relic.position = cell_center(spot) + Vector2(3 if gen.is_wall(spot.x - 1, spot.y) else 0, 6)  # clear of the wall
	entities.add_child(relic)


## Crypt: the resurrection stone, near the back of the Chapel
func _spawn_res_stone(room: int) -> void:
	var c := _wall_spot(room)
	res_stone = ResStone.new()
	res_stone.world = self
	res_stone.position = cell_center(c) + Vector2(0, 6)
	entities.add_child(res_stone)


# ------------------------------------------------------------------ monsters and furniture
## Puts out the monsters of every room and corridor that can be walked to and hasn't been
## filled yet: all of them at first but what lies behind a locked door, then that once it opens
## (`door`: where that one is).
func _spawn_reachable(door: Vector2 = Vector2.INF) -> void:
	var zones := gen.zones()
	if _spawned.is_empty():
		_spawned.resize(zones.size())
	var shut: Array[Rect2i] = []
	for d in locked_doors:
		if not d.is_open():
			shut.append(gen.doors[d.index]["rect"])
	var open := gen.reachable_zones(shut)
	for i in zones.size():
		if open[i] and not _spawned[i]:
			_spawned[i] = true
			if door != Vector2.INF and str(gen.infos[i].get("tag", "")) == "cemetery":
				_let_out(i, zones[i], door)
			else:
				_fill_zone(i, zones[i], door != Vector2.INF)


func _fill_zone(i: int, r: Rect2i, opened: bool = false) -> void:
	var info := gen.infos[i]
	var post := Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE).grow(-6.0)
	var crowd := area == "cantina" and str(info.get("item", "")) == "computer"
	if crowd:
		hall_room = i
	if str(info.get("tag", "")) == "cell":
		_fill_cell(gen.names[i], r, info)
		return
	if info.has("ambush"):
		var dog := _spawn_enemy_at_cell(Vector2i(RoomLayouts.spot(r, info["ambush"]).floor()), "dog") as Dog
		if dog:
			dog.post = post
			dog.pack = [dog]
			if opened:
				dog.ambush()
	if info.has("inmate"):
		var cell := _cell_rect(r, info["inmate"])
		var e := spawn_enemy(cell.get_center() + Vector2(8, 6), "inmate")
		if e:
			e.jailed = true
	for kind: String in info.get("has", {}):
		var pack: Array[Dog] = []
		for k in int(info["has"][kind]):
			var e := _spawn_enemy_at_cell(_random_cell(r, 1), kind)
			if e == null:
				continue
			e.post = post
			e.buried = str(info.get("tag", "")) == "cemetery"  # a resumed run: its door was open
			if crowd and kind == "zombie":  # the hall's crowd only leaves it after someone it has seen
				e.leashed = true
				e.home = post
				e.home_room = i
			if kind == "dog":
				pack.append(e as Dog)
		for d in pack:
			d.pack = pack


## The Crypt's cemetery, once its door gives way: the dead are up, and they all run for whoever opened it.
const HORDE_SPEED := Vector2(52, 70)  ## px/s, a survivor runs at 82


var _horde: Array = []  ## [cell, kind] still to appear: two per frame, so that nothing freezes


func _tick_horde() -> void:
	for k in mini(2, _horde.size()):
		var q: Array = _horde.pop_back()
		var e := _spawn_enemy_at_cell(q[0], q[1])
		if e:
			if e is Zombie:
				e.speed = q[2] if q.size() > 2 else rng.randf_range(HORDE_SPEED.x, HORDE_SPEED.y)
			e.aggro = true
			e.buried = true
			e.never_sleeps = q.size() > 2  # the extraction's: they come for the pod, wherever the players are


func _let_out(i: int, r: Rect2i, door: Vector2) -> void:
	for kind: String in gen.infos[i]["has"]:
		for k in int(gen.infos[i]["has"][kind]):
			var c := _random_cell(r, 1)
			for again in 2:  # more of them near the door
				var other := _random_cell(r, 1)
				if cell_center(other).distance_to(door) < cell_center(c).distance_to(door):
					c = other
			_horde.append([c, kind])
	sfx_at("roar", door, 4.0, -0.2)
	sfx_at("zombie_growl", door, 2.0, 0.0)
	sfx_at("zombie_moan", door, 4.0, 0.1)
	shake_area(5.0)
	say("THE DEAD ARE UP", Color(1.0, 0.4, 0.3))


## a bright lamp over Green's or White's cell: what goes on in there is meant to be seen
func _light_cells() -> void:
	for i in gen.rooms.size():
		if str(gen.infos[i].get("tag", "")) != "cell":
			continue
		var l := Lamp.make(Color(1.0, 0.92, 0.8), 9.0, 1.2)
		l.position = room_rect_px(i).get_center()
		add_child(l)


## Green's or White's cell: he's in there, fighting a few monsters. Once beaten, all that's left is the furniture.
func _fill_cell(id: String, r: Rect2i, info: Dictionary) -> void:
	if Game.cells["open"].has(id) or Game.rivals_beaten.has(id):
		return
	var boss := spawn_enemy(cell_center(_open_spot(r)), str(Game.RIVALS[id]["kind"])) as Rival
	if boss == null:
		return
	boss.home = Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE)
	for kind: String in info["has"]:
		for k in int(info["has"][kind]):
			var e := _spawn_enemy_at_cell(_random_cell(r, 1), kind)
			if e:
				boss.add_victim(e)


## what stands in the rooms laid out by hand
## whoever a grapple dragged into the cell isn't left locked up in there
func _let_go() -> void:
	if not jail.has_area():
		return
	for p in alive_players():
		if jail.has_point(p.global_position) and not p.pulling:
			p.global_position.y = jail.end.y + 10.0


## the police station's cell, px, from its two corners
func _cell_rect(r: Rect2i, corners: String) -> Rect2:
	var q := corners.split("-")
	var from := RoomLayouts.spot(r, q[0]) - Vector2(.5, .5)
	return Rect2(from * TILE, (RoomLayouts.spot(r, q[1]) + Vector2(.5, .5) - from) * TILE)


func _lay_out() -> void:
	for q: Array in RoomLayouts.TRAILS.get(area, []):
		var points: Array = q[1]
		if q[0] == "lockers":
			for c: Vector2i in points:
				for i in gen.halls.size():
					if gen.halls[i].has_point(c):
						stashes.stand(gen.rooms.size() + i, cell_center(c) + Vector2(0, -2))
						break
			continue
		if q[0] == "street":
			for o: Array in points:
				if o[0] == "beacon":  # on top of a barrier
					var amber := Flicker.new()
					amber.color = Color(1.0, 0.55, 0.15)
					amber.reach = 5.5
					amber.energy = 1.1
					amber.nerves = 1.2
					amber.position = o[1] * TILE
					add_child(amber)
					_prop("beacon", o[1] * TILE)
					continue
				var face: float = o[2] if o.size() > 2 and o[2] is float else RoomLayouts.FACING[o[2] if o.size() > 2 else "south"]
				var it: Prop
				if RoomLayouts.SOLID.has(o[0]):
					var size: Vector2 = RoomLayouts.SOLID[o[0]][0]
					it = _solid_prop(o[0], o[1] * TILE, size if absf(cos(deg_to_rad(face))) > .7 else Vector2(size.y, size.x), RoomLayouts.SOLID[o[0]][1])
				else:
					it = _prop(o[0], o[1] * TILE)
				it.face = face
				it.placed = true
				it.variant = o[3] if o.size() > 3 else 0
			continue
		var trail := _prop(q[0], points[-1] * TILE)
		trail.path.assign(points)
	for i in gen.rooms.size():
		var r := gen.rooms[i]
		for q: Array in RoomLayouts.of(area, gen.names[i]):
			var what: String = q[0]
			var at := RoomLayouts.spot(r, q[1]) * TILE
			if what == "vent":
				var c := Vector2i((at / TILE).floor())
				grates.append(c)
				_prop(what, cell_center(c))
				continue
			if what == "neon":
				var l := Flicker.new()
				l.color = Color(.78, .92, 1.0)
				l.reach = 10.0
				l.energy = 1.5
				l.nerves = 1.6
				l.tube = Vector2(at.x, r.position.y * TILE)
				l.position = l.tube + Vector2(0, 2.6 * TILE)
				add_child(l)
				_own_light.append(i)
				continue
			if what == "lamp":
				var warm := Lamp.make(Color(1.0, 0.72, 0.42), 6.0, 0.75)
				warm.position = at
				add_child(warm)
				_own_light.append(i)
				continue
			if what == "sparks":  # a light that keeps failing, with no tube
				var torn := Flicker.new()
				torn.color = Color(.62, .34, 1.0)
				torn.reach = 7.0
				torn.energy = 1.5
				torn.nerves = 2.2
				torn.position = at
				add_child(torn)
				_own_light.append(i)
				continue
			if what == "ward_window":  # what comes through it
				var pale := Lamp.make(Color(0.86, 0.88, 0.62), 4.2, 0.55)
				pale.position = Vector2(at.x, (r.position.y + 1.3) * TILE)
				add_child(pale)
				_prop(what, at)
				continue
			if what == "glow":
				var green := Lamp.make(Color(0.4, 0.75, 1.0) if q.size() > 2 else Color(0.4, 1.0, 0.55), 3.6, 0.8)
				green.position = at
				add_child(green)
				continue
			if what == "target_down":
				var t := _prop(what, at)
				t.turn = q[2]
				t.variant = q[3]
				continue
			if what == "bars":
				var side := str(q[1]).split("-")
				var from := Vector2i(RoomLayouts.spot(r, side[0]).floor())
				for x in range(from.x, int(RoomLayouts.spot(r, side[1]).x) + 1):
					if gen.is_wall(x, from.y):
						_prop(what, cell_center(Vector2i(x, from.y)))
				continue
			if what == "holding_cell":
				var cell := _cell_rect(r, q[1])
				var front := _solid_prop("cell_bars", Vector2(cell.get_center().x, cell.end.y), Vector2(cell.size.x, 4), true)
				front.variant = 1  # with its gate
				_solid_prop("cell_bars", Vector2(cell.position.x, cell.get_center().y), Vector2(4, cell.size.y), true)
				jail = cell
				_block(cell.grow(-7.0))  # nobody else ends up in there
				continue
			if what == "queue":  # a rope between posts
				var tips := str(q[1]).split("-")
				_solid_prop(what, at, Vector2((RoomLayouts.spot(r, tips[1]) - RoomLayouts.spot(r, tips[0])).x * TILE, 5), true).placed = true
				continue
			if what == "op_lamp":
				var white := Lamp.make(Color(0.88, 0.96, 1.0), 6.5, 1.5)
				white.position = at
				add_child(white)
				_own_light.append(i)
				_prop(what, at)
				continue
			if what == "stained_glass":  # what comes through it
				var hue := Lamp.make([Color(1.0, 0.42, 0.30), Color(0.45, 0.50, 1.0)][q[2]], 4.6, 0.8)
				hue.position = Vector2(at.x, (r.position.y + 1.5) * TILE)
				add_child(hue)
			if what == "carpet":
				var corners := str(q[1]).split("-")
				_prop(what, at).size = (RoomLayouts.spot(r, corners[1]) - RoomLayouts.spot(r, corners[0]) + Vector2.ONE) * TILE
				continue
			if what in ["drawing", "black_blood", "number_board", "wall_screen", "stained_glass"]:
				_prop(what, at).variant = q[-1]
				continue
			if what in ["meat_rail", "wall_wire"]:
				var ends := str(q[1]).split("-")
				_prop(what, at).size = Vector2((RoomLayouts.spot(r, ends[1]) - RoomLayouts.spot(r, ends[0])).x * TILE, 0)
				continue
			if what == "chairs_round":  # with their backs to the outside
				for k in int(q[2]):
					var out := Vector2.DOWN.rotated((k + 0.5) * TAU / int(q[2]))
					var seat := _solid_prop("poker_chair", at + out * float(q[3]) * TILE, RoomLayouts.SOLID["poker_chair"][0], true)
					seat.face = -rad_to_deg(Vector2.DOWN.angle_to(out))
					seat.placed = true
				continue
			var face: float = RoomLayouts.FACING[q[2] if q.size() > 2 else "south"]
			if not RoomLayouts.SOLID.has(what):
				var s := _prop(what, at)
				s.face = face
				s.placed = true
				s.variant = q[3] if q.size() > 3 else 0
				continue
			at -= Vector2.DOWN.rotated(-deg_to_rad(face)) * RoomLayouts.BACK
			if what == "locker":
				stashes.stand(i, at, face)
				continue
			if what == "stone_angel":
				var angel := StoneAngel.new()
				angel.world = self
				angel.position = at
				entities.add_child(angel)
			if what == "cocoon":
				var egg := Cocoon.new()
				egg.world = self
				egg.position = at
				entities.add_child(egg)
				cocoons.append(egg)
				if not Game.bosses_killed.has(area):
					var hull := create_enemy("cocoon")
					hull.world = self
					hull.position = CocoonHull.spot(egg)
					add_enemy(hull)
			if what in ["swing", "jukebox"]:
				var toy := (Swing.new() as Node2D) if what == "swing" else (Jukebox.new() as Node2D)
				toy.set("world", self)
				toy.position = at
				entities.add_child(toy)
			if what == "loot_safe":
				stashes.stand_safe(i, at, RoomLayouts.SOLID[what][0], q[3])
				continue
			var size: Vector2 = RoomLayouts.SOLID[what][0]
			var it := _solid_prop(what, at, size if fmod(face, 180.0) == 0.0 else Vector2(size.y, size.x), RoomLayouts.SOLID[what][1])
			if what == "bunk":
				it.turned = face == 180.0
			else:
				it.face = face
			it.placed = true
			it.variant = q[3] if q.size() > 3 else int(what == "drawers")


func _dress_rooms() -> void:
	for i in gen.rooms.size():
		if str(gen.infos[i].get("tag", "")) == "cemetery":
			_cemetery_dressing(i)
	if area == "city":
		_city_dressing()


## Cantina: the kitchen takes the hall's north-east corner. What cooks stands along the wall, the serving
## counter closes the south side, and the way in is on the west.
func _set_up_kitchen() -> void:
	if area != "cantina":
		return
	var hall := Rect2i()
	for i in gen.rooms.size():
		if str(gen.infos[i].get("item", "")) == "computer" and gen.rooms[i].get_area() > hall.get_area():
			hall = gen.rooms[i]
	if hall.size.x < 20 or hall.size.y < 14:
		return
	kitchen = Rect2i(hall.end.x - 10, hall.position.y, 10, 6)
	for y in range(kitchen.position.y, kitchen.end.y):
		for x in range(kitchen.position.x, kitchen.end.x):
			set_tile(Vector2i(x, y), T_TILE)
	var wall := kitchen.position.y * TILE + 7.0
	var right := kitchen.end.x * TILE
	for unit: Array in [["fridge", 1.0, 30], ["sink", 3.0, 32], ["stove", 5.0, 32], ["counter", 6.5, 16], ["shelf", 8.0, 30]]:
		var at := Vector2(right - float(unit[1]) * TILE, wall)
		var size := Vector2(unit[2], 10)
		if not _covered(Rect2(at - size / 2.0, size)).any(func(c: Vector2i) -> bool: return _kept_clear(c) or _by_corridor(c, 1)):
			_solid_prop(unit[0], at, size)
	_solid_prop("serving", Vector2(right - 56, (kitchen.end.y - 1) * TILE + 8), Vector2(112, 12), true)
	for lamp: Array in [[5.0, 1.9, 4.6, 1.0], [3.5, 5.4, 3.6, 0.7]]:
		var l := Lamp.make(Color(1.0, 0.82, 0.55), lamp[2], lamp[3])
		l.position = Vector2(right - float(lamp[0]) * TILE, (kitchen.position.y + float(lamp[1])) * TILE)
		add_child(l)


## The Crypt's cemetery: rows of graves on earth, some of them open, on both sides of a paved way that
## leads from the door to the mausoleum at the far end; dead trees, and the cold light of a few lanterns.
func _cemetery_dressing(i: int) -> void:
	var r := gen.rooms[i]
	var dice := RandomNumberGenerator.new()  # the same graves every run
	dice.seed = 5
	var way := r.position.y + r.size.y / 2 - 1  # three cells wide, facing the corridor
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			set_tile(Vector2i(x, y), T_SLAB if y >= way and y < way + 3 else T_GRAVEYARD)
	_solid_prop("mausoleum", Vector2(r.end.x - 2.5, way + 1.0) * TILE, Vector2(56, 36))
	for top: int in [r.position.y + 1, r.position.y + 5, way + 4, way + 8]:
		for k in 5:
			var c := Vector2i(r.position.x + 1 + k * 4 + dice.randi_range(0, 1), top)
			if dice.randf() < 0.1:
				if k > 0:  # never by the door
					_solid_prop("dead_tree", cell_center(c), Vector2(9, 9))
				continue
			var stone := _solid_prop("tomb", cell_center(c) + Vector2(0, -3), Vector2(14, 6))
			stone.variant = dice.randi_range(0, 3)
			if dice.randf() < 0.35:  # whoever lay there got out
				_solid_prop("open_grave", cell_center(c) + Vector2(0, 16), Vector2(14, 22))
			else:
				_prop("grave", cell_center(c) + Vector2(0, 16))
	for x in [r.position.x + 5, r.position.x + 13]:
		for y in [way - 1, way + 3]:
			_solid_prop("lantern", cell_center(Vector2i(x, y)), Vector2(5, 5))
			var l := Flicker.new()
			l.reach = 5.2
			l.color = Color(0.55, 0.8, 1.0)
			l.energy = 1.4
			l.position = cell_center(Vector2i(x, y))
			add_child(l)


## ------------------------------------------------------------------ the city
## outdoors: a street, the park or the landing pad's square
func is_street(c: Vector2i) -> bool:
	if area != "city" or not gen.is_floor(c.x, c.y):
		return false
	return tiles[c.y * MapGen.W + c.x] in [T_ROAD, T_PAVING, T_LINE_H, T_LINE_V, T_CROSSING, T_PAD, T_GRAVEYARD]


func _streets() -> Array[Rect2i]:
	return gen.halls.filter(func(h: Rect2i) -> bool: return mini(h.size.x, h.size.y) >= 5)


## the floors: roads between two pavements, crossings, the park, the pad; tiles in the shops
func _pave() -> void:
	for h in _streets():
		var along := h.size.x >= h.size.y
		var wide := mini(h.size.x, h.size.y)
		for y in range(h.position.y, h.end.y):
			for x in range(h.position.x, h.end.x):
				var across := y - h.position.y if along else x - h.position.x
				var t := T_ROAD
				if wide >= 7 and maxi(h.size.x, h.size.y) > 8:
					if across == 0 or across == wide - 1:
						t = T_PAVING
					elif across == wide / 2 and (x if along else y) % 3 != 0:
						t = T_LINE_H if along else T_LINE_V
				set_tile(Vector2i(x, y), t)
	for h in _streets():  # where two of them meet: no pavement across the way, and a crossing just before
		for o in _streets():
			if h == o or not h.grow(1).intersects(o):
				continue
			var joint := h.grow(1).intersection(o)
			for y in range(joint.position.y, joint.end.y):
				for x in range(joint.position.x, joint.end.x):
					set_tile(Vector2i(x, y), T_CROSSING if mini(o.size.x, o.size.y) >= 7 and h.size.x * h.size.y > o.size.x * o.size.y else T_ROAD)
	for i in gen.rooms.size():
		var r := gen.rooms[i]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				var to_edge := mini(mini(x - r.position.x, r.end.x - 1 - x), mini(y - r.position.y, r.end.y - 1 - y))
				match gen.names[i]:
					"pod":
						set_tile(c, T_PAVING if to_edge < 2 else T_PAD)
					"park":
						var way := absi(y - r.get_center().y) <= 1 or absi(x - r.get_center().x) <= 1
						set_tile(c, T_PAVING if way else T_GRAVEYARD)
					"market", "hospital":
						set_tile(c, T_TILE)
					"memorial":
						set_tile(c, T_SLAB)
					"diner":
						set_tile(c, T_CHECKER)


func _spawn_extraction() -> void:
	var i := gen.room_with("tag", "pod")
	if i < 0:
		return
	var c := gen.rooms[i].get_center()
	extraction = Extraction.new()
	extraction.world = self
	extraction.room = i
	extraction.position = cell_center(c)
	entities.add_child(extraction)
	_add_body(extraction, Vector2.ZERO, Vector2(28, 22), false)


## the stone against the back of its room, two rows of candles leading to it; Gold, when he's there
func _spawn_memorial() -> void:
	var i := gen.room_with("tag", "memorial")
	if i < 0:
		return
	var r := gen.rooms[i]
	var x := (r.position.x + r.size.x / 2.0) * TILE
	memorial = Memorial.new()
	memorial.world = self
	memorial.position = Vector2(x, (r.position.y + 2) * TILE)
	entities.add_child(memorial)
	_add_body(memorial, Vector2.ZERO, Vector2(76, 26), false)
	for side in [-1, 1]:
		for k in 3:
			_solid_prop("candles", Vector2(x + side * 34, memorial.position.y + 44 + k * 30), Vector2(7, 7), true)
		_solid_prop("bench", Vector2(x + side * 76, memorial.position.y + 78), Vector2(22, 7)).face = 180.0  # facing it
		_solid_prop("bench", Vector2(x + side * 76, memorial.position.y + 118), Vector2(22, 7)).face = 180.0


## everyone builds him once the host says he's here
func _tick_gold() -> void:
	if gold or memorial == null or not Game.gold_here:
		return
	gold = GoldNpc.new()
	gold.world = self
	gold.position = memorial.position + Vector2(0, 40)
	entities.add_child(gold)
	_add_body(gold, Vector2.ZERO, Vector2(13, 13), false)


## something solid in a street, or in one of the squares: only if one can walk all the way around it
func _street_prop(what: String, at: Vector2, size: Vector2, low: bool = false) -> Prop:
	var cells := _covered(Rect2(at - size / 2.0, size))
	for c in cells:
		if _kept_clear(c) or (extraction and cell_center(c).distance_to(extraction.position) < Extraction.RADIUS + 24.0):
			return null
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not is_open(c + Vector2i(dx, dy)):
					return null
	return _solid_prop(what, at, size, low)


## Wrecks, buses across the road, dumpsters, barriers, street lamps (some still work); a fountain in the park.
func _city_dressing() -> void:
	var dice := RandomNumberGenerator.new()  # the same streets every run
	dice.seed = 11
	for d in locked_doors:  # nothing in front of the wall
		var r: Rect2i = gen.doors[d.index]["rect"]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x - 2, r.end.x + 5):
				_keep_clear.append(Vector2i(x, y))
		for y in [r.position.y + 1, r.end.y - 2]:  # lit, power or not: it's what bars the way
			var warm := Lamp.make(Color(1.0, 0.62, 0.35), 5.0, 1.4)
			warm.position = cell_center(Vector2i(r.position.x - 3, y))
			add_child(warm)
	for h in _streets():
		var along := h.size.x >= h.size.y
		var long := maxi(h.size.x, h.size.y)
		if long < 20:
			continue
		var at := func(far: float, across: float) -> Vector2:  # tiles along the street, and from its middle
			var mid := Vector2(h.position) + Vector2(h.size) / 2.0
			return (Vector2(h.position.x + far, mid.y + across) if along else Vector2(mid.x + across, h.position.y + far)) * TILE
		var k := 3.0 + dice.randf() * 3.0
		var side := 1.0
		while k < long - 2:  # lamps, on one pavement then the other
			var lamp := _street_prop("streetlamp", at.call(k, 2.9 * side), Vector2(5, 5), true)
			if lamp:
				lamp.turned = side > 0.0
				if dice.randf() < 0.6:
					var l := Flicker.new() if dice.randf() < 0.3 else Lamp.new()
					l.reach = 6.5
					l.color = Color(1.0, 0.8, 0.5)
					l.energy = 1.2
					l.position = lamp.position + Vector2(0, -10 * side)
					add_child(l)
			k += 9.0 + dice.randf() * 4.0
			side = -side
		k = 6.0 + dice.randf() * 4.0
		while k < long - 5:
			var lane := 1.3 if dice.randf() < 0.5 else -1.3
			match dice.randi() % 9:
				0:
					_street_prop("bus", at.call(k, lane * 0.7), Vector2(92, 26))
				1, 2, 3, 4:
					var car := _street_prop("car", at.call(k, lane), Vector2(38, 14))
					if car:
						car.variant = dice.randi() % 5
				5, 6:
					_street_prop("barrier", at.call(k, lane), Vector2(28, 7))
					_street_prop("barrier", at.call(k + (0.0 if along else 2.6), -lane), Vector2(28, 7))
				7:
					_street_prop("dumpster", at.call(k, -2.0) if along else at.call(k, lane), Vector2(24, 12))
				8:
					_street_prop("kiosk", at.call(k, -2.0) if along else at.call(k, lane), Vector2(20, 12))
			if dice.randf() < 0.2:
				var body := _prop("corpse", at.call(k + 2.5, -lane))
				body.placed = true
				body.face = [0.0, 90.0, 180.0, 270.0][dice.randi() % 4]
			k += 6.0 + dice.randf() * 4.0
	var park := gen.rooms[gen.room_with("tag", "park")]
	_solid_prop("fountain", cell_center(park.get_center()), Vector2(40, 34))
	var sq := gen.rooms[extraction.room]
	for x in [sq.position.x + 2, sq.end.x - 3]:
		for y in [sq.position.y + 2, sq.end.y - 3]:
			var c := cell_center(Vector2i(x, y))
			_solid_prop("floodlight", c, Vector2(8, 8), true)
			var l := Lamp.make(Color(0.8, 0.9, 1.0), 10.0, 1.3)
			l.position = c.lerp(extraction.position, 0.25)
			add_child(l)


## host: a monster nobody saw goes away without a trace
func dismiss(e: Enemy) -> void:
	enemies.erase(e)
	enemy_by_id.erase(e.net_id)
	e.queue_free()


## ------------------------------------------------------------------ boss regeneration
const BOSS_REGEN := 0.2  ## fraction of max health per second while nobody is in the boss room


## host: a boss that nobody is fighting (no living player inside its room) heals back quickly,
## so it can't be whittled down from a doorway or a corridor
func _tick_boss_regen(delta: float) -> void:
	for e in enemies:
		if not e.is_boss or e.dead or e.kind == "death" or e is Rival or e is Ravener or e.hp >= e.max_hp:  # these hunt you anywhere
			continue
		var room := room_rect_px(gen.boss_room)
		if e.home.has_area():  # its own room (the vault's rider, or an arena boss)
			room = e.home.grow(28.0)
		var anyone_in := false
		for p in alive_players():
			if room.has_point(p.global_position):
				anyone_in = true
				break
		if not anyone_in:
			e.hp = minf(e.max_hp, e.hp + e.max_hp * BOSS_REGEN * delta)


## lights out (the pale rider): every lamp dies down, flashlights still work
func set_dark(on: bool) -> void:
	dark = on


## healing multiplier at a spot: an enraged Famine halves all healing inside his hall
func heal_mult_at(pos: Vector2) -> float:
	for e in enemies:
		if e is Famine and not e.dead and e.mad and e.home.grow(28.0).has_point(pos):
			return 0.5
	return 1.0


## ------------------------------------------------------------------ Purple
var _smokes: Array = []  ## [position, when (Game.run_time) it clears] of Purple's smoke clouds (host)
const SMOKE_RADIUS := 40.0


## host: one of Purple's bodies left standing (clone skill)
func spawn_clone_body(p: Player, pos: Vector2, hp_now: float, no: int, invis: bool) -> PurpleBody:
	var params := {"owner": p.peer_id, "hp": hp_now, "mhp": float(p.max_hp), "no": no, "iv": invis}
	var id := new_id()
	emit(["st_add", id, "clone", pos, params])
	_structure_local(id, "clone", pos, params)
	return struct_by_id[id] as PurpleBody


## upgraded saber: a smoke cloud that hides whoever stands in it from the monsters
func spawn_smoke(pos: Vector2, life: float) -> void:
	spawn_hazard(pos, SMOKE_RADIUS, life, 0.0, 0.0, "smoke")
	_smokes.append([pos, Game.run_time + life])


func is_smoked(pos: Vector2) -> bool:
	if _smokes.is_empty():
		return false
	for i in range(_smokes.size() - 1, -1, -1):
		if float(_smokes[i][1]) < Game.run_time:
			_smokes.remove_at(i)
		elif (_smokes[i][0] as Vector2).distance_to(pos) < SMOKE_RADIUS:
			return true
	return false


## the net of one of Gold's drones
func throw_net(from: Vector2, dir: Vector2, stun: float) -> void:
	emit(["net", from, dir, 260.0, 200.0])
	_net_local(from, dir, 260.0, 200.0, stun, 0, puppet)


func _net_local(from: Vector2, dir: Vector2, spd: float, reach: float, stun: float,
		spiders: int, visual: bool, hostile: bool = false) -> PurpleNet:
	var n := PurpleNet.new()
	n.hostile = hostile
	n.world = self
	n.dir = dir
	n.speed = spd
	n.reach = reach
	n.stun = stun
	n.spiders = spiders
	n.visual_only = visual
	n.global_position = from
	glow.add_child(n)
	return n


## a boss throws a net at the players (Purple's net, the Banshee's silk trap): whoever it catches
## is dazed for 1.5 s and gets 4 mechanical spiders on them. `on_catch(player)` runs on the host.
func throw_hostile_net(from: Vector2, dir: Vector2, tint: Color = Color.WHITE,
		on_catch: Callable = Callable(), tough: bool = false) -> void:
	emit(["net", from, dir, 240.0, 220.0, tint])
	var n := _net_local(from, dir, 240.0, 220.0, 1.5, 4, puppet, true)
	n.modulate = tint
	n.on_catch = on_catch
	n.tough = tough


## the Prisoner's cleave: crescents racing away from him
func spawn_cleave(from: Enemy, dir: Vector2) -> void:
	emit(["cleave", from.global_position, dir])
	_cleave_local(from.global_position, dir, from, puppet)


func _cleave_local(at: Vector2, dir: Vector2, from: Enemy, visual: bool) -> void:
	var w := CleaveWave.new()
	w.world = self
	w.position = at
	w.dir = dir
	w.from = from
	w.dmg_mult = hostile_mult
	w.visual_only = visual
	glow.add_child(w)


## Green's Cleave waves, or what Purple's Parry sends (violet): one crescent that cuts the monsters
func saw_wave(at: Vector2, dir: Vector2, dmg: float, violet: bool = false) -> void:
	emit(["saw_wave", at, dir, violet])
	_saw_wave_local(at, dir, dmg, puppet, violet)


func _saw_wave_local(at: Vector2, dir: Vector2, dmg: float, visual: bool, violet: bool) -> void:
	var w := CleaveWave.new()
	w.world = self
	w.position = at
	w.dir = dir
	w.saw = dmg
	w.reach = CleaveWave.SAW_REACH
	w.violet = violet
	w.peer = attacker
	w.strike = strike
	w.visual_only = visual
	glow.add_child(w)


## who a melee swing would hit first (Grinder)
func melee_target(origin: Vector2, dir: Vector2, reach: float, arc_deg: float) -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e: Enemy in enemies:
		var to := e.global_position - origin
		var d := maxf(0.0, to.length() - e.hurt_radius)
		if e.dead or d > reach or d >= best_d or (d > 4.0 and absf(dir.angle_to(to)) > deg_to_rad(arc_deg) / 2.0):
			continue
		if has_los(origin, e.global_position):
			best = e
			best_d = d
	return best


## Exposed: everything within `radius` takes more damage for a while. Returns how many
func expose(center: Vector2, radius: float, seconds: float) -> int:
	var n := 0
	for e: Enemy in enemies:
		if not e.dead and not e.disguised and e.global_position.distance_to(center) < radius + e.hurt_radius \
				and has_los(center, e.global_position):
			e.exposed = maxf(e.exposed, seconds)
			n += 1
	return n


## the Prisoner's cleaver flies from `at` to `to` and stays there until drop_cleaver()
func throw_cleaver(from: Enemy, to: Vector2) -> void:
	emit(["cleaver", from.global_position, to])
	_cleaver_local(from.global_position, to, from, puppet)


func _cleaver_local(at: Vector2, to: Vector2, from: Enemy, visual: bool) -> void:
	_cleaver_gone_local()
	cleaver = ThrownCleaver.new()
	cleaver.world = self
	cleaver.position = at
	cleaver.to = to
	cleaver.from = from
	cleaver.dmg_mult = hostile_mult
	cleaver.visual_only = visual
	glow.add_child(cleaver)


## host: the Brood Queen tears one of her cocoons open, or (not `alive`) players destroyed it
func tear_cocoon(c: Cocoon, alive: bool = true) -> void:
	emit(["cocoon", cocoons.find(c)])
	c.tear()
	if is_instance_valid(c.hull) and not c.hull.dead:
		c.hull.vanish()
	sfx_at("splat", c.global_position, 4.0, -0.3)
	sfx_at("alien", c.global_position, 2.0 if alive else -4.0, 0.2 if alive else 0.6)
	spawn_gibs(c.global_position, 8 if alive else 16, true)
	shake_area(3.0)


## he picked it up, or died
func cleaver_gone() -> void:
	emit(["cleaver_gone"])
	_cleaver_gone_local()


func _cleaver_gone_local() -> void:
	if is_instance_valid(cleaver):
		cleaver.queue_free()
	cleaver = null


## ------------------------------------------------------------------ the dormitory vault
## The vault's door sits in the gap of its wall ring (D cells); this run's rider of the apocalypse
## waits inside (Game.RIDERS), asleep until the door is opened with the three floppy disks.
func _spawn_vault() -> void:
	if vault_room < 0:
		return
	var st := gen.stamp_of("vault")
	var origin: Vector2i = st["origin"]
	var t := {"rows": st["rows"]}
	var d_cells := RoomTemplates.cells(t, "D")
	var lo: Vector2i = d_cells[0]
	var hi: Vector2i = d_cells[0]
	for c: Vector2i in d_cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	vault_door = VaultDoor.new()
	vault_door.world = self
	vault_door.width = float(hi.x - lo.x + 1) * TILE
	vault_door.position = (cell_center(origin + lo) + cell_center(origin + hi)) / 2.0 + Vector2(0, TILE / 2.0)
	entities.add_child(vault_door)
	# the hall inside the wall ring: the rider never leaves it
	var rows: Array = st["rows"]
	var inner := Rect2(Vector2(origin + Vector2i(2, 2)) * TILE,
		Vector2(str(rows[0]).length() - 4, rows.size() - 4) * TILE)
	var b_cells := RoomTemplates.cells(t, "B")
	if Game.mask_this_run or Game.purple_won:
		return  # a resumed run whose rider was already beaten
	var rider := create_enemy(str(Game.RIDERS[Game.vault_rider()]["kind"]))
	rider.world = self
	rider.position = cell_center(origin + b_cells[0])
	rider.leashed = true
	rider.home = inner.grow(-10.0)
	add_enemy(rider)


## ------------------------------------------------------------------ hand-designed rooms
## the devil deal merchant behind his money table, on a rug (part of the map: every machine builds it)
func _spawn_merchant() -> void:
	var st := gen.stamp_of("merchant")
	if st.is_empty():
		return
	var c: Vector2i = Vector2i(st["origin"]) + RoomTemplates.cells({"rows": st["rows"]}, "M")[0]
	merchant = Merchant.new()
	merchant.world = self
	merchant.position = cell_center(c + Vector2i(0, 1)) + Vector2(0, 8)
	_prop("rug", merchant.position)
	entities.add_child(merchant)


## the props of every stamped layout (every machine: it's all part of the map)
func _apply_stamps() -> void:
	for st in gen.stamps:
		var t := RoomTemplates.layout(str(st["id"]), area)
		var origin: Vector2i = st["origin"]
		var props: Dictionary = t.get("props", {})
		for sym in props:
			for c in RoomTemplates.cells(t, sym):
				_keep_clear.append(origin + c)
			if t.get("round", false):
				for block in _prop_blocks(t, sym):
					_round_column(str(props[sym]), origin, block)
				continue
			for group in _prop_groups(t, sym):
				_prop_group(str(props[sym]), origin, group)


## a template's cells of one symbol, grouped into solid blocks: horizontal runs
func _prop_groups(t: Dictionary, sym: String) -> Array:
	var cells := RoomTemplates.cells(t, sym)
	var taken := {}
	var groups := []
	for c in cells:
		if taken.has(c):
			continue
		var run: Array[Vector2i] = [c]
		var n := c + Vector2i(1, 0)
		while n in cells:
			run.append(n)
			n += Vector2i(1, 0)
		for r in run:
			taken[r] = true
		groups.append(run)
	return groups


## a template's cells of one symbol, as connected blocks (4-neighbour)
func _prop_blocks(t: Dictionary, sym: String) -> Array:
	var cells := RoomTemplates.cells(t, sym)
	var seen := {}
	var blocks := []
	for c in cells:
		if seen.has(c):
			continue
		var block: Array[Vector2i] = []
		var todo: Array[Vector2i] = [c]
		seen[c] = true
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			block.append(p)
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = p + o
				if n in cells and not seen.has(n):
					seen[n] = true
					todo.append(n)
		blocks.append(block)
	return blocks


## a round column over a block of cells
func _round_column(what: String, origin: Vector2i, block: Array) -> void:
	var lo: Vector2i = block[0]
	var hi: Vector2i = block[0]
	for c: Vector2i in block:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var size := Vector2(hi - lo + Vector2i.ONE) * TILE
	var center := Vector2(origin + lo) * TILE + size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 3.0
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = center
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	body.add_child(shape)
	entities.add_child(body)
	_block(Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0))
	_prop(what, center).size = Vector2(radius, radius) * 2.0


## one solid block over the group's cells, with the prop repeated along it
func _prop_group(what: String, origin: Vector2i, group: Array) -> void:
	var lo: Vector2i = group[0]
	var hi: Vector2i = group[0]
	for c: Vector2i in group:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var top_left := Vector2(origin + lo) * TILE
	var size := Vector2(hi - lo + Vector2i.ONE) * TILE
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size - Vector2(4, 6)
	shape.shape = rect
	body.position = top_left + size / 2.0 + Vector2(0, 2)
	body.add_child(shape)
	entities.add_child(body)
	_block(Rect2(body.position - rect.size / 2.0, rect.size))
	var count := maxi(1, roundi(size.x / float((Prop.SIZE[what] as Vector2i).x)))
	for i in count:  # side by side along the run
		var x := top_left.x + size.x * (i + 0.5) / count
		_prop(what, Vector2(x, body.position.y)).size = Vector2(size.x / count, rect.size.y)


## ------------------------------------------------------------------ multiplayer revives
const REVIVE_RANGE := 26.0


## host: a living teammate holding Interact next to a downed body fills its revive ring
## (Net.REVIVE_TIME s). Letting go drains it; getting hurt while reviving resets it.
func _tick_revives(delta: float) -> void:
	for body in players:
		if not is_instance_valid(body) or not body.dead:
			continue
		if float(Net.players.get(body.peer_id, {}).get("down", 0.0)) <= 0.0:
			body.revive_progress = 0.0
			continue
		var helper: Player = null
		for p in alive_players():
			if p.inp.interact and p.global_position.distance_to(body.global_position) < REVIVE_RANGE:
				helper = p
				break
		if helper == null:
			body.revive_progress = maxf(0.0, body.revive_progress - delta)
			continue
		var health := helper.hp + helper.shield + helper.armor
		if health < float(body.get_meta("rv_health", health)):
			body.revive_progress = 0.0  # hit while reviving: start over
		body.set_meta("rv_health", health)
		body.revive_progress += delta / Net.REVIVE_TIME
		if int(body.revive_progress * 6.0) != int((body.revive_progress - delta / Net.REVIVE_TIME) * 6.0):
			sfx_at("beep", body.global_position, -8.0, 0.1)
		if body.revive_progress >= 1.0:
			Net.revive(body.peer_id)
			Net.award(helper.peer_id, "revives")


## what this machine's player is told: down and waiting, or next to a teammate to revive
func _revive_prompts() -> void:
	var me := player
	if me == null or not is_instance_valid(me):
		return
	var info: Dictionary = Net.players.get(me.peer_id, {})
	if me.dead:
		if float(info.get("down", 0.0)) > 0.0:
			hud.prompt = "YOU'RE DOWN  ·  %d S  ·  A TEAMMATE CAN HOLD %s NEXT TO YOU TO REVIVE YOU" % [
				ceili(float(info["down"])), Game.btn_for("interact")]
		return
	for body in players:
		if not is_instance_valid(body) or body == me or not body.dead:
			continue
		var left := float(Net.players.get(body.peer_id, {}).get("down", 0.0))
		if left > 0.0 and me.global_position.distance_to(body.global_position) < REVIVE_RANGE:
			hud.prompt = "HOLD %s: REVIVE %s  ·  %d S" % [Game.btn_for("interact"), Net.name_of(body.peer_id),
				ceili(left)]
			return


## host: the Death shows up here when Game.death_area says so, and leaves when it moves on
var death: Reaper = null


func _sync_death() -> void:
	var here := Game.death_area == area and not Game.death_suspended
	var present := death != null and is_instance_valid(death) and not death.dead
	if here and not present:
		var at := _death_spawn_point()
		death = create_enemy("death") as Reaper  # not spawn_enemy: the monster cap never keeps it out
		death.world = self
		death.position = at
		add_enemy(death)
		spark_burst(at)
	elif not here and present:
		spark_burst(death.global_position)
		sfx_at("wail", death.global_position, -6.0, 0.4)
		on_enemy_died(death)
		death.queue_free()
		death = null


## is the Death in this area right now? (every machine: clients see it as a replicated monster)
func _death_here() -> bool:
	for e in enemies:
		if is_instance_valid(e) and e.kind == "death" and not e.dead:
			return true
	return false


## a room away from every player (and never the station), so it doesn't land on someone's head
func _death_spawn_point() -> Vector2:
	var best := cell_center(gen.rooms[gen.start_room].get_center())
	var best_d := -1.0
	for i in gen.rooms.size():
		if i == gen.start_room or i == vault_room or i == merchant_room or i == gen.boss_room \
				or not _spawned[i]:  # never behind a locked door
			continue
		var at := cell_center(gen.rooms[i].get_center())
		var near := INF
		for p in alive_players():
			near = minf(near, p.global_position.distance_to(at))
		if near > 260.0 and randf() < 0.5:
			return at
		if near > best_d:
			best_d = near
			best = at
	return best


func spark_burst(at: Vector2) -> void:
	for k in 3:
		spawn_spark(at + Vector2(randf_range(-8, 8), randf_range(-30, -6)))


## a prop with a body: every object blocks movement. Tall ones block shots and sight too, low ones don't.
func _solid_prop(what: String, pos: Vector2, size: Vector2, low: bool = false) -> Prop:
	var s := _prop(what, pos)
	s.size = size
	_add_body(s, Vector2.ZERO, size, low)
	return s


func _add_body(to: Node2D, at: Vector2, size: Vector2, low: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER_LOW if low else 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape2D.new()
	if low:  # round, so whoever walks into it slides past
		var capsule := CapsuleShape2D.new()  # as long as a bed, or a plain circle
		capsule.radius = minf(size.x, size.y) / 2.0
		capsule.height = maxf(size.x, size.y)
		shape.shape = capsule
		shape.rotation = PI / 2.0 if size.x > size.y else 0.0
	else:
		var rect := RectangleShape2D.new()
		rect.size = size
		shape.shape = rect
	body.add_child(shape)
	to.add_child(body)
	_block(Rect2(to.position + at - size / 2.0, size))


## the cells whose middle nobody can stand on with something solid over `rect`
func _covered(rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var around := rect.grow(6.0)
	var lo := Vector2i((around.position / TILE).floor())
	var hi := Vector2i((around.end / TILE).floor())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if around.has_point(cell_center(Vector2i(x, y))):
				out.append(Vector2i(x, y))
	return out


## paths go around what's there from now on
func _block(rect: Rect2) -> void:
	for c in _covered(rect):
		if astar.is_in_boundsv(c):
			astar.set_point_solid(c, true)


func _block_body(n: Node) -> void:
	if not is_instance_valid(n):
		return
	for body in n.find_children("*", "StaticBody2D", true, false):
		for cs in body.get_children():
			if cs is CollisionShape2D and cs.shape is RectangleShape2D:
				_block(Rect2(cs.global_position - cs.shape.size / 2.0, cs.shape.size))


## within `d` cells of a corridor: a prop there would be in its mouth
func _by_corridor(c: Vector2i, d: int) -> bool:
	return gen.halls.any(func(h: Rect2i) -> bool: return h.grow(d).has_point(c))


func _prop(what: String, pos: Vector2) -> Prop:
	var s := Prop.make(what, pos)
	entities.add_child(s)
	return s


func _spawn_enemy_at_cell(c: Vector2i, kind: String) -> Enemy:
	return spawn_enemy(cell_center(c) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)), kind)


func spawn_enemy(pos: Vector2, kind: String) -> Enemy:
	if enemies.size() >= (MAX_ENEMIES if area != "city" else MAX_IN_CITY):
		return null
	var e := create_enemy(kind)
	e.world = self
	e.position = pos
	add_enemy(e)
	return e


## monster of a given kind (also used by clients to mirror the host's monsters)
## damage multiplier of the monster acting right now (Enemy sets it around think(); 1 otherwise):
## player hits, shots, globs and floor hazards it creates are scaled by it
var hostile_mult := 1.0


## a fresh monster of a given kind, outside any world (also read by the stats menu for its defaults)
static func create_enemy(kind: String) -> Enemy:
	var e: Enemy
	match kind:
		"boss":
			e = Boss.new()
		"banshee_boss":
			e = Banshee.new()
		"prisoner_boss":
			e = Prisoner.new()
		"inmate":
			e = Zombie.new()
		"dog":
			e = Dog.new()
		"mutant":
			var d := Dog.new()
			d.make_mutant()
			e = d
		"baby":
			e = Baby.new()
		"fury_baby":
			var fb := Baby.new()
			fb.make_fury()
			e = fb
		"robot":
			e = Robot.new()
		"drone":
			e = Drone.new()
		"foreman":
			e = Foreman.new()
		"spitter":
			e = Spitter.new()
		"mimic":
			e = Mimic.new()
		"queen":
			e = Queen.new()
		"ravener":
			e = Ravener.new()
		"patient":
			e = Patient.new()
		"screamer":
			e = Screamer.new()
		"doctor":
			e = Doctor.new()
		"skeleton":
			e = Skeleton.new()
		"wraith":
			e = Wraith.new()
		"skeleton_mage":
			e = SkeletonMage.new()
		"lich":
			e = Lich.new()
		"conquest":
			e = Conquest.new()
		"war":
			e = War.new()
		"famine":
			e = Famine.new()
		"pale_rider":
			e = PaleRider.new()
		"purple_boss":
			e = PurpleBoss.new()
		"purple_clone":
			var pc := PurpleBoss.new()
			pc.make_clone()
			e = pc
		"cocoon":
			e = CocoonHull.new()
		"mech_spider":
			e = MechSpider.new()
		"green_boss":
			e = GreenBoss.new()
		"white_boss":
			e = WhiteBoss.new()
		"rogue_wolf":
			e = RogueWolf.new()
		"rogue_turret":
			e = RogueTurret.new()
		"rogue_mine":
			e = RogueMine.new()
		"death":
			e = Reaper.new()
		_:
			e = Zombie.new()
	e.kind = kind
	return e


func add_enemy(e: Enemy, id: int = 0) -> void:
	e.net_id = id if id > 0 else new_id()
	e.puppet = puppet
	Balance.apply_monster(e)  # stats menu overrides (user://balance.cfg)
	if e.is_boss and e.kind != "death" and not puppet and Net.online:  # +100% health per extra player in the lobby
		e.max_hp *= maxf(1.0, float(Net.player_ids().size()))
	enemy_by_id[e.net_id] = e
	enemies.append(e)
	entities.add_child(e)
	emit(["enemy_add", e.net_id, e.kind, e.position])


func _spawn_props() -> void:
	var lamps: Array = data["lamps"]
	for i in gen.rooms.size():
		if i == merchant_room:  # he keeps his room tidy, and has his own light
			continue
		if rng.randf() < 0.6 and i not in _own_light:
			_spawn_lamp(i, lamps[rng.randi() % lamps.size()])


func _spawn_lamp(room_i: int, color: Color) -> void:
	var r := gen.rooms[room_i]
	var l := Flicker.new()
	l.reach = rng.randf_range(4.0, 6.0)
	l.color = color
	l.energy = 0.9
	l.position = cell_center(Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), r.position.y)) + Vector2(0, 4)
	add_child(l)


# ------------------------------------------------------------------ queries
func space() -> PhysicsDirectSpaceState2D:
	return get_world_2d().direct_space_state


func has_los(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return space().intersect_ray(q).is_empty()


## first wall hit between a and b, or b if clear
func ray_end(a: Vector2, b: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	var hit := space().intersect_ray(q)
	return b if hit.is_empty() else hit["position"]


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Vector2i((from / TILE).floor())
	var b := Vector2i((to / TILE).floor())
	if not astar.is_in_boundsv(a) or not astar.is_in_boundsv(b):
		return PackedVector2Array()
	return astar.get_point_path(a, b, true)


## Big bodies (bosses) have their own maps: a cell is closed when they wouldn't fit in its middle. One for each width,
## made the first time it's needed, and again after a door has opened or closed.
var _wide: Dictionary = {}  ## width -> AStarGrid2D
var _wide_shape := CircleShape2D.new()


func _wide_map(radius: float) -> AStarGrid2D:
	if not _wide.has(radius):
		var g := AStarGrid2D.new()
		g.region = astar.region
		g.cell_size = astar.cell_size
		g.offset = astar.offset
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.update()
		for y in MapGen.H:
			for x in MapGen.W:
				var c := Vector2i(x, y)
				g.set_point_solid(c, not gen.is_floor(x, y) or astar.is_point_solid(c) or not fits_at(cell_center(c), radius))
		_wide[radius] = g
	return _wide[radius]


## a door or a shutter has moved: looked at again, once the physics know
func forget_widths() -> void:
	if not _wide.is_empty() and is_inside_tree():
		get_tree().create_timer(0.1).timeout.connect(_forget_widths)


func _forget_widths() -> void:
	_wide.clear()


## a body this wide, standing there, touches nothing solid
func fits_at(at: Vector2, radius: float) -> bool:
	_wide_shape.radius = radius - 0.5
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _wide_shape
	q.transform = Transform2D(0.0, at)
	q.collision_mask = 1 | LAYER_LOW
	return space().intersect_shape(q, 1).is_empty()


## how far a body this wide can go straight from a to b (0 .. 1)
func clear_way(a: Vector2, b: Vector2, radius: float) -> float:
	_wide_shape.radius = radius - 1.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _wide_shape
	q.transform = Transform2D(0.0, a)
	q.motion = b - a
	q.collision_mask = 1 | LAYER_LOW
	return space().cast_motion(q)[0]


## a way wide enough for this body; an ordinary one if there's none
func find_wide_path(from: Vector2, to: Vector2, radius: float) -> PackedVector2Array:
	var a := Vector2i((from / TILE).floor())
	var b := Vector2i((to / TILE).floor())
	if not astar.is_in_boundsv(a) or not astar.is_in_boundsv(b):
		return PackedVector2Array()
	var g := _wide_map(radius)
	if g.is_point_solid(a):  # against a wall: from the nearest cell it fits in
		var best := INF
		var start := a
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var c := start + Vector2i(dx, dy)
				var far := cell_center(c).distance_to(from)
				if g.is_in_boundsv(c) and not g.is_point_solid(c) and far < best and has_los(from, cell_center(c)):
					best = far
					a = c
		if best == INF:
			return find_path(from, to)
	var way := g.get_point_path(a, b, true)
	return way if not way.is_empty() else find_path(from, to)


## the first monster a shot moving a -> b touches
func enemy_on_segment(a: Vector2, b: Vector2) -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e: Enemy in enemies:
		if not is_instance_valid(e) or e.dead or e.out_of_reach():
			continue
		if Hitbox.crosses(a, b, e.global_position, e.hurt_radius):
			var d := a.distance_squared_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best


## the first living player a monster's shot touches
func player_on_segment(a: Vector2, b: Vector2) -> Player:
	for p in players:
		if is_instance_valid(p) and not p.dead and Hitbox.crosses(a, b, p.global_position, Hitbox.PLAYER):
			return p
	return null


## gunfire wakes up nearby monsters
func make_noise(pos: Vector2, radius: float) -> void:
	if attacker > 0:
		radius *= Game.deal_mult(attacker, "noise")
	for e: Enemy in enemies:
		if not e.dead and not (e is Boss) and e.minds(pos) and e.global_position.distance_to(pos) < radius:
			e.alert()


# ------------------------------------------------------------------ spawns used by actors
func spawn_bullet(ground_pos: Vector2, dir: Vector2, speed: float, dmg: float, life: float,
		team: int, knock: float = 30.0, texture_name: String = "bullet", height: float = 11.0,
		retarget: float = 0.0, bounces: int = 0) -> Bullet:
	dmg *= hostile_mult  # fired by a monster: its stats-menu damage multiplier
	emit(["bullet", ground_pos, dir * speed, life, team, texture_name, height, retarget, bounces])
	return _bullet_local(ground_pos, dir * speed, life, team, texture_name, height, dmg, knock, puppet, retarget, bounces)


## `retarget` > 0: the shot turns once toward the nearest player after that many seconds
func _bullet_local(ground_pos: Vector2, vel: Vector2, life: float, team: int, texture_name: String,
		height: float, dmg: float, knock: float, visual: bool, retarget: float = 0.0,
		bounces: int = 0) -> Bullet:
	var b := Bullet.new()
	b.world = self
	b.ground = ground_pos
	b.vel = vel
	b.dmg = dmg
	b.life = life
	b.team = team
	b.knock = knock
	b.height = height
	b.visual_only = visual
	b.retarget = retarget
	b.bounces = bounces
	b.peer = attacker
	b.strike = strike
	b.slow_on_hit = 2.0 if texture_name == "dart" else 0.0
	b.venom = texture_name == "dart"
	b.look = texture_name
	glow.add_child(b)
	return b


func spawn_grenade(ground_pos: Vector2, dir: Vector2, w: Dictionary) -> void:
	spawn_grenade_at(ground_pos, ground_pos + dir * float(w["range"]), w)


## throw a grenade at a chosen landing spot (stops short of walls)
func spawn_grenade_at(ground_pos: Vector2, target: Vector2, w: Dictionary) -> void:
	var dir := (target - ground_pos).normalized()
	_send_grenade(ground_pos, ray_end(ground_pos, target) - dir * 6.0, w)


## a turret's bomb (White's Second shot): it leaves a circle where monsters are slower
func lob_goo(from: Vector2, to: Vector2) -> void:
	_send_grenade(from, to, {"fuse": 0.0, "radius": 36.0, "dmg": 0.0, "goo": 3.0})
	sfx_at("throw", from, -6.0, 0.3)


func _send_grenade(from: Vector2, to: Vector2, w: Dictionary) -> void:
	var g := {"fuse": w["fuse"], "radius": w["radius"], "vortex": w.get("vortex", 0.0), "goo": w.get("goo", 0.0)}
	emit(["grenade", from, to, g])
	g.merge({"dmg": w["dmg"], "cluster": w.has("cluster"), "napalm": w.get("napalm", 0.0)})
	_grenade_local(from, to, g, puppet)


func _grenade_local(from: Vector2, to: Vector2, w: Dictionary, visual: bool) -> void:
	var g := Grenade.new()
	g.vortex = float(w["vortex"])
	g.goo = float(w["goo"])
	g.napalm = float(w.get("napalm", 0.0))
	g.cluster = bool(w.get("cluster", false))
	g.world = self
	g.from = from
	g.to = to
	g.fuse = float(w["fuse"])
	g.radius = float(w["radius"])
	g.dmg = float(w.get("dmg", 0.0))
	g.peer = attacker
	g.strike = strike
	g.visual_only = visual
	glow.add_child(g)


func explode(pos: Vector2, radius: float, dmg: float) -> void:
	sfx_at("explosion", pos, 2.0)
	make_noise(pos, 400.0)
	emit(["explode", pos])
	_explode_visual(pos)
	for e: Enemy in enemies.duplicate():
		if e.dead:
			continue
		var d := e.global_position.distance_to(pos)
		if d <= radius + e.hurt_radius * 0.5 and has_los(pos, e.global_position):
			var k := 1.0 - clampf(d / (radius + 1.0), 0.0, 1.0) * 0.5
			e.take_damage(dmg * k, (e.global_position - pos).normalized(), 160.0)


## upgraded grenade: 3 smaller blasts around the first one
func cluster_explode(pos: Vector2, radius: float, dmg: float) -> void:
	var peer := attacker
	var by := strike
	await get_tree().create_timer(0.3, false).timeout
	if not is_inside_tree():
		return
	var start := randf() * TAU
	for i in 3:
		var at := ray_end(pos, pos + Vector2.from_angle(start + TAU * i / 3.0) * radius * 0.9)
		attacker = peer
		strike = by
		explode(at, radius * 0.55, dmg * 0.5)
		strike = null
		attacker = 0


## an alien acid glob lobbed at `to` (stops short of walls); it leaves an acid pool where it lands
func spawn_glob(from: Vector2, to: Vector2) -> void:
	var dir := (to - from).normalized()
	var land := ray_end(from, to) - dir * 4.0
	emit(["glob", from, land])
	_glob_local(from, land, puppet)


func _glob_local(from: Vector2, to: Vector2, visual: bool) -> void:
	var g := AcidGlob.new()
	g.world = self
	g.from = from
	g.to = to
	g.dmg_mult = hostile_mult
	g.visual_only = visual
	glow.add_child(g)


## a robot or drone blowing up (no damage, just the show)
func spawn_wreck(pos: Vector2) -> void:
	sfx_at("explosion", pos, -6.0, 0.2)
	emit(["explode", pos])
	_explode_visual(pos)
	spawn_spark(pos + Vector2(randf_range(-6, 6), randf_range(-14, -4)))


## skill upgrades: burning / poison patch on the floor
func spawn_hazard(pos: Vector2, radius: float, life: float, dps: float, slow: float, kind: String) -> void:
	emit(["hazard", pos, radius, life, kind])
	_hazard_local(pos, radius, life, dps, slow, kind, puppet)


func _hazard_local(pos: Vector2, radius: float, life: float, dps: float, slow: float, kind: String,
		visual: bool) -> void:
	var h := Hazard.new()
	h.world = self
	h.radius = radius
	h.life = life
	h.dps = dps
	h.slow = slow
	h.kind = kind
	h.dmg_mult = hostile_mult  # left by a monster: its stats-menu damage multiplier
	h.peer = attacker
	h.visual_only = visual
	h.global_position = pos
	glow.add_child(h)


## Green's Hell's claw: what the burst hit is dragged along his dash, then slower
func claw(at: Vector2, radius: float, dash: Vector2, seconds: float) -> void:
	for e: Enemy in enemies:
		if e.dead or e.disguised or e.global_position.distance_to(at) > radius + e.hurt_radius or not has_los(at, e.global_position):
			continue
		e.slow_for(seconds, 0.5)
		if not e.heavy:
			e.knock = dash


## Purple's Crossing: a shockwave from `a` to `b`, walls or not. `hit`: who already took one this time
func shock_line(a: Vector2, b: Vector2, dmg: float, hit: Array) -> void:
	fx_beam(a, b, 0.45, Color(0.85, 0.45, 1.0))
	for e: Enemy in enemies.duplicate():
		if not e.dead and not e.disguised and not e in hit and Hitbox.crosses(a, b, e.global_position, e.hurt_radius + 8.0):
			hit.append(e)
			spawn_spark(e.global_position + Vector2(0, -10))
			e.take_damage(dmg, (b - a).normalized(), 40.0)


## explosive ammo: a small blast, without the noise of a real one
func pop(at: Vector2, radius: float, dmg: float) -> void:
	fx_ring(at, radius, 0.2, Color(1.0, 0.65, 0.25))
	spawn_spark(at + Vector2(0, -8))
	sfx_at("explosion", at, -14.0, 0.5)
	for e: Enemy in enemies.duplicate():
		if not e.dead and e.global_position.distance_to(at) <= radius + e.hurt_radius * 0.5 and has_los(at, e.global_position):
			e.take_damage(dmg, (e.global_position - at).normalized(), 20.0)


## an attack of something `peer` built or sent, made with the special ammo `mix`
func strike_of(peer: int, mix: String = "") -> Strike:
	var p := player_by_peer(peer)
	return p.new_strike(mix) if p else null


## upgraded shock burst: electric bolts circling the player
func spawn_bolts(p: Player, life: float) -> void:
	emit(["bolts", p.peer_id, life])
	_bolts_local(p, life, puppet)


func _bolts_local(p: Player, life: float, visual: bool) -> void:
	var b := Bolts.new()
	b.world = self
	b.player = p
	b.life = life
	b.visual_only = visual
	b.global_position = p.global_position
	glow.add_child(b)


func _explode_visual(pos: Vector2) -> void:
	add_shake(7.0)
	if is_displayed() and view:
		view.fx.explosion(pos)


## swing arc (melee / chainsaw / shove)
func fx_slash(pos: Vector2, rot: float, reach: float, arc: float, color: Color) -> void:
	emit(["slash", pos, rot, reach, arc, color])
	var s := Slash.new()
	s.reach = reach
	s.arc = arc
	s.color = color
	s.global_position = pos
	s.rotation = rot
	glow.add_child(s)


## a draining beam from `a` to `b` (ground positions; drawn at chest height), fading over `duration`
func fx_beam(a: Vector2, b: Vector2, duration: float, color: Color) -> void:
	emit(["beam", a, b, duration, color])
	_beam_local(a, b, duration, color)


func _beam_local(a: Vector2, b: Vector2, duration: float, color: Color) -> void:
	var bm := Beam.new()
	bm.a = a
	bm.b = b
	bm.duration = duration
	bm.color = color
	glow.add_child(bm)


## expanding (or shrinking) ring, optionally following a node on this machine
func fx_ring(pos: Vector2, radius: float, duration: float, color: Color, inward: bool = false,
		follow: Node2D = null) -> void:
	emit(["ring", pos, radius, duration, color, inward])
	var r := Ring.new()
	r.radius = radius
	r.duration = duration
	r.color = color
	r.inward = inward
	if follow:
		r.target = follow
	else:
		r.anchor = pos
	glow.add_child(r)


## Melee hit on every monster within reach and inside the arc (360 = all around).
## Returns how many monsters were hit; `melee_kills` says how many of them died.
func melee(origin: Vector2, dir: Vector2, reach: float, arc_deg: float, dmg: float,
		knockback: float, stun: float) -> int:
	var hits := 0
	melee_kills = 0
	var half := deg_to_rad(arc_deg) / 2.0
	for e: Enemy in enemies.duplicate():
		if e.dead:
			continue
		var to := e.global_position - origin  # measured to the edge of its body
		var d := maxf(0.0, to.length() - e.hurt_radius)
		if d > reach:
			continue
		if arc_deg < 360.0 and d > 4.0 and absf(dir.angle_to(to)) > half:
			continue
		if not has_los(origin, e.global_position):
			continue
		if stun > 0.0:
			e.stun_for(stun)
		e.take_damage(dmg, to.normalized() if d > 0.1 else dir, knockback)
		hits += 1
		if e.dead:
			melee_kills += 1
	return hits


func structure_list(what: String) -> Array:
	var list: Array = []
	for node in _structures.get(what, []):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			list.append(node)
	_structures[what] = list
	return list


func structure_count(what: String, peer: int) -> int:
	return owned(what, peer).size()


## the builds and wolves of one player: online, two can play the Occultist
func owned(what: String, peer: int) -> Array:
	return structure_list(what).filter(func(n: Node) -> bool:
		if n is Wolf:
			return is_instance_valid((n as Wolf).owner_player) and (n as Wolf).owner_player.peer_id == peer
		return int(n.get_meta("owner", 0)) == peer)


## false (with a message) when a limited structure is at its cap and doesn't replace the oldest
func can_place(w: Dictionary, by: Player) -> bool:
	var cap := int(w.get("max", 0))
	if cap <= 0 or w.get("replace", false) or structure_count(str(w["what"]), by.peer_id) < cap:
		return true
	say_to(by, "MAX %d %sS" % [cap, str(w["name"])], Color(1.0, 0.6, 0.5))
	sfx_from(by, "denied", -4.0, 0.0)
	return false


## Occultist (`owner_peer`): build a mine / turret / mirror at pos.
func place_structure(w: Dictionary, pos: Vector2, owner_peer: int = 0) -> void:
	var what := str(w["what"])
	var list := owned(what, owner_peer)
	var cap := int(w.get("max", 0))
	while cap > 0 and list.size() >= cap:  # the oldest one goes
		var old: Node = list.pop_front()
		old.queue_free()
	var params := {"hp": w.get("hp", 0.0), "dmg": w.get("dmg", 0.0),
		"slow_time": w.get("slow_time", 0.0),
		"haste": w.get("haste", false), "blast": w.get("blast", 0.0), "seek": w.get("seek", false),
		"napalm": w.get("napalm", 0.0), "gift": w.get("gift", 0), "mix": w.get("mix", ""), "bomb": w.get("bomb", 0.0), "help": w.get("help", 0.0),
		"rounds": w.get("rounds", 0), "reload_time": w.get("reload_time", 0.0),
		"heal_radius": w.get("heal_radius", 0.0), "tesla": w.get("tesla", 0), "owner": owner_peer}
	var id := new_id()
	emit(["st_add", id, what, pos, params])
	_structure_local(id, what, pos, params)
	spawn_spark(pos + Vector2(0, -4))


func _structure_local(id: int, what: String, pos: Vector2, w: Dictionary) -> void:
	var list := structure_list(what)
	var n: Node2D
	match what:
		"mine":
			var mn := Mine.new()
			mn.world = self
			mn.dmg = float(w["dmg"])
			mn.blast = float(w["blast"])
			mn.slow_time = float(w["slow_time"])
			mn.seek = bool(w["seek"])
			mn.napalm = float(w["napalm"])
			mn.gift = int(w["gift"])
			mn.mix = str(w["mix"])
			n = mn
			decals.add_child(mn)
		"turret":
			var tu := Turret.new()
			tu.world = self
			tu.hp = float(w["hp"])
			tu.dmg = float(w["dmg"])
			tu.rounds = int(w["rounds"])
			tu.reload_time = float(w["reload_time"])
			tu.heal_radius = float(w["heal_radius"])
			tu.bomb = float(w["bomb"])
			tu.mix = str(w["mix"])
			tu.tesla = int(w["tesla"])
			n = tu
			entities.add_child(tu)
		"mirror":
			var m := Mirror.new()
			m.world = self
			m.haste = bool(w.get("haste", false))
			m.help = float(w["help"])
			n = m
			entities.add_child(m)
		"clone":
			var cb := PurpleBody.new()
			cb.world = self
			cb.owner_peer = int(w["owner"])
			cb.owner_player = player_by_peer(cb.owner_peer)
			cb.hp = float(w["hp"])
			cb.max_hp = float(w["mhp"])
			cb.body_no = int(w["no"])
			cb.invisible = bool(w["iv"])
			n = cb
			entities.add_child(cb)
	if n:
		n.set("puppet", puppet)
		n.set_meta("net_id", id)
		n.set_meta("what", what)
		n.set_meta("owner", int(w.get("owner", 0)))
		n.set_meta("params", w)
		n.global_position = pos
		list.append(n)
		struct_by_id[id] = n
	_structures[what] = list


## Minions mirrored to clients (the "bat" channel): kind 1 wolf, 2 small wolf, 4 alpha.
static func minion_kind(n: Node) -> int:
	var wf := n as Wolf
	if wf.alpha:
		return 4
	return 2 if wf.pup else 1


## White's cyber wolf (only one at a time: casting again replaces the pack)
func summon_wolves(p: Player, w: Dictionary) -> void:
	for old in owned("wolf", p.peer_id):
		(old as Node).queue_free()
	var list := structure_list("wolf")
	var lead := _make_wolf(p, ray_end(p.global_position, p.global_position + p.aim * 10.0), float(w["hp_frac"]), float(w["dmg"]), false, null, w)
	list.append(lead)
	var base: Dictionary = Game.WHITE_TOOLS[0]
	for i in int(w["pups"]):  # upgrade: small wolves with the base stats follow the leader
		var at := p.global_position + p.aim.rotated(0.8 * (1 - 2 * i)) * 10.0
		list.append(_make_wolf(p, ray_end(p.global_position, at), float(base["hp_frac"]), float(base["dmg"]), true, lead, w))
	_structures["wolf"] = list
	spawn_spark(p.global_position + p.aim * 10.0)


## Unexpected help: a small wolf comes out of a mirror, unless the last one is still around
func send_help(m: Mirror) -> void:
	var p := player_by_peer(int(m.get_meta("owner", 0)))
	if p == null or p.dead or not owned("helper", p.peer_id).is_empty():
		return
	var base: Dictionary = Game.WHITE_TOOLS[0]
	var at := ray_end(m.global_position, m.global_position + Vector2(0, 10))
	_structures["helper"] = structure_list("helper") + [_make_wolf(p, at, float(base["hp_frac"]), float(base["dmg"]), true, null, base)]
	sfx_at("summon", at, -2.0, 0.3)
	fx_ring(at, 14.0, 0.4, Color(0.4, 0.9, 1.0), true)


func _make_wolf(p: Player, pos: Vector2, hp_frac: float, dmg: float, pup: bool, lead: Wolf, w: Dictionary) -> Wolf:
	var wf := Wolf.new()
	wf.world = self
	wf.owner_player = p
	wf.hp = p.max_hp * hp_frac
	wf.dmg = dmg
	wf.alpha = w.has("alpha") and not pup
	wf.martyr = float(w.get("martyr", 0.0))
	wf.run_speed = p.speed * 2.0
	wf.pup = pup
	wf.leader = lead
	wf.position = pos
	entities.add_child(wf)
	wf.net_id = new_id()
	bat_by_id[wf.net_id] = wf
	emit(["bat_add", wf.net_id, wf.position, minion_kind(wf)])
	return wf


## what makes monsters forget the players: the closest alpha wolf
const LURE_RANGE := 160.0


func lure_for(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := LURE_RANGE
	for n: Node2D in structure_list("wolf"):
		if not (n as Wolf).alpha or (n as Wolf).dead:
			continue
		var d := n.global_position.distance_to(pos)
		if d < best_d and has_los(pos, n.global_position):
			best_d = d
			best = n
	return best


## Dread: the monsters around flee
func frighten(center: Vector2, radius: float, seconds: float) -> void:
	for e: Enemy in enemies:
		if not e.dead and e.global_position.distance_to(center) < radius and has_los(center, e.global_position):
			e.flee_from(center, seconds)
	fx_ring(center, radius, 0.35, Color(0.8, 0.3, 1.0))
	sfx_at("scream", center, -8.0, -0.3)


## closest Occultist build near a monster, for monsters to attack instead of the player
func structure_target(pos: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := radius
	for what in ["mirror", "wolf", "mine", "turret", "clone", "helper"]:
		for node in structure_list(what):
			if node.get("buried") or node.get("invisible"):
				continue  # seeker mine underground, Purple's body unseen
			var n := node as Node2D
			if n == null or bool(n.get("dead")):
				continue
			var d := n.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = n
	return best


## where a mirror leads: the next one (with two, the other)
func other_mirror(m: Mirror) -> Mirror:
	var all := owned("mirror", int(m.get_meta("owner", 0)))
	return all[(all.find(m) + 1) % all.size()] as Mirror if all.size() > 1 else null


func can_teleport(b: Node) -> bool:
	return Time.get_ticks_msec() >= int(_teleport_cd.get(b.get_instance_id(), 0))


func mark_teleported(b: Node) -> void:
	_teleport_cd[b.get_instance_id()] = Time.get_ticks_msec() + 1000


## Bruiser aspiration: yank every (non-boss) monster in range right next to `center`.
func vacuum(center: Vector2, radius: float, stun: float) -> Array[Enemy]:
	var caught: Array[Enemy] = []
	for e: Enemy in enemies:
		if e.dead or e.heavy or e.disguised:
			continue
		var to := center - e.global_position
		var d := to.length()
		if d > radius or d < 1.0 or not has_los(center, e.global_position):
			continue
		# knockback decays at 700 px/s², so this speed stops it ~18 px from the centre
		e.knock = to / d * sqrt(2.0 * 700.0 * maxf(d - 18.0, 0.0))
		e.stun_for(stun)
		caught.append(e)
	return caught


## minimap event marker (e.g. a snare catching something)
func minimap_ping(pos: Vector2, color: Color) -> void:
	emit(["ping", pos, color])
	_ping_local(pos, color)


func _ping_local(pos: Vector2, color: Color) -> void:
	pings.append({"pos": pos, "t": 0.0, "color": color})
	if is_displayed():
		Sfx.play("ping", -10.0, 0.0)


## screen shake for everyone in this area
func shake_area(amount: float) -> void:
	add_shake(amount)
	emit(["shake", amount])


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func spawn_blood_decal(pos: Vector2, green: bool) -> void:
	emit(["decal", pos, green])
	_decal_local(pos, green)


func _decal_local(pos: Vector2, green: bool, size: float = 1.0) -> void:
	stains.append([pos, green, size])
	if stains.size() > MAX_STAINS:
		stains.pop_front()
	if is_displayed() and view:
		view.fx.stain(pos, green, size)


func spawn_blood(pos: Vector2, dir: Vector2, amount: int, green: bool = false) -> void:
	if _fx_budget <= 0:
		return
	_fx_budget -= 1
	emit(["blood", pos, dir, amount, green])
	_blood_local(pos, dir, amount, green)


func _blood_local(pos: Vector2, dir: Vector2, amount: int, green: bool) -> void:
	if is_displayed() and view:
		view.fx.blood(pos, dir, amount, green)
	_decal_local(pos + dir * rng.randf_range(4, 14), green)


func spawn_gibs(pos: Vector2, count: int, green: bool = false) -> void:
	emit(["gibs", pos, count, green])
	_gibs_local(pos, count, green)


func _gibs_local(pos: Vector2, count: int, green: bool) -> void:
	if is_displayed() and view:
		view.fx.gibs(pos, count, green)
	for i in count / 2:
		_decal_local(pos + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)), green)


func spawn_spark(pos: Vector2) -> void:
	emit(["spark", pos])
	_spark_local(pos)


func _spark_local(pos: Vector2) -> void:
	if is_displayed() and view:
		view.fx.sparks(pos)


# ------------------------------------------------------------------ flow
## host: Gold gets a credit for whatever dies in the room (or corridor) he's in. He only hears of it at the end
func gold_kill(at: Vector2) -> void:
	var c := Vector2i((at / TILE).floor())
	for p in alive_players():
		if p.char_id != "gold":
			continue
		var me := Vector2i((p.global_position / TILE).floor())
		if gen.zones().any(func(z: Rect2i) -> bool: return z.has_point(c) and z.has_point(me)):
			Game.gold_kills[p.peer_id] = int(Game.gold_kills.get(p.peer_id, 0)) + 1


func on_enemy_died(e: Enemy) -> void:
	enemies.erase(e)
	enemy_by_id.erase(e.net_id)
	if e == active_boss:
		active_boss = null
	if e.is_boss and e.kind != "death" and not puppet and state == "play":
		Game.on_boss_killed(area, e.kind)
		Awards.boss_killed(e)
	if e.buried and not puppet and state == "play" and _horde.is_empty() and not enemies.any(func(o: Enemy) -> bool: return o.buried):
		Net.award_all("cemetery")


func on_boss_awake(b: Enemy, display_name: String) -> void:
	active_boss = b
	boss_name = display_name


func on_terminal_online() -> void:
	Game.terminals_online[area] = true
	Game.grant_chips()
	Net.mark_global_dirty()
	var n := Game.online_count()
	Game.save_run(area)
	Game.say("PROGRESS SAVED", Color(0.6, 0.8, 1.0))
	if Game.all_online():
		sfx("online", 2.0, 0.0)
		Net.global_say("ALL COMPUTERS ONLINE  ·  TAKE THE SUBWAY TO THE EXTRACTION SITE", Color(0.6, 1.0, 0.8))
	else:
		Net.global_say("%s COMPUTER ONLINE  %d / %d" % [str(data["name"]), n, Game.AREA_ORDER.size()],
			Color(0.5, 1.0, 0.8))
	Net.chip_won()


## Locator (local): path to this area's computer, or to the subway once it's online.
func show_locator() -> void:
	if player == null:
		return
	if Game.deal_flag(Net.my_id, "no_map"):
		Game.say("BLIND FAITH: NO LOCATOR", Color(1.0, 0.5, 0.4))
		return
	var target := station.global_position + Vector2(0, 10)
	if Net.train() != "":
		pass  # the others wait in the metro
	elif terminals.size() > 0 and terminals[0].state != Terminal.ONLINE:
		target = terminals[0].global_position + Vector2(0, 10)
	elif extraction and Game.all_online():
		target = extraction.global_position + Vector2(0, 24)
	var shut := locked_doors.filter(func(d: LockedDoor) -> bool: return d.key == "free" and not d.is_open())
	for d in shut:  # the way goes through the doors anyone can open
		_door_cells(d, false)
	var path := find_path(player.global_position, target)
	for d in shut:
		_door_cells(d, true)
	if path.is_empty():
		return
	Sfx.play("beep", -4.0, 0.0)
	var lp := LocatorPath.new()
	lp.points = path
	glow.add_child(lp)


## host: a player died. Solo: game over. Multiplayer: Net puts them in spectator mode.
func on_player_dead(p: Player) -> void:
	sfx("roar", -4.0)
	if Net.online:
		Net.on_player_died(p.peer_id)
		return
	state = "dead"
	Net.award(p.peer_id, "deaths")
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		end_screen(false)


## host: the pod takes off with everybody left alive. The run is won, and its clock stops there.
func extracted(flight: float) -> void:
	Game.clear_save()
	Awards.run_won()
	for w in Game.areas.values():
		if (w as World).is_inside_tree():
			(w as World).state = "won"
	await get_tree().create_timer(flight).timeout
	Net.end_game(true)


## host: the pod is gone, and with it the only way out. The run is lost
func stranded(after: float) -> void:
	Game.clear_save()
	for w in Game.areas.values():
		if (w as World).is_inside_tree():
			(w as World).state = "dead"
	await get_tree().create_timer(after).timeout
	Net.end_game(false)


## end screen on this machine (called by Net on every peer)
func end_screen(won: bool) -> void:
	state = "won" if won else "dead"
	Awards.count("kills", Game.kills)
	var piece := won and Game.mask_this_run
	if won:
		Game.bank_mask_piece()  # a rider's mask piece is only kept by a won run
	hud.show_end(won, piece, Game.pay_credits(won))


func _on_level_up(lv: int) -> void:
	if not is_displayed():
		return
	var w: Dictionary = Game.tools()[lv - 1]
	Sfx.play("levelup", 0.0, 0.0)
	Game.say("LEVEL %d — %s UNLOCKED  (%s / %s)" % [lv, w["name"], Game.btn_for("prev_weapon"),
		Game.btn_for("next_weapon")], Color(1.0, 0.85, 0.4))


## Where each trap's vent is (every machine picks the same): on a wall that faces the camera, a few steps
## from the spot that sets it off and in view of there. A corridor's if one fits, else the next room's.
func _plan_vents() -> void:
	_draw_fakes()
	for v in gen.vents:
		var rect := v["rect"] as Rect2i
		var from := Vector2(rect.position) + Vector2(rect.size) / 2.0
		var best := {}
		var best_score := INF
		for h: Rect2i in gen.halls + gen.rooms:
			for y in range(h.position.y, h.end.y):
				for x in range(h.position.x, h.end.x):
					var c := Vector2i(x, y)
					var d := (Vector2(c) + Vector2(0.5, 0.5)).distance_to(from)
					if d < 3.5 or d > 13.0 or not is_open(c) or _kept_clear(c):
						continue
					for out: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:  # the near wall would hide it
						var w := c - out
						var side := Vector2i(out.y, out.x)
						if not (gen.is_wall(w.x, w.y) and gen.is_wall(w.x + side.x, w.y + side.y) and gen.is_wall(w.x - side.x, w.y - side.y)):
							continue
						var score := absf(d - 5.5) + (0.0 if out == Vector2i.DOWN else 8.0) \
							+ (3.0 if gen.cell(x, y) != MapGen.CORR else 0.0) + (20.0 if w.y + 2.0 > from.y else 0.0)
						if score < best_score and _sees_cell(from, c):
							best_score = score
							best = {"wall": w, "out": out}
		if not best.is_empty():
			_keep_clear.append((best["wall"] as Vector2i) + (best["out"] as Vector2i))
		vents.append(best)


## which vents only rattle, this run: the hounds are dealt again among the area's vents (every machine
## draws the same)
func _draw_fakes() -> void:
	var some := gen.vents.filter(func(v: Dictionary) -> bool: return v["after"] == "")
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("vents" + area + str(Game.run_seed))
	for i in range(some.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		for what in ["n", "fake"]:
			var was: Variant = some[i][what]
			some[i][what] = some[j][what]
			some[j][what] = was


## no wall between a point (in tiles) and the middle of a cell
func _sees_cell(from: Vector2, c: Vector2i) -> bool:
	var to := Vector2(c) + Vector2(0.5, 0.5)
	var n := ceili(from.distance_to(to) * 4.0)
	for i in range(1, n):
		var p := from.lerp(to, float(i) / n).floor()
		if not gen.is_floor(int(p.x), int(p.y)):
			return false
	return true


## the middle of a vent's opening, on the floor plan
func vent_at(i: int) -> Vector2:
	return cell_center(vents[i]["wall"]) + Vector2(vents[i]["out"]) * TILE * 0.5


## Fixed scares (ShipMaps "vents"): someone steps on the spot, the vent's cover starts to rattle, and a
## moment later mutated hounds burst out of it. Or nothing does: a fake one just goes quiet.
func _tick_events(delta: float) -> void:
	for i in gen.vents.size():
		if i in _vents_used or vents[i].is_empty():
			continue
		var v := gen.vents[i]
		if v["after"] != "" and not Game.keys_taken.has(Game.key_id(area, v["after"])):
			continue
		var r: Rect2i = v["rect"]
		var px := Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE)
		for p in alive_players():
			if px.has_point(p.global_position):
				_vents_used.append(i)
				_vents.append({"i": i, "t": float(v["delay"]), "n": int(v["n"]), "peer": p.peer_id, "knock": 0.0, "open": false})
				break
	for k in range(_vents.size() - 1, -1, -1):
		var w := _vents[k]
		var at := vent_at(w["i"])
		w["t"] = float(w["t"]) - delta
		var victim := player_by_peer(int(w["peer"]))
		# it waits (5 s at most) until he's near enough to have it on screen
		var far := victim != null and not victim.dead and victim.global_position.distance_to(at) > 130.0
		var sent: bool = w.has("dogs")  # after someone in particular (_tick_idle)
		if not w["open"] and (float(w["t"]) > 0.0 or (far and not sent and float(w["t"]) > -5.0)):
			w["knock"] = float(w["knock"]) - delta
			if float(w["knock"]) <= 0.0:
				w["knock"] = 0.55
				sfx_at("clank", at, -12.0, 0.3)
				emit(["rattle", w["i"]])
				_rattle_local(w["i"])
			continue
		if gen.vents[w["i"]]["fake"] and not sent:  # one last bang, and that was all
			sfx_at("clank", at, -4.0, 0.1)
			emit(["rattle", w["i"]])
			_rattle_local(w["i"])
			_vents.remove_at(k)
			continue
		if not w["open"]:
			w["open"] = true
			w["t"] = 0.0
			emit(["vent", w["i"]])
			_vent_local(w["i"])
			sfx_at("clank", at, 4.0, 0.0)
		if float(w["t"]) > 0.0:
			continue
		w["t"] = 0.35  # the next one of the same group, right behind
		w["n"] = int(w["n"]) - 1
		var out := Vector2(vents[w["i"]]["out"])
		var dog := spawn_enemy(at - out * 10.0, "dog" if sent else "mutant") as Dog
		if dog and sent:
			dog.prey = victim
			dog.never_sleeps = true
			dog.xp_value = 0  # not something to farm
			_late.append(dog)
		if dog:
			dog.burst_out(at + out * 20.0 + out.orthogonal() * randf_range(-8, 8))
			dog.alert()
		if int(w["n"]) <= 0:
			_vents.remove_at(k)


const VENOM_TIME := 3.0  ## what a syringe leaves goes on for that long
const HURRY := 2.6  ## those who are called run until they're in the room


## A monster called by a boss: it starts where nobody can see it, on the way to one of the room's entrances (`i`: each
## takes the next one), and runs in. The shutters open for it.
func call_in(what: String, boss_at: Vector2, i: int) -> Enemy:
	var from := boss_at
	var into := Vector2.INF
	if not boss_doors.is_empty():
		from = boss_doors[i % boss_doors.size()].position
		var step := (from.clamp(boss_room_rect.position + Vector2.ONE * 34.0, boss_room_rect.end - Vector2.ONE * 34.0) - from)
		into = from + step  # just past the shutter
	var e := spawn_enemy(_out_of_sight(from, i / maxi(1, boss_doors.size())), what)
	if e:
		e.never_sleeps = true
		e.speed *= HURRY
		e.rush_to = into
		e.alert()
		_called.append(e)
	return e


## the nearest floor to `from`, on foot and outside of the boss room, that's on nobody's screen (`skip`: not the first ones)
func _out_of_sight(from: Vector2, skip: int) -> Vector2:
	var start := Vector2i((from / TILE).floor())
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	var k := 0
	var left := skip * 3
	while k < todo.size():
		var c := todo[k]
		k += 1
		var at := cell_center(c)
		if not boss_room_rect.has_point(at) and fits_at(at, 7.0) and alive_players().all(func(p: Player) -> bool:
				var off := (at - p.global_position).abs()
				return off.x > SCREEN.x or off.y > SCREEN.y):
			if left <= 0:
				return at
			left -= 1
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + way
			if not seen.has(n) and astar.is_in_boundsv(n) and not astar.is_point_solid(n) and not boss_room_rect.has_point(cell_center(n)):
				seen[n] = true
				todo.append(n)
	return cell_center(todo[todo.size() - 1])  # nowhere to hide: as far as it gets


func _tick_called() -> void:
	for i in range(_called.size() - 1, -1, -1):
		var e := _called[i]
		if not is_instance_valid(e) or e.dead:
			_called.remove_at(i)
		elif boss_doors.is_empty() or boss_room_rect.grow(-14.0).has_point(e.global_position):  # there: at its own pace now
			e.speed /= HURRY
			e.rush_to = Vector2.INF
			_called.remove_at(i)


## Standing still in a boss fight draws two dogs: out of the nearest vent, through the shutters, and at whoever it is.
## No others for him while they live.
func _tick_idle(delta: float) -> void:
	_late = _late.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Dog).dead)
	for p in alive_players():
		if not _fighting_boss(p):
			_idle.erase(p.peer_id)
			continue
		var was: Array = _idle.get(p.peer_id, [p.global_position, 0.0])
		if p.global_position.distance_to(was[0]) > IDLE_ROOM or _late.any(func(e: Dog) -> bool: return e.prey == p):
			was = [p.global_position, 0.0]
		was[1] = float(was[1]) + delta
		_idle[p.peer_id] = was
		if float(was[1]) < IDLE_TIME or _vents.any(func(w: Dictionary) -> bool: return w.has("dogs") and w["peer"] == p.peer_id):
			continue
		was[1] = 0.0
		var i := _nearest_vent(p.global_position)
		if i < 0:
			continue
		if i not in _vents_used:
			_vents_used.append(i)  # its own scare is spent
		_vents.append({"i": i, "t": 0.8, "n": IDLE_DOGS, "peer": p.peer_id, "knock": 0.0, "open": false, "dogs": true})
		say("STANDING STILL DRAWS THE DOGS", Color(1.0, 0.5, 0.35))


func _fighting_boss(p: Player) -> bool:
	if not is_instance_valid(active_boss) or active_boss.dead or active_boss.kind == "death":
		return false
	if active_boss == room_boss:
		return boss_room_rect.has_point(p.global_position)
	if active_boss is Rider and not (active_boss is Rival):  # the vault
		return active_boss.home.grow(40.0).has_point(p.global_position)
	return p.global_position.distance_to(active_boss.global_position) < 320.0  # those who hunt all over the area


## the vent with the shortest way on foot to `to`, -1 if there's none
func _nearest_vent(to: Vector2) -> int:
	var best := -1
	var best_way := INF
	for i in vents.size():
		if vents[i].is_empty():
			continue
		var way := find_path(vent_at(i) + Vector2(vents[i]["out"]) * TILE * 0.5, to)
		if way.is_empty() or way[way.size() - 1].distance_to(to) > 24.0:
			continue
		var long := 0.0
		for k in way.size() - 1:
			long += way[k].distance_to(way[k + 1])
		if long < best_way:
			best_way = long
			best = i
	return best


func _rattle_local(i: int) -> void:
	if is_displayed() and view:
		view.rattle_vent(i)


func _vent_local(i: int) -> void:
	vents[i]["open"] = true
	add_shake(3.0)
	if is_displayed() and view:
		view.burst_vent(i)


## what players put down here (Game.drops): the same on every machine
func _sync_drops() -> void:
	for id: int in Game.drops:
		var d: Array = Game.drops[id]
		if d[0] == area and not is_instance_valid(_drop_nodes.get(id)):
			var n := DroppedItem.new()
			n.world = self
			n.id = id
			n.kind = d[1]
			n.position = d[2]
			n.by = int(d[3])
			n.count = int(d[4]) if d.size() > 4 else 1
			entities.add_child(n)
			_drop_nodes[id] = n
	for id: int in _drop_nodes.keys():
		var d: Array = Game.drops.get(id, [])
		var n := _drop_nodes[id] as DroppedItem
		if d.is_empty() or d[0] != area or d[1] != n.kind or d[2] != n.position:
			n.queue_free()
			_drop_nodes.erase(id)


## its computer is back online: the lights are on (but where the pale rider put them out). The city has power once
## they all are.
func lit() -> bool:
	if area == "city":
		return Game.all_online()
	return Game.terminals_online.has(area) and not dark


func _process(delta: float) -> void:
	_sync_drops()
	_tick_gold()
	_tick_horde()
	if state == "play" and is_displayed() and Net.is_host():
		Game.run_time += delta
		Game.tick_death(delta)
		Game.tick_deals()
	if not puppet and _built and state == "play":
		_sync_death()
		_tick_boss_regen(delta)
		_let_go()
		_tick_boss_doors(delta)
		if Net.online:
			_tick_revives(delta)
	if Net.online and is_displayed() and state == "play":
		_revive_prompts()
	if is_displayed():
		_local_buttons()
		Sfx.set_tension(state == "play" and _death_here())
	if player and not is_instance_valid(player):
		player = null
	if player and is_displayed():
		Sfx.listener = player.global_position
	for i in range(pings.size() - 1, -1, -1):
		pings[i]["t"] = float(pings[i]["t"]) + delta
		if float(pings[i]["t"]) > 2.0:
			pings.remove_at(i)
	_fx_budget = 6
	if state == "play" and not puppet and not alive_players().is_empty():
		_tick_idle(delta)
		_tick_called()
		_tick_events(delta)
	shake = maxf(0.0, shake - delta * 18.0)


## locator and spectator controls (local machine only)
func _local_buttons() -> void:
	if Input.is_action_just_pressed("locator"):
		show_locator()
	if Input.is_action_just_pressed("map"):
		hud.toggle_map()
	if Net.online and state == "play":
		var me := player_by_peer(Net.my_id)
		if me == null or me.dead or Net.waiting(Net.my_id):
			if Input.is_action_just_pressed("next_weapon"):
				Net.request_spectate(1)
			elif Input.is_action_just_pressed("prev_weapon"):
				Net.request_spectate(-1)


# ------------------------------------------------------------------ network mirroring
## host: everything that moves. Net sends each friend the part that's new to him (snapshot_for)
func build_snapshot() -> Dictionary:
	var ps := {}
	for p in players:
		if is_instance_valid(p):
			ps[p.peer_id] = p.net_state().values()
	var codes := {}
	var where := {}
	for e: Enemy in enemies:
		if not e.dead:
			codes[e.net_id] = Sent.code(e)
			where[e.net_id] = e.position
	var gone := PackedInt32Array()
	for id: int in _told_of:
		if not codes.has(id):
			gone.append(id)
	if not gone.is_empty():
		emit(["gone", gone])
	_told_of = codes
	var bs := PackedFloat32Array()
	for id in bat_by_id.keys():
		var b := _live(bat_by_id, id) as Node2D
		if b and not b.is_queued_for_deletion():
			bs.append_array([id, b.position.x, b.position.y, minion_kind(b)])
		else:
			bat_by_id.erase(id)
	var sts := PackedInt32Array()
	for id in struct_by_id.keys():
		var n := _live(struct_by_id, id) as Node
		if n and not n.is_queued_for_deletion():
			sts.append(id)
		else:
			struct_by_id.erase(id)
	var crawlers := PackedFloat32Array()  # builds that move: id, x, y, flags
	for node in structure_list("clone"):  # Purple's bodies (flags: number * 2 + invisible)
		var cb := node as PurpleBody
		crawlers.append_array([int(cb.get_meta("net_id", 0)), cb.position.x, cb.position.y,
			cb.body_no * 2 + (1 if cb.invisible else 0)])
	for node in structure_list("mine"):
		var mn := node as Mine
		if mn.seek:
			crawlers.append_array([int(mn.get_meta("net_id", 0)), mn.position.x, mn.position.y,
				1.0 if mn.emerged else 0.0])
	var t := [terminals[0].state, terminals[0].progress] if not terminals.is_empty() else []
	var boss := []
	if is_instance_valid(active_boss) and not active_boss.dead:
		boss = [active_boss.net_id, boss_name, active_boss.hp / active_boss.max_hp]
	return {"players": ps, "codes": codes, "where": where, "rest": [PackedInt32Array(ps.keys()), bs, sts, t,
		extraction.net() if extraction else [], boss, hall_room, boss_doors.map(func(d: BossDoor) -> bool: return d.locked),
		crawlers, relic.progress if relic else 0.0, dark]}


## host -> one friend: [[player, which, values...], monsters, which, values], only what's new to him
func snapshot_for(all: Dictionary, sent: Sent, view_peer: int) -> Array:
	sent.tick += 1
	var ps := []
	var known: Dictionary = all["players"]
	sent.keep(known.keys())
	for peer: int in known:
		var news := sent.changes(peer, known[peer])
		if not news.is_empty():
			ps.append([peer, char_of_player(peer)] + news)
	var eyes := player_by_peer(view_peer)
	var rest := sent.changes(0, all["rest"])
	return [ps, sent.monsters(all["codes"], all["where"], eyes.global_position if eyes else Vector2.ZERO)] + rest


func char_of_player(peer: int) -> int:
	return Game.CHARACTERS.keys().find(player_by_peer(peer).char_id)


## client: apply a snapshot (`view_peer` = whose eyes this client looks through)
func apply_snapshot(snap: Array, view_peer: int) -> void:
	if snap.size() > 2:
		for i in (snap[2] as PackedByteArray).size():
			_net_rest[snap[2][i]] = snap[3][i]
	if _net_rest.size() < 11:
		return  # one got lost: it all comes again
	# players
	var here: PackedInt32Array = _net_rest[0]
	for row in snap[0]:
		var peer := int(row[0])
		if not here.has(peer):
			continue
		var p := player_by_peer(peer)
		if p == null:
			p = add_player(peer, str(Game.CHARACTERS.keys()[int(row[1])]), {})
		p.merge_net_state(row[2], row[3])
	for p in players.duplicate():
		if not here.has(p.peer_id):
			remove_player(p.peer_id)
	var vp := player_by_peer(view_peer)
	if vp and vp != player:
		view_player(view_peer)
	# monsters: those that changed (the dead: the "gone" event)
	var es: PackedByteArray = snap[1]
	for i in range(0, es.size(), Sent.ROW):
		var e := _live(enemy_by_id, es.decode_u16(i)) as Enemy
		if e:
			e.apply_net(Vector2(es.decode_u16(i + 2), es.decode_u16(i + 4)) / 16.0, es[i + 6],
				Color(es[i + 7] / 80.0, es[i + 8] / 80.0, es[i + 9] / 80.0))
	# bats
	var bs: PackedFloat32Array = _net_rest[1]
	var bats_alive := {}
	for i in range(0, bs.size(), 4):
		var id := int(bs[i])
		bats_alive[id] = true
		var b := _live(bat_by_id, id) as Node2D
		if b == null:
			b = _bat_local(id, Vector2(bs[i + 1], bs[i + 2]), int(bs[i + 3]))
		b.set("net_pos", Vector2(bs[i + 1], bs[i + 2]))
	_prune(bat_by_id, bats_alive)
	# builds that are gone
	var sts := {}
	for id in _net_rest[2]:
		sts[int(id)] = true
	_prune(struct_by_id, sts)
	var crawlers: PackedFloat32Array = _net_rest[8]
	for i in range(0, crawlers.size(), 4):
		var mover := _live(struct_by_id, int(crawlers[i])) as Node2D
		if mover:
			mover.set("net_pos", Vector2(crawlers[i + 1], crawlers[i + 2]))
			if mover is Mine:
				(mover as Mine).emerged = crawlers[i + 3] > 0.5
			elif mover is PurpleBody:
				(mover as PurpleBody).body_no = int(crawlers[i + 3]) / 2
				(mover as PurpleBody).invisible = int(crawlers[i + 3]) % 2 == 1
	# computer, boss, cantina hall
	if not terminals.is_empty():
		terminals[0].net_set(int(_net_rest[3][0]), float(_net_rest[3][1]))
	if extraction:
		extraction.net_set(_net_rest[4])
	var boss: Array = _net_rest[5]
	if boss.is_empty():
		active_boss = null
	else:
		var be := _live(enemy_by_id, int(boss[0])) as Enemy
		if be:
			active_boss = be
			boss_name = str(boss[1])
			be.hp = float(boss[2]) * be.max_hp
	hall_room = int(_net_rest[6])
	var dl: Array = _net_rest[7]
	for i in mini(dl.size(), boss_doors.size()):
		boss_doors[i].set_locked(bool(dl[i]))
	if relic:
		relic.progress = float(_net_rest[9])
	set_dark(bool(_net_rest[10]))


## The object stored under `id`, or null once it has been freed. Always read the id maps
## through this: touching a freed object (even casting it) can crash an exported build.
func _live(map: Dictionary, id: Variant) -> Object:
	var v: Variant = map.get(id)
	return v if is_instance_valid(v) else null


func _prune(map: Dictionary, keep: Dictionary) -> void:
	for id in map.keys():
		if not keep.has(id):
			var n := _live(map, id) as Node
			map.erase(id)
			if n:
				n.queue_free()


## host -> one client, when they start looking at this area
func build_dump() -> Dictionary:
	var es := []
	for e: Enemy in enemies:
		if not e.dead:
			es.append([e.net_id, e.kind, e.position])
	var sts := []
	for id in struct_by_id:
		var n := _live(struct_by_id, id) as Node2D
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			sts.append([id, str(n.get_meta("what", "")), n.global_position, n.get_meta("params", {})])
	var bats := []
	for id in bat_by_id:
		var b := _live(bat_by_id, id) as Node2D
		if is_instance_valid(b):
			bats.append([id, b.position, minion_kind(b)])
	return {"e": es, "st": sts, "b": bats, "co": cocoons.map(func(c: Cocoon) -> bool: return c.torn)}


## client: make this copy match the host's area exactly
func apply_dump(dump: Dictionary) -> void:
	_net_rest = {}
	for i in mini(cocoons.size(), (dump["co"] as Array).size()):
		cocoons[i].torn = dump["co"][i]
	var keep := {}
	for row in dump["e"]:
		var id := int(row[0])
		keep[id] = true
		var e := _live(enemy_by_id, id) as Enemy
		if e and e.kind != str(row[1]):  # built differently here (doors opened since): the host is right
			enemies.erase(e)
			e.queue_free()
			e = null
		if e == null:
			e = create_enemy(str(row[1]))
			e.world = self
			e.position = row[2]
			add_enemy(e, id)
		e.position = row[2]
		e.net_pos = row[2]
	for id in enemy_by_id.keys():
		if not keep.has(id):
			var e := _live(enemy_by_id, id) as Enemy
			enemy_by_id.erase(id)
			enemies.erase(e)
			if is_instance_valid(e):
				e.queue_free()
	for row in dump["st"]:
		if not struct_by_id.has(int(row[0])):
			_structure_local(int(row[0]), str(row[1]), row[2], row[3])
	for row in dump["b"]:
		if not bat_by_id.has(int(row[0])):
			_bat_local(int(row[0]), row[1], int(row[2]))


## client: a summoned bat mirrored from the host
func _bat_local(id: int, pos: Vector2, kind: int) -> Node2D:
	var wf := Wolf.new()
	wf.pup = kind == 2
	wf.alpha = kind == 4
	var b: Node2D = wf
	b.set("world", self)
	b.set("puppet", true)
	b.set("net_id", id)
	b.position = pos
	b.set("net_pos", pos)
	bat_by_id[id] = b
	entities.add_child(b)
	return b


## client: one thing that happened on the host (see emit())
func apply_event(ev: Array) -> void:
	match str(ev[0]):
		"gone":
			for id: int in ev[1]:
				var e := _live(enemy_by_id, id) as Enemy
				enemy_by_id.erase(id)
				enemies.erase(e)
				if e:
					e.queue_free()
		"sfx":
			if ev[2] == null:
				Sfx.play(str(ev[1]), float(ev[3]), float(ev[4]))
			else:
				Sfx.play_at(str(ev[1]), ev[2], float(ev[3]), float(ev[4]))
		"sfx_p":
			if player and int(ev[1]) == player.peer_id:
				Sfx.play(str(ev[2]), float(ev[4]), float(ev[5]))
			else:
				Sfx.play_at(str(ev[2]), ev[3], float(ev[4]), float(ev[5]))
		"say":
			Game.say(str(ev[1]), ev[2])
		"say_p":
			if int(ev[1]) == Net.my_id:
				Game.say(str(ev[2]), ev[3])
		"blood":
			_blood_local(ev[1], ev[2], int(ev[3]), bool(ev[4]))
		"decal":
			_decal_local(ev[1], bool(ev[2]))
		"gibs":
			_gibs_local(ev[1], int(ev[2]), bool(ev[3]))
		"spark":
			_spark_local(ev[1])
		"explode":
			_explode_visual(ev[1])
		"glob":
			_glob_local(ev[1], ev[2], true)
		"bullet":
			_bullet_local(ev[1], ev[2], float(ev[3]), int(ev[4]), str(ev[5]), float(ev[6]), 0.0, 0.0, true,
				float(ev[7]), int(ev[8]))
		"grenade":
			_grenade_local(ev[1], ev[2], ev[3], true)
		"slash":
			var s := Slash.new()
			s.global_position = ev[1]
			s.rotation = float(ev[2])
			s.reach = float(ev[3])
			s.arc = float(ev[4])
			s.color = ev[5]
			glow.add_child(s)
		"ring":
			var r := Ring.new()
			r.anchor = ev[1]
			r.radius = float(ev[2])
			r.duration = float(ev[3])
			r.color = ev[4]
			r.inward = bool(ev[5])
			glow.add_child(r)
		"beam":
			_beam_local(ev[1], ev[2], float(ev[3]), ev[4])
		"shake":
			add_shake(float(ev[1]))
		"shake_p":
			if player and int(ev[1]) == player.peer_id:
				add_shake(float(ev[2]))
		"muzzle":
			var mp := player_by_peer(int(ev[1]))
			if mp:
				mp.flash_muzzle()
		"vent":
			_vent_local(int(ev[1]))
		"rattle":
			_rattle_local(int(ev[1]))
		"ping":
			_ping_local(ev[1], ev[2])
		"enemy_add":
			if not enemy_by_id.has(int(ev[1])):
				var e := create_enemy(str(ev[2]))
				e.world = self
				e.position = ev[3]
				add_enemy(e, int(ev[1]))
		"st_add":
			if not struct_by_id.has(int(ev[1])):
				_structure_local(int(ev[1]), str(ev[2]), ev[3], ev[4])
		"net":
			var vn := _net_local(ev[1], ev[2], float(ev[3]), float(ev[4]), 0.0, 0, true)
			if ev.size() > 5:
				vn.modulate = ev[5]
		"cleave":
			_cleave_local(ev[1], ev[2], null, true)
		"saw_wave":
			_saw_wave_local(ev[1], ev[2], 1.0, true, bool(ev[3]))
		"cleaver":
			_cleaver_local(ev[1], ev[2], null, true)
		"cocoon":
			cocoons[int(ev[1])].tear()
		"cleaver_gone":
			_cleaver_gone_local()
		"bat_add":
			if not bat_by_id.has(int(ev[1])):
				_bat_local(int(ev[1]), ev[2], int(ev[3]))
		"hazard":
			_hazard_local(ev[1], float(ev[2]), float(ev[3]), 0.0, 0.0, str(ev[4]), true)
		"bolts":
			var bp := player_by_peer(int(ev[1]))
			if bp:
				_bolts_local(bp, float(ev[2]), true)
