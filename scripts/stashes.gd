class_name Stashes
extends Node
## The lockers of an area, and what lies in them: everything there is to find but the relics and the machines.
## Only lockers can be searched, every locker can, and they look the same everywhere: the rest of the furniture is
## scenery. Every machine puts them in the same places; the host decides what's inside (Game.loot) and who takes it.

const MOST := 3  ## in a room, or a street (but where RoomLayouts says otherwise)
const MOST_IN_ALL := 9  ## in an area
const MOST_IN_CITY := 15
const IN_STREETS := 6  ## of those 15
const REACH := 15.0  ## px from the locker
const SIZE := Vector2(12, 8)  ## its footprint, px
const SCENERY := {"drawers": Vector2(16, 8), "desk": Vector2(26, 9)}  ## what else stands against the walls
const KINDS := {"laboratory": ["drawers", "desk"], "prison": ["desk"], 
	"junkyard": ["drawers"], "bridge": ["desk", "drawers"], "asylum": ["drawers", "desk"], "crypt": ["drawers"],
	"city": ["drawers", "desk"]}
const CITY := {"ammo": 14, "medkit": 9}  ## in the city, where the run ends: far more of both (a third more for each teammate)
const AMMO := Vector2i(2, 3)  ## finds of Game.AMMO_FOUND in an area (one more for each teammate)

var world: World
var list: Array[Dictionary] = []  ## {"id", "room" (or street: MapGen.zones), "rect" (px)}
var by_id: Dictionary = {}
var _dice := RandomNumberGenerator.new()


# ------------------------------------------------------------------ the furniture
func in_room(i: int) -> Array[Dictionary]:
	return list.filter(func(s: Dictionary) -> bool: return s["room"] == i)


## The lockers, then drawers and desks around them. One locker wherever something always lies, one for the music tape,
## and the others in rooms drawn at random
func furnish() -> void:
	if RoomLayouts.ROOMS.has(world.area):  # laid out by hand
		return
	_dice.seed = hash("stashes%d%s" % [Game.run_seed, world.area])
	var most := MOST_IN_CITY if world.area == "city" else MOST_IN_ALL
	var free: Array[int] = []
	for i in world.gen.rooms.size():
		var tag := _tag(i)
		if _hides(world.gen.infos[i]) or tag == "cell":
			_locker(i, true)
		if tag not in ["metro", "boss", "vault", "cell", "cemetery", "pod", "park", "memorial"] and i != world.merchant_room:
			free.append(i)
	for i in _shuffled(_quiet_rooms().filter(func(i: int) -> bool: return i in free)):
		if _locker(i, false):
			break
	if world.area == "city":
		var streets := _shuffled(range(world.gen.rooms.size(), world.gen.zones().size()))
		for i: int in _shuffled(streets + streets + streets):
			if list.size() >= IN_STREETS:
				break
			_street_locker(i)
	for i: int in _shuffled(free + free + free):
		if list.size() >= most:
			break
		if in_room(i).size() < MOST:
			_locker(i, false)
	for i in free:
		for k in 2 + int(world.gen.rooms[i].get_area() >= 110) - in_room(i).size():
			var kinds: Array = KINDS[world.area]
			var what: String = kinds[_dice.randi() % kinds.size()]
			var at := _wall_spot(i, SCENERY[what])
			if at != Vector2.INF:
				world._solid_prop(what, at, SCENERY[what]).variant = {"crypt": 1, "junkyard": 2}.get(world.area, 0)


func _tag(i: int) -> String:
	return str(world.gen.infos[i].get("tag", ""))


func _shuffled(a: Array) -> Array:
	for k in range(a.size() - 1, 0, -1):
		var j := _dice.randi_range(0, k)
		var x: Variant = a[j]
		a[j] = a[k]
		a[k] = x
	return a


## does something always lie in that room?
func _hides(info: Dictionary) -> bool:
	return str(info.get("item", "")) in ["key", "half"] or int(info.get("heal", 0)) > 0


func _locker(i: int, needed: bool) -> bool:
	var at := _wall_spot(i, SIZE)
	if at == Vector2.INF and needed:  # no wall free: in the room, as close to it as can be
		var r := world.gen.rooms[i]
		for c in r.get_area():
			var to := world.cell_center(r.position + Vector2i(c % r.size.x, c / r.size.x))
			if world._fits(Rect2(to - SIZE / 2.0, SIZE), false):
				at = to
				break
	if at == Vector2.INF:
		return false
	stand(i, at)
	return true


func stand(i: int, at: Vector2, face: float = 0.0) -> void:
	var size := SIZE if fmod(face, 180.0) == 0.0 else Vector2(SIZE.y, SIZE.x)
	world._solid_prop("locker", at, size).face = face
	var c := Vector2i((at / World.TILE).floor())
	var s := {"id": c.y * MapGen.W + c.x, "room": i, "rect": Rect2(at - size / 2.0, size)}
	list.append(s)
	by_id[s["id"]] = s


## a safe that's searched like a locker: `holds` is always in it, and nothing else
func stand_safe(i: int, at: Vector2, size: Vector2, holds: Array) -> void:
	world._solid_prop("loot_safe", at, size)
	var c := Vector2i((at / World.TILE).floor())
	var s := {"id": c.y * MapGen.W + c.x, "room": i, "rect": Rect2(at - size / 2.0, size), "holds": holds}
	list.append(s)
	by_id[s["id"]] = s
	var n := LootSafe.new()
	n.world = world
	n.id = s["id"]
	n.position = at
	world.entities.add_child(n)


func is_safe(id: int) -> bool:
	return by_id.has(id) and (by_id[id] as Dictionary).has("holds")


## somewhere against the north wall of a room (INF: no space left)
func _wall_spot(i: int, size: Vector2) -> Vector2:
	var r := world.gen.rooms[i]
	for x: int in _shuffled(range(r.position.x + 1, r.end.x - 1)):
		if world.kitchen.grow(1).has_point(Vector2i(x, r.position.y)):
			continue
		var at := world.cell_center(Vector2i(x, r.position.y)) + Vector2(0, -2)
		if world._fits(Rect2(at - size / 2.0, size), true):
			return at
	return Vector2.INF


## on the pavement, against the front of a building
func _street_locker(i: int) -> void:
	var r: Rect2i = world.gen.zones()[i]
	if r.size.x < 12 or r.size.y < 7 or in_room(i).size() >= MOST:
		return
	for k in 12:
		var at := world.cell_center(Vector2i(_dice.randi_range(r.position.x + 1, r.end.x - 2), r.position.y)) + Vector2(0, -2)
		if world._fits(Rect2(at - SIZE / 2.0, SIZE), true, true):
			stand(i, at)
			return


# ------------------------------------------------------------------ what's inside
## host: hides everything, the first time this area is built in the run
func fill() -> void:
	if world.puppet:
		return
	if Game.loot.has(world.area):  # a resumed run
		_rehouse(Game.loot[world.area])
		return
	Game.loot[world.area] = {}
	Game.searched[world.area] = {}
	for s in list:
		if s.has("holds"):
			Game.loot[world.area][s["id"]] = (s["holds"] as Array).duplicate()
	var ammo := _dice.randi_range(AMMO.x, AMMO.y) + Net.player_ids().size() - 1  # but in the city
	for i in world.gen.rooms.size():
		var info := world.gen.infos[i]
		var room := world.gen.names[i]
		match str(info.get("item", "")):
			"key":
				if not Game.keys_taken.has(Game.key_id(world.area, room)):
					_hide("key", in_room(i))
			"half":
				_hide("half", in_room(i))
		if _tag(i) == "cell" and not (Game.cells["open"].has(room) or Game.rivals_beaten.has(room)):
			continue  # Green or White is still in there
		for k in int(info.get("heal", 0)):
			_hide("medkit", in_room(i))
		for k in int(info.get("rounds", 0)):
			_hide("ammo", in_room(i))
			ammo -= 1
	if Game.tape_area() == world.area and not Game.tape_found:
		_hide_tape()
	var anywhere := list.filter(func(s: Dictionary) -> bool: return _tag(s["room"]) != "cell" and not world.gen.infos[s["room"]].has("rounds"))
	if world.area == "city":
		for kind: String in CITY:
			for k in roundi(CITY[kind] * (1.0 + (Net.player_ids().size() - 1) / 3.0)):
				_hide(kind, anywhere)
	else:
		for k in ammo:
			_hide("ammo", anywhere)
	Net.mark_global_dirty()


## in one of these, an empty one if there is any
func _hide(kind: String, where: Array) -> void:
	var loot: Dictionary = Game.loot[world.area]
	where = where.filter(func(s: Dictionary) -> bool: return not s.has("holds"))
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
	var rooms := _quiet_rooms()
	_hide("tape", list.filter(func(s: Dictionary) -> bool: return s["room"] in rooms))


## where the music tape can be: a room that holds nothing else and can be walked to without opening any door
func _quiet_rooms() -> Array[int]:
	var shut: Array[Rect2i] = []
	for d in world.gen.doors:
		shut.append(d["rect"])
	var open := world.gen.reachable_zones(shut)
	var out: Array[int] = []
	for i in open.size():
		var info := world.gen.infos[i]
		if open[i] and not (info.has("tag") or info.has("item") or info.has("slot") or info.has("drugs") or info.has("stone")):
			out.append(i)
	return out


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
	if searched(s["id"]) and contents(s["id"]).is_empty():
		world.hud.prompt = "SAFE: EMPTY" if is_safe(s["id"]) else "LOCKER: EMPTY"
		return
	world.hud.prompt = "%s SEARCH THE %s" % [Game.btn_for("interact"), "SAFE" if is_safe(s["id"]) else "LOCKER"]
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
			Game.find_tape()
			world.sfx_at("levelup", p.global_position, -4.0, 0.0)
			Net.global_say("MUSIC TAPE FOUND  ·  PLAY IT FROM THE INVENTORY", Game.TAPE_COLOR)
		"credits":
			Game.safes_open[Game.COMMANDER_SAFE] = true
			world.sfx_at("levelup", p.global_position, -4.0, 0.2)
			Net.global_say("+%d CREDITS AT THE END OF THE RUN" % Game.CREDITS_COMMANDER, Safe.GLOW)
		_:
			if not Game.room_for(p.peer_id, kind):
				return
			p.take_item(kind, Game.AMMO_FOUND if kind == "ammo" else 1)
	(Game.loot[world.area][id] as Array).erase(kind)
	Net.mark_global_dirty()
