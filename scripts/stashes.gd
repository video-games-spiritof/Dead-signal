class_name Stashes
extends Node
## The furniture of an area that can be searched, and what lies in it: everything there is to find but the
## relics and the machines. Every machine builds the same furniture; the host decides what's inside
## (Game.loot) and who takes it. Most of it is empty.

const MOST := 3  ## in a room, or a stretch of corridor or street: the rest of the furniture is only scenery
const MOST_IN_ALL := 9  ## in an area
const MOST_IN_CITY := 15
const REACH := 15.0  ## px from the furniture
const TITLES := {"locker": "LOCKER", "drawers": "DRAWERS", "desk": "DESK", "workbench": "WORKBENCH", "counter": "COUNTER",
	"shelf": "SHELF", "sarcophagus": "SARCOPHAGUS", "rust_drum": "DRUM", "mausoleum": "MAUSOLEUM",
	"car": "CAR", "dumpster": "DUMPSTER", "kiosk": "NEWSSTAND"}
const SIZES := {"locker": Vector2(12, 8), "drawers": Vector2(16, 8), "desk": Vector2(26, 9)}  ## footprints, px
const KINDS := {"dormitory": ["locker", "drawers"], "laboratory": ["drawers", "desk", "locker"], "prison": ["locker", "desk"],
	"cantina": ["drawers", "locker"], "junkyard": ["locker", "drawers"], "bridge": ["desk", "locker", "drawers"],
	"asylum": ["drawers", "desk", "locker"], "crypt": ["drawers"], "city": ["locker", "drawers", "desk"]}
const CITY := {"ammo": 14, "medkit": 9}  ## in the city, where the run ends: far more of both (a third more for each teammate)
const AMMO := Vector2i(2, 3)  ## finds of Game.AMMO_FOUND in an area (one more for each teammate)

var world: World
var list: Array[Dictionary] = []  ## {"id", "what", "room" (or street: MapGen.zones), "rect" (px)}
var by_id: Dictionary = {}
var _dice := RandomNumberGenerator.new()


# ------------------------------------------------------------------ the furniture
## World put some furniture down: can it be searched?
func note(what: String, rect: Rect2) -> void:
	if not TITLES.has(what):
		return
	var c := Vector2i((rect.get_center() / World.TILE).floor())
	var zones := world.gen.zones()
	for i in zones.size():
		if zones[i].has_point(c):
			if i != world.merchant_room:
				var s := {"id": c.y * MapGen.W + c.x, "what": what, "room": i, "rect": rect}
				list.append(s)
				by_id[s["id"]] = s
			return


func in_room(i: int) -> Array[Dictionary]:
	return list.filter(func(s: Dictionary) -> bool: return s["room"] == i)


## lockers, drawers and desks against the north walls
func furnish() -> void:
	_dice.seed = hash("stashes%d%s" % [Game.run_seed, world.area])
	for i in world.gen.rooms.size():
		var info := world.gen.infos[i]
		var tag := str(info.get("tag", ""))
		if tag in ["metro", "boss", "vault", "cemetery", "pod", "park", "memorial"] or i == world.merchant_room:
			continue
		var room := world.gen.rooms[i].get_area()
		var want := 1 if tag == "cell" else 2 + int(room >= 110)
		if _hides(info):
			want = MOST if tag != "cell" else 1
		for k in want - in_room(i).size():
			_put_one(i, _hides(info))


## no more than MOST in the same place, nor than MOST_IN_ALL in the area, drawn at random: the others can't be
## searched. Every machine makes the same draw. Where something always lies, one stays, and one for the music tape
func _thin_out() -> void:
	for i in world.gen.zones().size():
		var here := in_room(i)
		while here.size() > MOST:
			var s: Dictionary = here.pop_at(_dice.randi() % here.size())
			_drop(s)
	var kept: Array[Dictionary] = []
	for i in world.gen.rooms.size():
		var here := in_room(i)
		if not here.is_empty() and (_hides(world.gen.infos[i]) or str(world.gen.infos[i].get("tag", "")) == "cell"):
			kept.append(here[_dice.randi() % here.size()])
	var quiet := _quiet_ones()
	if not quiet.is_empty():
		kept.append(quiet[_dice.randi() % quiet.size()])
	var others := list.filter(func(s: Dictionary) -> bool: return not s in kept)
	while list.size() > (MOST_IN_CITY if world.area == "city" else MOST_IN_ALL) and not others.is_empty():
		_drop(others.pop_at(_dice.randi() % others.size()))


func _drop(s: Dictionary) -> void:
	list.erase(s)
	by_id.erase(s["id"])


## does something always lie in that room?
func _hides(info: Dictionary) -> bool:
	return str(info.get("item", "")) in ["key", "half"] or int(info.get("heal", 0)) > 0


func _put_one(i: int, needed: bool) -> void:
	var r := world.gen.rooms[i]
	var kinds: Array = KINDS[world.area]
	var what: String = kinds[_dice.randi() % kinds.size()]
	var size: Vector2 = SIZES[what]
	var spots := range(r.position.x + 1, r.end.x - 1)
	for k in spots.size():
		var j := _dice.randi_range(k, spots.size() - 1)
		var x: int = spots[j]
		spots[j] = spots[k]
		spots[k] = x
		var at := world.cell_center(Vector2i(x, r.position.y)) + Vector2(0, -2)
		if world._fits(Rect2(at - size / 2.0, size), true):
			_stand(what, at, size)
			return
	if not needed or not in_room(i).is_empty():
		return
	for y in range(r.position.y + 1, r.end.y - 1):  # no wall free: in the room, as close to it as can be
		for x in range(r.position.x + 1, r.end.x - 1):
			var at := world.cell_center(Vector2i(x, y))
			if world._fits(Rect2(at - size / 2.0, size), false):
				_stand(what, at, size)
				return


func _stand(what: String, at: Vector2, size: Vector2) -> void:
	world._solid_prop(what, at, size).variant = {"crypt": 1, "dormitory": 1, "junkyard": 2}.get(world.area, 0)


# ------------------------------------------------------------------ what's inside
## host: hides everything, the first time this area is built in the run
func fill() -> void:
	_thin_out()
	if world.puppet:
		return
	if Game.loot.has(world.area):  # a resumed run
		_rehouse(Game.loot[world.area])
		return
	Game.loot[world.area] = {}
	Game.searched[world.area] = {}
	for i in world.gen.rooms.size():
		var info := world.gen.infos[i]
		var room := world.gen.names[i]
		match str(info.get("item", "")):
			"key":
				if not Game.keys_taken.has(Game.key_id(world.area, room)):
					_hide("key", in_room(i))
			"half":
				_hide("half", in_room(i))
		if str(info.get("tag", "")) == "cell" and not (Game.cells["open"].has(room) or Game.rivals_beaten.has(room)):
			continue  # Green or White is still in there
		for k in int(info.get("heal", 0)):
			_hide("medkit", in_room(i))
	if Game.tape_area() == world.area and not Game.tape_found:
		_hide_tape()
	var anywhere := list.filter(func(s: Dictionary) -> bool: return world.gen.infos[s["room"]].get("tag", "") != "cell")
	if world.area == "city":
		for kind: String in CITY:
			for k in roundi(CITY[kind] * (1.0 + (Net.player_ids().size() - 1) / 3.0)):
				_hide(kind, anywhere)
	else:
		for k in _dice.randi_range(AMMO.x, AMMO.y) + Net.player_ids().size() - 1:
			_hide("ammo", anywhere)
	Net.mark_global_dirty()


## in one of these, an empty one if there is any
func _hide(kind: String, where: Array) -> void:
	var loot: Dictionary = Game.loot[world.area]
	var free := where.filter(func(s: Dictionary) -> bool: return not loot.has(s["id"]))
	if not free.is_empty():
		where = free
	if where.is_empty():
		push_error("%s: nowhere to put a %s" % [world.area, kind])
		return
	var id: int = where[_dice.randi() % where.size()]["id"]
	if not loot.has(id):
		loot[id] = []
	loot[id].append(kind)


func _hide_tape() -> void:
	_hide("tape", _quiet_ones())


## where the music tape can be: in a room that holds nothing else and can be walked to without opening any door
func _quiet_ones() -> Array[Dictionary]:
	var shut: Array[Rect2i] = []
	for d in world.gen.doors:
		shut.append(d["rect"])
	var open := world.gen.reachable_zones(shut)
	return list.filter(func(s: Dictionary) -> bool:
		var info := world.gen.infos[s["room"]]
		return open[s["room"]] and not (info.has("tag") or info.has("item") or info.has("slot") or info.has("drugs") or info.has("stone")))


## a save from before the furniture moved: nothing gets lost, it goes next to where it was
func _rehouse(loot: Dictionary) -> void:
	for id: int in loot.keys():
		if by_id.has(id) or (loot[id] as Array).is_empty():
			continue
		var c := Vector2i(id % MapGen.W, id / MapGen.W)
		var best := {}
		for s in list:
			if best.is_empty() or _cells(s, c) < _cells(best, c):
				best = s
		var to: int = best["id"]
		loot[to] = (loot.get(to, []) as Array) + loot[id]
		(Game.searched[world.area] as Dictionary).erase(to)
		loot.erase(id)


func _cells(s: Dictionary, c: Vector2i) -> float:
	var away := 0.0 if world.gen.zones()[s["room"]].has_point(c) else 1000.0
	return away + (s["rect"] as Rect2).get_center().distance_to(world.cell_center(c)) / World.TILE


## what can still be taken there
func contents(id: int) -> Array:
	return ((Game.loot.get(world.area, {}) as Dictionary).get(id, []) as Array).filter(func(kind: String) -> bool:
		return not (kind == "half" and not Game.cells["halves"].has(half_id())) and not (kind == "tape" and Game.tape_found))


func searched(id: int) -> bool:
	return (Game.searched.get(world.area, {}) as Dictionary).has(id)


## whose key half lies in this area
func half_id() -> String:
	for id: String in Game.RIVALS:
		if Game.RIVALS[id]["half"] == world.area:
			return id
	return ""


# ------------------------------------------------------------------ searching
## the nearest one within reach ({} = none)
func near(at: Vector2, reach: float = REACH) -> Dictionary:
	var best := {}
	for s in list:
		var rect: Rect2 = s["rect"]
		var d := at.distance_to(at.clamp(rect.position, rect.end))
		if d <= reach:
			reach = d
			best = s
	return best


func reaches(p: Player, id: int) -> bool:
	if not by_id.has(id):
		return false
	var rect: Rect2 = by_id[id]["rect"]
	var at := p.global_position
	return at.distance_to(at.clamp(rect.position, rect.end)) <= REACH + 8.0  # online, he may have moved a little


## only whoever plays at this machine: the panel is local
func _process(_delta: float) -> void:
	var p := world.player
	if not is_instance_valid(p) or p.dead or not p.is_local() or world.state != "play" or world.hud.prompt != "":
		return
	var s := near(p.global_position)
	if s.is_empty():
		return
	var title: String = TITLES[s["what"]]
	if searched(s["id"]) and contents(s["id"]).is_empty():
		world.hud.prompt = "%s: EMPTY" % title
		return
	world.hud.prompt = "%s SEARCH THE %s" % [Game.btn_for("interact"), title]
	if Input.is_action_just_pressed("interact") and world.hud.open_stash(s["id"]):
		Net.request_loot(s["id"], "")


## host: `p` looks into one ("") or takes something out of it
func take(p: Player, id: int, kind: String) -> void:
	if p.dead or world.state != "play" or not reaches(p, id):
		return
	if kind == "":
		world.sfx_from(p, "container_open", -2.0, 0.06)
	if not searched(id):
		Game.searched[world.area][id] = true
		Net.mark_global_dirty()
	if not kind in contents(id):
		return
	match kind:
		"key":
			Game.keys_taken[Game.key_id(world.area, world.gen.names[by_id[id]["room"]])] = true
			Game.keys += 1
			world.sfx_at("levelup", p.global_position, -4.0, 0.3)
			Net.global_say("KEY FOUND  ·  %d IN HAND" % Game.keys, DroppedItem.COLORS["key"])
		"half":
			var who := half_id()
			Game.find_half(who)
			world.sfx_at("levelup", p.global_position, 0.0, 0.0)
			Net.global_say("HALF OF THE %s KEY  ·  YOURS FOR GOOD" % who.to_upper(), Game.RIVALS[who]["color"])
		"tape":
			Game.start_tape()
			world.sfx_at("levelup", p.global_position, -4.0, 0.0)
			Net.global_say("MUSIC TAPE  ·  +20%% SPEED  ·  %d CREDITS A KILL" % Game.TAPE_CREDITS, Game.TAPE_COLOR)
		_:
			if not Game.room_for(p.peer_id, kind):
				return
			p.take_item(kind, Game.AMMO_FOUND if kind == "ammo" else 1)
	(Game.loot[world.area][id] as Array).erase(kind)
	Net.mark_global_dirty()
