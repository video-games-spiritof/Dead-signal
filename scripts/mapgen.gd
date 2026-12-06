class_name MapGen
extends RefCounted
## Derelict-ship layout: rectangular rooms joined by 3-wide corridors
## (minimum spanning tree + a few extra loops). Pure data, no nodes.
## Each area passes a profile (room counts and sizes), see Game.AREAS, plus its hand-designed
## rooms (RoomTemplates): "fixed" rooms of an exact size (set piece, relic room) are placed right
## after the big ones, and the "arena" layout is stamped into the computer room. A stamp's
## pillars (#) are carved back out of the floor; `stamps` tells World where each one landed so it
## can add the props, hazards, boss and relic.

const W := 96
const H := 72
const VOID := 0
const ROOM := 1
const CORR := 2

var grid := PackedByteArray()
var rooms: Array[Rect2i] = []
var start_room := 0
var terminal_rooms: Array[int] = []  ## one room: the computer (and boss) room
## {"id": "arena" | "set" | "relic", "room": index, "origin": top-left cell, "rows": layout}
var stamps: Array[Dictionary] = []
var profile: Dictionary = {}

const DEFAULT_PROFILE := {"rooms": 20, "big": 5, "big_w": [15, 19], "big_h": [11, 14],
	"small_w": [7, 13], "small_h": [6, 10], "gap": 3}
var dist := PackedInt32Array()  ## BFS steps from the start room centre, -1 = unreachable
var rng := RandomNumberGenerator.new()


func generate(seed_value: int, area_profile: Dictionary = {}) -> void:
	profile = DEFAULT_PROFILE.duplicate()
	profile.merge(area_profile, true)
	rng.seed = seed_value
	grid.resize(W * H)
	grid.fill(VOID)
	rooms.clear()
	terminal_rooms.clear()
	stamps.clear()
	_fixed_rooms.clear()
	_place_rooms()
	for r in rooms:
		_carve_rect(r, ROOM)
	_connect_rooms()
	_pick_start_and_terminals()
	_stamp_all()


## the room a stamp of this id landed in (-1: none)
func stamp_room(id: String) -> int:
	for s in stamps:
		if str(s["id"]) == id:
			return int(s["room"])
	return -1


func stamp_of(id: String) -> Dictionary:
	for s in stamps:
		if str(s["id"]) == id:
			return s
	return {}


func idx(x: int, y: int) -> int:
	return y * W + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func cell(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return VOID
	return grid[idx(x, y)]


func is_floor(x: int, y: int) -> bool:
	return cell(x, y) != VOID


## A wall is any empty cell touching a floor cell (8-neighbourhood).
func is_wall(x: int, y: int) -> bool:
	if is_floor(x, y):
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if is_floor(x + dx, y + dy):
				return true
	return false


func room_at(x: int, y: int) -> int:
	for i in rooms.size():
		if rooms[i].has_point(Vector2i(x, y)):
			return i
	return -1


# ------------------------------------------------------------------ steps
var _fixed_rooms: Dictionary = {}  ## stamp id -> room index (exact-size rooms)


func _place_rooms() -> void:
	var attempts := 0
	var max_rooms := int(profile["rooms"])
	var big_count := int(profile["big"])
	var gap := int(profile["gap"])
	var fixed: Array = profile.get("fixed", [])
	var fixed_i := 0
	var fixed_tries := 0
	while rooms.size() < max_rooms + fixed.size() and attempts < 1500:
		attempts += 1
		var big := rooms.size() < big_count  # the first rooms are the big halls / boss arenas
		var rw: int
		var rh: int
		var placing_fixed := not big and fixed_i < fixed.size()
		if placing_fixed:  # then the hand-designed rooms, at their exact size
			var sz: Vector2i = fixed[fixed_i]["size"]
			rw = sz.x
			rh = sz.y
			fixed_tries += 1
			if fixed_tries > 300:  # no room for it on this map: skip it
				fixed_i += 1
				fixed_tries = 0
				continue
		else:
			var bw: Array = profile["big_w"] if big else profile["small_w"]
			var bh: Array = profile["big_h"] if big else profile["small_h"]
			rw = rng.randi_range(int(bw[0]), int(bw[1]))
			rh = rng.randi_range(int(bh[0]), int(bh[1]))
		var r := Rect2i(rng.randi_range(2, W - rw - 3), rng.randi_range(2, H - rh - 3), rw, rh)
		var ok := true
		for o in rooms:
			if r.grow(gap).intersects(o):
				ok = false
				break
		if ok:
			if placing_fixed:
				_fixed_rooms[str(fixed[fixed_i]["id"])] = rooms.size()
				fixed_i += 1
				fixed_tries = 0
			rooms.append(r)


## carve the arena into the computer room and the fixed rooms' layouts; a stamp whose pillars
## would cut part of the map off is undone
func _stamp_all() -> void:
	var arena: Array = profile.get("arena", [])
	if not arena.is_empty() and not terminal_rooms.is_empty():
		var r := rooms[terminal_rooms[0]]
		var size := Vector2i(str(arena[0]).length(), arena.size())
		if r.size.x >= size.x and r.size.y >= size.y:
			var c_col := str(arena[0]).find("C")
			var origin := Vector2i(r.get_center().x - (c_col if c_col >= 0 else size.x / 2), r.position.y)
			origin.x = clampi(origin.x, r.position.x, r.end.x - size.x)
			_stamp("arena", terminal_rooms[0], origin, arena)
	for f in profile.get("fixed", []):
		var id := str(f["id"])
		if _fixed_rooms.has(id):
			_stamp(id, _fixed_rooms[id], rooms[_fixed_rooms[id]].position, f["rows"])
	_bfs(rooms[start_room].get_center())


func _stamp(id: String, room: int, origin: Vector2i, rows: Array) -> void:
	var carved: Array[Vector2i] = []
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			var c := origin + Vector2i(x, y)
			if row[x] == "#" and in_bounds(c.x, c.y) and grid[idx(c.x, c.y)] != VOID:
				carved.append(c)
				grid[idx(c.x, c.y)] = VOID
	if not _all_connected():
		for c in carved:  # it would cut the map: keep the room open instead
			grid[idx(c.x, c.y)] = ROOM
		carved.clear()
	stamps.append({"id": id, "room": room, "origin": origin, "rows": rows, "carved": not carved.is_empty()})


## can every floor cell be reached from the station?
func _all_connected() -> bool:
	_bfs(rooms[start_room].get_center())
	for i in grid.size():
		if grid[i] != VOID and dist[i] < 0:
			return false
	return true


func _carve_rect(r: Rect2i, value: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			grid[idx(x, y)] = value


func _carve_corr_cell(x: int, y: int) -> void:
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var cx := x + ox
			var cy := y + oy
			if cx > 0 and cy > 0 and cx < W - 1 and cy < H - 1 and grid[idx(cx, cy)] == VOID:
				grid[idx(cx, cy)] = CORR


func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	var horizontal_first := rng.randf() < 0.5
	var corner := Vector2i(b.x, a.y) if horizontal_first else Vector2i(a.x, b.y)
	_carve_line(a, corner)
	_carve_line(corner, b)


func _carve_line(a: Vector2i, b: Vector2i) -> void:
	var p := a
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	_carve_corr_cell(p.x, p.y)
	while p != b:
		p += step
		_carve_corr_cell(p.x, p.y)


func _connect_rooms() -> void:
	var n := rooms.size()
	var centers: Array[Vector2i] = []
	for r in rooms:
		centers.append(r.get_center())
	var connected := {}
	var in_tree: Array[int] = [0]
	# Prim's minimum spanning tree on room centres
	while in_tree.size() < n:
		var best_d := INF
		var best := Vector2i(-1, -1)
		for i: int in in_tree:
			for j in n:
				if j in in_tree:
					continue
				var d := Vector2(centers[i]).distance_to(Vector2(centers[j]))
				if d < best_d:
					best_d = d
					best = Vector2i(i, j)
		in_tree.append(best.y)
		connected[_key(best.x, best.y)] = true
		_carve_corridor(centers[best.x], centers[best.y])
	# a few loops so the player can circle around enemies
	for i in n:
		if rng.randf() > 0.3:
			continue
		var best_j := -1
		var best_d := INF
		for j in n:
			if j == i or connected.has(_key(i, j)):
				continue
			var d := Vector2(centers[i]).distance_to(Vector2(centers[j]))
			if d < best_d:
				best_d = d
				best_j = j
		if best_j >= 0 and best_d < 45.0:
			connected[_key(i, best_j)] = true
			_carve_corridor(centers[i], centers[best_j])


func _key(a: int, b: int) -> String:
	return "%d_%d" % [mini(a, b), maxi(a, b)]


func _bfs(from: Vector2i) -> void:
	dist.resize(W * H)
	dist.fill(-1)
	var queue: Array[Vector2i] = [from]
	dist[idx(from.x, from.y)] = 0
	var head := 0
	while head < queue.size():
		var p := queue[head]
		head += 1
		var d := dist[idx(p.x, p.y)]
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + o
			if is_floor(q.x, q.y) and dist[idx(q.x, q.y)] == -1:
				dist[idx(q.x, q.y)] = d + 1
				queue.append(q)


func room_dist(i: int) -> int:
	var c := rooms[i].get_center()
	return dist[idx(c.x, c.y)]


## start (= subway station) is a small room; the computer room is the big room
## farthest from it
func _pick_start_and_terminals() -> void:
	var big_count := mini(int(profile["big"]), rooms.size())
	var small: Array[int] = []
	var fixed_ids := _fixed_rooms.values()
	for i in rooms.size():
		if i >= big_count and not (i in fixed_ids):  # the station is never a hand-designed room
			small.append(i)
	start_room = small[rng.randi() % small.size()] if small.size() > 0 else rooms.size() - 1
	_bfs(rooms[start_room].get_center())
	var best := -1
	var best_d := -1
	for i in rooms.size():
		if i == start_room:
			continue
		var is_big := i < big_count
		var d := room_dist(i) + (100000 if is_big else 0)  # prefer big rooms, then distance
		if d > best_d:
			best_d = d
			best = i
	terminal_rooms = [best]
