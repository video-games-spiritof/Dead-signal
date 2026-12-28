class_name MapGen
extends RefCounted
## One area's map as a grid of tiles, built from its fixed layout (ShipMaps). Pure data, no nodes.
## Zones are its rooms followed by its corridors. The hand-drawn layouts (RoomTemplates) are stamped
## into the rooms: their pillars (#) are carved back out of the floor, and `stamps` tells World where
## each one landed so it can add the props, hazards, boss and relic.

const W := 116
const H := 84
const OFFSET := Vector2i(2, 2)  ## added to the layouts' coordinates: room for the outer walls
const VOID := 0
const ROOM := 1
const CORR := 2

var grid := PackedByteArray()
var rooms: Array[Rect2i] = []
var names: Array[String] = []  ## each room's name in ShipMaps
var infos: Array[Dictionary] = []  ## each zone's ShipMaps entry (rooms, then corridors)
var halls: Array[Rect2i] = []
var doors: Array[Dictionary] = []  ## {"rect": tiles, "key"}
var vents: Array[Dictionary] = []  ## {"rect": tiles, "delay", "n", "after", "fake"}
var start_room := 0  ## the subway station
var boss_room := -1
## {"id": "arena" | "vault" | "merchant" | "set" | "relic", "room": index, "origin": top-left cell, "rows"}
var stamps: Array[Dictionary] = []
var _walls := PackedByteArray()  ## not 0: a wall
var dist := PackedInt32Array()  ## BFS steps from the last _bfs, -1 = unreachable


func load_area(area: String) -> void:
	var m: Dictionary = ShipMaps.MAPS[area]
	grid.resize(W * H)
	grid.fill(VOID)
	for h in m["halls"]:
		halls.append(_rect(h["r"]))
	for id in m["rooms"]:
		var info: Dictionary = m["rooms"][id]
		match str(info.get("tag", "")):
			"metro":
				start_room = rooms.size()
			"boss":
				boss_room = rooms.size()
		rooms.append(_rect(info["r"]))
		names.append(str(id))
		infos.append(info)
	for h in m["halls"]:
		infos.append(h)
	for r in halls:
		_carve_rect(r, CORR)
	for r in rooms:
		_carve_rect(r, ROOM)
	for d in m["doors"]:
		doors.append({"rect": _rect(d["r"]), "key": str(d["key"])})
	for v in m["vents"]:
		vents.append({"rect": _rect(v["r"]), "delay": float(v["delay"]), "n": int(v.get("n", 1)),
			"after": str(v.get("after", "")), "fake": bool(v.get("fake", false))})
	_stamp_rooms(area)
	_bfs(rooms[start_room].get_center())
	_mark_walls()


func _rect(r: Array) -> Rect2i:
	return Rect2i(Vector2i(r[0], r[1]) + OFFSET, Vector2i(r[2], r[3]))


## every room and corridor, in the same order as `infos`
func zones() -> Array[Rect2i]:
	return rooms + halls


## the room this cell is in, -1 in a corridor or a wall
func room_at(c: Vector2i) -> int:
	for i in rooms.size():
		if rooms[i].has_point(c):
			return i
	return -1


## first room holding this item ("" tag / item = none), -1 if there is none
func room_with(key: String, value: String) -> int:
	for i in rooms.size():
		if str(infos[i].get(key, "")) == value:
			return i
	return -1


func stamp_of(id: String, room: int = -1) -> Dictionary:
	for s in stamps:
		if str(s["id"]) == id and (room < 0 or int(s["room"]) == room):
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
	return in_bounds(x, y) and _walls[y * W + x] != 0


func _mark_walls() -> void:
	_walls.resize(W * H)
	_walls.fill(0)
	for y in H:
		for x in W:
			if grid[y * W + x] == VOID:
				continue
			for dy in range(maxi(0, y - 1), mini(H, y + 2)):
				for dx in range(maxi(0, x - 1), mini(W, x + 2)):
					if grid[dy * W + dx] == VOID:
						_walls[dy * W + dx] = 1


## which zones can be walked to from the station while the doors in `shut` (their rects) stay shut
func reachable_zones(shut: Array[Rect2i]) -> Array[bool]:
	_bfs(rooms[start_room].get_center(), shut)
	var out: Array[bool] = []
	for r in zones():
		var hit := false
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if dist[idx(x, y)] >= 0:
					hit = true
		out.append(hit)
	return out


# ------------------------------------------------------------------ steps
## the layouts: boss arena, vault and merchant by themselves, the others as each room asks
func _stamp_rooms(area: String) -> void:
	for i in rooms.size():
		var info := infos[i]
		var list: Array = info.get("stamps", []).duplicate()
		if i == boss_room:
			list.append("arena")
		elif str(info.get("tag", "")) == "vault":
			list.append("vault")
		elif str(info.get("item", "")) == "merchant":
			list.append("merchant")
		for s in list:
			var id := str(s[0]) if s is Array else str(s)
			var t := RoomTemplates.layout(id, area)
			var size := RoomTemplates.size_of(t)
			var at := (rooms[i].size - size) / 2
			if s is Array:
				at = Vector2i(s[1], s[2])
			_stamp(id, i, rooms[i].position + at, t["rows"])


## a stamp whose pillars would cut part of the map off keeps its props but not its pillars
func _stamp(id: String, room: int, origin: Vector2i, rows: Array) -> void:
	var carved: Array[Vector2i] = []
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			var c := origin + Vector2i(x, y)
			if row[x] == "#" and grid[idx(c.x, c.y)] != VOID:
				carved.append(c)
				grid[idx(c.x, c.y)] = VOID
	if not _all_connected():
		for c in carved:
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


func _bfs(from: Vector2i, shut: Array[Rect2i] = []) -> void:
	dist.resize(W * H)
	dist.fill(-1)
	for r in shut:  # -2: a shut door
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				dist[idx(x, y)] = -2
	var queue := PackedInt32Array([idx(from.x, from.y)])  # no floor on the map's edge: no neighbour out of it
	dist[queue[0]] = 0
	var head := 0
	while head < queue.size():
		var p := queue[head]
		head += 1
		var d := dist[p] + 1
		for q: int in [p + 1, p - 1, p + W, p - W]:
			if dist[q] == -1 and grid[q] != VOID:
				dist[q] = d
				queue.append(q)
