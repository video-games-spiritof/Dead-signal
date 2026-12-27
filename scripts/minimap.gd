class_name Minimap
extends Control
## Round minimap (top-left). Reveals the facility around the player as it's explored.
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


## has this machine's player explored the spot? (the relic only shows up once found)
func explored_at(pos: Vector2) -> bool:
	var c := Vector2i((pos / World.TILE).floor())
	return world.gen.in_bounds(c.x, c.y) and _explored[world.gen.idx(c.x, c.y)] == 1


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
	# world position -> minimap position, or null when outside the circle (pinned: clamped to the rim)
	var xf := func(pos: Vector2, pinned: bool) -> Variant:
		var m := _to_map(pos, origin, pinned)
		return m if pinned or m.distance_to(center) < SIZE / 2.0 - 1.0 else null
	_markers(self, xf, 1.0)
	draw_arc(center, SIZE / 2.0 - 1.0, 0.0, TAU, 48, Color(0.4, 0.85, 1.0, 0.7), 2.0)


## Full-screen map (M / Back): the whole explored area, fitted inside `rect` of canvas `c`.
func draw_full(c: CanvasItem, rect: Rect2) -> void:
	if world.player == null:
		return
	var k := minf(rect.size.x / MapGen.W, rect.size.y / MapGen.H)
	var map_size := Vector2(MapGen.W, MapGen.H) * k
	var top := rect.position + (rect.size - map_size) / 2.0
	c.draw_rect(Rect2(top - Vector2(4, 4), map_size + Vector2(8, 8)), Color(0.02, 0.035, 0.05, 0.92))
	c.draw_texture_rect(_tex, Rect2(top, map_size), false)
	c.draw_rect(Rect2(top - Vector2(4, 4), map_size + Vector2(8, 8)), Color(0.4, 0.85, 1.0, 0.7), false, 2.0)
	var xf := func(pos: Vector2, _pinned: bool) -> Variant:
		return top + pos / World.TILE * k
	_markers(c, xf, 1.6)


## Everything drawn on top of the map, through `xf` (position -> screen point or null).
func _markers(c: CanvasItem, xf: Callable, s: float) -> void:
	var p := world.player
	# occultist builds
	var marks := {"mirror": Color(0.75, 0.8, 1.0), "mine": Color(0.3, 1.0, 0.35),
		"turret": Color(1.0, 0.8, 0.35), "wolf": Color(0.4, 0.9, 1.0), "helper": Color(0.4, 0.9, 1.0)}
	for what in marks:
		var box := (2.0 if what in ["mine", "wolf", "helper"] else 3.0) * s
		for node in world.structure_list(what):
			var m: Variant = xf.call((node as Node2D).global_position, false)
			if m != null:
				c.draw_rect(Rect2(m - Vector2(box, box) / 2.0, Vector2(box, box)), marks[what])

	# monsters: only when seen, or revealed by a snare
	for e in world.enemies:
		if e.dead or not e.on_minimap():
			continue
		var m: Variant = xf.call(e.global_position, false)
		if m != null:
			c.draw_circle(m, (2.5 if e.heavy else 1.5) * s, Color(1.0, 0.2, 0.15))

	# snare pings: expanding rings
	for ping in world.pings:
		var k := float(ping["t"]) / 2.0
		var m: Variant = xf.call(ping["pos"], true)
		var col: Color = ping["color"]
		c.draw_arc(m, (2.0 + 8.0 * k) * s, 0.0, TAU, 16, Color(col, 1.0 - k), 1.5)
		c.draw_circle(m, 1.5 * s, Color(col, 1.0 - k))

	# subway station: always shown (cyan square)
	if world.station:
		var sm: Vector2 = xf.call(world.station.global_position, true)
		var h := 3.0 * s
		c.draw_rect(Rect2(sm - Vector2(h, h), Vector2(h, h) * 2.0), Color(0.3, 0.8, 1.0))
		c.draw_rect(Rect2(sm - Vector2(h, h), Vector2(h, h) * 2.0), Color.WHITE, false, 1.0)

	# terminals: always shown
	var blink := int(Time.get_ticks_msec() / 400.0) % 2 == 0
	for t in world.terminals:
		var m: Vector2 = xf.call(t.global_position, true)
		var col: Color = TERMINAL_COLORS[t.state]
		if t.state != Terminal.ONLINE and blink:
			col = col.lightened(0.3)
		var r := 4.0 * s
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r, 0),
			m + Vector2(0, r), m + Vector2(-r, 0)]), col)

	# the extraction pod: always shown, its circle once called
	var pod := world.extraction
	if pod and Game.all_online():
		var pm: Vector2 = xf.call(pod.global_position, true)
		var glow := Extraction.GREEN if pod.state != Extraction.COUNT or pod.held else Extraction.RED
		c.draw_circle(pm, 3.0 * s, glow.lightened(0.3) if blink else glow)
		c.draw_arc(pm, 5.0 * s, 0.0, TAU, 20, glow, 1.2)

	# relic: never pinned to the rim, and only once its spot has been explored (gold star, dim once taken)
	if world.relic and explored_at(world.relic.global_position):
		var rm: Variant = xf.call(world.relic.global_position, false)
		if rm != null:
			var rc := Relic.GLOW if not world.relic.taken() else Color(0.5, 0.45, 0.35)
			var rr := 3.0 * s
			var star := PackedVector2Array()
			for i in 8:
				star.append(rm + Vector2.from_angle(-PI / 2.0 + i * PI / 4.0) * (rr if i % 2 == 0 else rr * 0.4))
			c.draw_colored_polygon(star, rc)

	# the slot machine, once explored: a pink square with a gold rim
	if world.slots and not Game.has_slots and explored_at(world.slots.global_position):
		var sm: Variant = xf.call(world.slots.global_position, false)
		if sm != null:
			c.draw_rect(Rect2(sm - Vector2.ONE * 3.0 * s, Vector2.ONE * 6.0 * s), Color(1.0, 0.8, 0.35))
			c.draw_rect(Rect2(sm - Vector2.ONE * 2.0 * s, Vector2.ONE * 4.0 * s), Color(0.95, 0.3, 0.7))

	# the dispenser, once explored: a green cross (drugs) or an amber cartridge (ammo)
	if world.dispenser and explored_at(world.dispenser.global_position):
		var dm: Variant = xf.call(world.dispenser.global_position, false)
		if dm != null:
			var col: Color = Dispenser.GLOWS[world.dispenser.sells]
			if world.dispenser.sells == "ammo":
				c.draw_rect(Rect2(dm + Vector2(-1.5, -1) * s, Vector2(3, 4) * s), col)
				c.draw_colored_polygon(PackedVector2Array([dm + Vector2(-1.5, -1.4) * s, dm + Vector2(0, -4) * s, dm + Vector2(1.5, -1.4) * s]), col)
			else:
				for arm: Vector2 in [Vector2(6, 2), Vector2(2, 6)]:
					c.draw_rect(Rect2(dm - arm * s / 2.0, arm * s), col)
	if world.memorial and explored_at(world.memorial.global_position):  # a golden headstone
		var gm: Variant = xf.call(world.memorial.global_position, false)
		if gm != null:
			c.draw_rect(Rect2(gm - Vector2(2, 3) * s, Vector2(4, 6) * s), Memorial.GLOW)
	for id in world._drop_nodes:
		var dn: Variant = xf.call(world._drop_nodes[id].global_position, false)
		if dn != null:
			c.draw_circle(dn, 1.5 * s, DroppedItem.tint(world._drop_nodes[id].kind))

	# the merchant, once explored: a red coin with a gold rim (dim once you've dealt with him)
	if world.merchant and explored_at(world.merchant.global_position):
		var mm: Variant = xf.call(world.merchant.global_position, false)
		if mm != null:
			var k := 0.45 if Game.dealt_in(Net.my_id, world.area) else 1.0
			c.draw_circle(mm, 3.0 * s, Color(k, 0.8 * k, 0.35 * k))
			c.draw_circle(mm, 2.0 * s, Color(0.75 * k, 0.1 * k, 0.15 * k))

	# locked doors, once explored: a bar in the lock's colour
	for ld in world.locked_doors:
		if not ld.is_open() and explored_at(ld.global_position):
			var lm: Variant = xf.call(ld.global_position, false)
			if lm != null:
				var bar := Vector2(6, 2.5) if ld.size.x >= ld.size.y else Vector2(2.5, 6)
				c.draw_rect(Rect2(lm - bar * s / 2.0, bar * s), LockedDoor.COLORS[ld.key])
	# lockers, once explored: a dot while it hasn't been searched, gold if something was left in it
	for st in world.stashes.list:
		var spot := (st["rect"] as Rect2).get_center()
		var seen := world.stashes.searched(st["id"])
		if explored_at(spot) and not (seen and world.stashes.contents(st["id"]).is_empty()):
			var at: Variant = xf.call(spot, false)
			if at != null:
				c.draw_rect(Rect2(at - Vector2.ONE * s, Vector2.ONE * 2.0 * s), DroppedItem.COLORS["key"] if seen else Color(0.45, 0.9, 0.8))

	# the vault door, once explored: a purple bar, lit once it's open
	var vd := world.vault_door
	if vd and explored_at(vd.global_position):
		var vm: Variant = xf.call(vd.global_position, false)
		if vm != null:
			var vc := Color(0.75, 0.45, 1.0) if vd.is_open() else Color(0.5, 0.3, 0.7)
			c.draw_rect(Rect2(vm - Vector2(3.5, 1.5) * s, Vector2(7, 3) * s), vc)

	# teammates: light blue dots
	for q in world.players:
		if q == p or not is_instance_valid(q) or q.dead:
			continue
		c.draw_circle(xf.call(q.global_position, true), 2.0 * s, Color(0.6, 0.85, 1.0))

	# player arrow
	var pc: Vector2 = xf.call(p.global_position, true)
	var a := p.aim
	var side := Vector2(-a.y, a.x)
	c.draw_colored_polygon(PackedVector2Array([pc + a * 5.0 * s, pc + (-a * 3.0 + side * 3.0) * s,
		pc + (-a * 3.0 - side * 3.0) * s]), Color(0.35, 0.65, 1.0))
