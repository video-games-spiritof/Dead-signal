class_name Minimap
extends Control
## Round minimap (top-left). Reveals the ship around the player as it's explored.
## Shows the computer and the subway station (both clamped to the rim when far away), the occultist's builds
## (snares = small green boxes), pings, the player (blue arrow) and monsters (red dots)
## only while you can see them or after a snare caught them / they destroyed one.

const SIZE := 84.0
const SCALE := 2.0  ## pixels per tile
const REVEAL := 9  ## tiles revealed around the player

const TERMINAL_COLORS := [Color(1.0, 0.25, 0.2), Color(1.0, 0.7, 0.2), Color(0.35, 0.9, 1.0)]

var world: World
var _img: Image
var _tex: ImageTexture
var _explored := PackedByteArray()
var _last_cell := Vector2i(-999, -999)


func _ready() -> void:
	size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img = Image.create(MapGen.W, MapGen.H, false, Image.FORMAT_RGBA8)
	_img.fill(Color(0, 0, 0, 0))
	_explored.resize(MapGen.W * MapGen.H)
	_explored.fill(0)
	_tex = ImageTexture.create_from_image(_img)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/circle_mask.gdshader")
	mat.set_shader_parameter("center", Vector2(SIZE, SIZE) / 2.0)
	mat.set_shader_parameter("radius", SIZE / 2.0)
	material = mat


func _process(_delta: float) -> void:
	var p := world.player
	if p == null:
		return
	var c := Vector2i((p.global_position / World.TILE).floor())
	if c != _last_cell:
		_last_cell = c
		_reveal(c)
	queue_redraw()


func _reveal(c: Vector2i) -> void:
	var changed := false
	for y in range(c.y - REVEAL, c.y + REVEAL + 1):
		for x in range(c.x - REVEAL, c.x + REVEAL + 1):
			if not world.gen.in_bounds(x, y):
				continue
			if (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) > REVEAL * REVEAL:
				continue
			var i := world.gen.idx(x, y)
			if _explored[i] == 1:
				continue
			_explored[i] = 1
			var col := _cell_color(x, y)
			if col.a > 0.0:
				_img.set_pixel(x, y, col)
				changed = true
	if changed:
		_tex.update(_img)


func _cell_color(x: int, y: int) -> Color:
	match world.gen.cell(x, y):
		MapGen.ROOM:
			return Color(0.3, 0.33, 0.38)
		MapGen.CORR:
			return Color(0.22, 0.24, 0.28)
	if world.gen.is_wall(x, y):
		return Color(0.62, 0.66, 0.72)
	return Color(0, 0, 0, 0)


## world position -> minimap position (optionally clamped inside the rim)
func _to_map(pos: Vector2, origin_tile: Vector2, clamp_to_rim: bool) -> Vector2:
	var center := Vector2(SIZE, SIZE) / 2.0
	var v := (pos / World.TILE - origin_tile) * SCALE
	if clamp_to_rim and v.length() > SIZE / 2.0 - 5.0:
		v = v.normalized() * (SIZE / 2.0 - 5.0)
	return center + v


func _draw() -> void:
	var center := Vector2(SIZE, SIZE) / 2.0
	draw_circle(center, SIZE / 2.0, Color(0.02, 0.035, 0.05, 0.85))
	var p := world.player
	if p == null:
		return
	var origin := p.global_position / World.TILE
	var half := SIZE / 2.0 / SCALE
	draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)),
		Rect2(origin - Vector2(half, half), Vector2(half, half) * 2.0))

	# occultist builds
	var marks := {"mirror": Color(0.75, 0.8, 1.0), "fountain": Color(0.4, 1.0, 0.85),
		"shrine": Color(0.8, 0.5, 1.0), "trap": Color(0.3, 1.0, 0.35)}
	for what in marks:
		var box := 2.0 if what == "trap" else 3.0
		for node in world.structure_list(what):
			var n := node as Node2D
			var m := _to_map(n.global_position, origin, false)
			if m.distance_to(center) < SIZE / 2.0:
				draw_rect(Rect2(m - Vector2(box, box) / 2.0, Vector2(box, box)), marks[what])

	# monsters: only when seen, or revealed by a snare
	for e in world.enemies:
		if e.dead or not e.on_minimap():
			continue
		var m := _to_map(e.global_position, origin, false)
		if m.distance_to(center) < SIZE / 2.0 - 1.0:
			draw_circle(m, 2.5 if e.heavy else 1.5, Color(1.0, 0.2, 0.15))

	# snare pings: expanding rings
	for ping in world.pings:
		var k := float(ping["t"]) / 2.0
		var m := _to_map(ping["pos"], origin, true)
		var col: Color = ping["color"]
		draw_arc(m, 2.0 + 8.0 * k, 0.0, TAU, 16, Color(col, 1.0 - k), 1.5)
		draw_circle(m, 1.5, Color(col, 1.0 - k))

	# subway station: always shown (cyan square), pinned to the rim
	if world.station:
		var sm := _to_map(world.station.global_position, origin, true)
		draw_rect(Rect2(sm - Vector2(3, 3), Vector2(6, 6)), Color(0.3, 0.8, 1.0))
		draw_rect(Rect2(sm - Vector2(3, 3), Vector2(6, 6)), Color.WHITE, false, 1.0)

	# terminals: always shown, pinned to the rim when out of range
	var blink := int(Time.get_ticks_msec() / 400.0) % 2 == 0
	for t in world.terminals:
		var m := _to_map(t.global_position, origin, true)
		var col: Color = TERMINAL_COLORS[t.state]
		if t.state != Terminal.ONLINE and blink:
			col = col.lightened(0.3)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -4), m + Vector2(4, 0),
			m + Vector2(0, 4), m + Vector2(-4, 0)]), col)

	# teammates: light blue dots
	for q in world.players:
		if q == p or not is_instance_valid(q) or q.dead:
			continue
		var qm := _to_map(q.global_position, origin, true)
		draw_circle(qm, 2.0, Color(0.6, 0.85, 1.0))

	# player arrow
	var a := p.aim
	var side := Vector2(-a.y, a.x)
	draw_colored_polygon(PackedVector2Array([center + a * 5.0, center - a * 3.0 + side * 3.0,
		center - a * 3.0 - side * 3.0]), Color(0.35, 0.65, 1.0))

	draw_arc(center, SIZE / 2.0 - 1.0, 0.0, TAU, 48, Color(0.4, 0.85, 1.0, 0.7), 2.0)
