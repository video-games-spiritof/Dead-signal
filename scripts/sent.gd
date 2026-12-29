class_name Sent
extends RefCounted
## Host: what one friend already knows of the area he looks at, so that his snapshots only hold what changed.
## Snapshots can get lost: a change is told REPEAT times, and everything is told again every REFRESH snapshots.
## Forgotten when he looks at another area (he then gets a full dump, World.build_dump).

const REPEAT := 3
const REFRESH := 40  ## 2 s
const NEAR := 480.0  ## px around his eyes: nothing beyond can be on his screen...
const FAR_EVERY := 8  ## ...so what moves there is only told once every so many snapshots
const ROW := 10  ## bytes for a monster

var area := ""
var tick := 0
var _rows: Dictionary = {}  ## record -> [its values, how many more times each is told]
var _codes: Dictionary = {}  ## monster's net_id -> where he was last told it is, and how it looks (code)
var _left: Dictionary = {}  ## net_id -> how many more times


## how many times a change is told: the first snapshot can't get lost (Net._h_snap_first)
func _times() -> int:
	return 1 if tick == 1 else REPEAT


## [which values, their new values], or [] if nothing changed. `record`: a player, or 0 for the rest of the area
func changes(record: int, now: Array) -> Array:
	var row: Array = _rows.get(record, [])
	if row.is_empty():
		var left := PackedByteArray()
		left.resize(now.size())
		left.fill(_times())
		row = [now.duplicate(true), left]
		_rows[record] = row
	var all := (tick + record) % REFRESH == 0
	var which := PackedByteArray()
	var values := []
	for i in now.size():
		if now[i] != row[0][i]:
			row[0][i] = now[i].duplicate(true) if now[i] is Array or now[i] is Dictionary else now[i]
			row[1][i] = _times()
		if row[1][i] > 0 or all:
			row[1][i] = maxi(0, row[1][i] - 1)
			which.append(i)
			values.append(now[i])
	return [which, values] if not which.is_empty() else []


## players who left: if they come back, everything about them is told again
func keep(records: Array) -> void:
	for id: int in _rows.keys():
		if id != 0 and not id in records:
			_rows.erase(id)


## a monster in 64 bits: x and y to 1/16 px, picture, tint
static func code(e: Enemy) -> int:
	var c := e.sprite.modulate
	return clampi(roundi(e.position.x * 16.0), 0, 65535) | clampi(roundi(e.position.y * 16.0), 0, 65535) << 16 \
		| clampi(e.sprite.frame, 0, 255) << 32 | _tone(c.r) << 40 | _tone(c.g) << 48 | _tone(c.b) << 56


static func _tone(v: float) -> int:
	return clampi(roundi(v * 80.0), 0, 255)


## the monsters that moved or look different, for eyes at `eye`: ROW bytes each. `codes`: net_id -> code
func monsters(codes: Dictionary, where: Dictionary, eye: Vector2) -> PackedByteArray:
	var out := PackedByteArray()
	for id: int in codes:
		var now: int = codes[id]
		var all := (tick + id) % REFRESH == 0
		if _codes.get(id) != now and ((where[id] as Vector2).distance_squared_to(eye) < NEAR * NEAR or (tick + id) % FAR_EVERY == 0):
			_codes[id] = now
			_left[id] = _times()
		var left: int = _left.get(id, 0)
		if left <= 0 and not all:
			continue
		_left[id] = maxi(0, left - 1)
		var at := out.size()
		out.resize(at + ROW)
		out.encode_u16(at, id & 0xFFFF)
		out.encode_s64(at + 2, _codes.get(id, now))
	if _codes.size() > codes.size() + 50:  # the dead
		for id in _codes.keys():
			if not codes.has(id):
				_codes.erase(id)
				_left.erase(id)
	return out
