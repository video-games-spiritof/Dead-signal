class_name View3D
extends Node3D
## The picture. World is a flat simulation (px on a floor plan, 16 px = 1 tile) that draws nothing;
## this draws it in low-poly while the area is on screen: its floors, walls and furniture merged into a
## few big meshes, and one Actor / Hero3D / small mesh for each thing that moves. It never changes
## anything in the game, so hosts, friends and solo all go through the same code.

const S := 1.0 / 16.0
const PITCH := 47.0  ## degrees, how steeply the camera looks down
const DIST := 15.5
const CHUNK := 14
const WALL_H := 3.2  ## well above a survivor's head (1.8)
const DOOR_H := 1.9  ## doors across a north-south way: the camera looks over them
const FAR := 21.0  ## tiles: nothing further is drawn

## floor tile (World.tiles) -> [look, colour]
const FLOORS := {
	0: ["plate", Color(.20, .22, .26)],
	11: ["checker", Color(.27, .10, .09)],
	12: ["slab", Color(.17, .18, .21)], 13: ["tile", Color(.46, .50, .50)], 14: ["platform", Color(.23, .25, .29)],
	15: ["dirt", Color(.24, .20, .15)], 16: ["resin", Color(.13, .155, .27)], 17: ["cracked", Color(.335, .325, .275)],
	18: ["slab", Color(.205, .197, .225)],
	22: ["rails", Color(.115, .11, .11)], 23: ["dirt", Color(.115, .125, .085)],
	24: ["road", Color(.155, .14, .12)], 25: ["paving", Color(.31, .27, .21)], 26: ["dash_h", Color(.155, .14, .12)],
	27: ["dash_v", Color(.155, .14, .12)], 28: ["crossing", Color(.155, .14, .12)], 29: ["pad", Color(.27, .25, .215)], 30: ["tile", Color(.70, .72, .72)], 31: ["planks", Color(.21, .135, .075)],
}
## what each look is made of
const FLOOR_OF := {"plate": Bake.PAINT, "checker": Bake.GLAZE, "slab": Bake.STONE, "tile": Bake.GLAZE, "platform": Bake.STONE,
	"dirt": Bake.EARTH, "resin": Bake.PAINT, "cracked": Bake.GLAZE, "rails": Bake.EARTH,
	"road": Bake.ASPHALT, "paving": Bake.STONE, "dash_h": Bake.ASPHALT, "dash_v": Bake.ASPHALT, "crossing": Bake.ASPHALT, "pad": Bake.STONE, "planks": Bake.WOOD}
## what is made of something else than its colours suggest (Bake.guess): Prop.what -> material
const PROP_OF := {"pillar": Bake.STONE, "sarcophagus": Bake.STONE, "tomb": Bake.STONE, "grave": Bake.EARTH, "open_grave": Bake.EARTH, "mausoleum": Bake.STONE, "fountain": Bake.STONE,
	"barrier": Bake.STONE, "pew": Bake.WOOD, "dead_tree": Bake.WOOD, "palm": Bake.WOOD, "rug": Bake.CLOTH, "candles": Bake.GLAZE, "bus": Bake.PAINT, "car": Bake.PAINT,
	"rust_drum": Bake.STEEL, "crate": Bake.PAINT, "dumpster": Bake.PAINT}
## area -> wall colour, trim colour, look
const WALLS := {
	"dormitory": [Color(.17, .19, .23), Color(.30, .32, .36), "pipes"], "laboratory": [Color(.36, .41, .41), Color(.18, .42, .30), "tiles"],
	"prison": [Color(.18, .20, .25), Color(.12, .13, .16), "blocks"], "cantina": [Color(.27, .21, .17), Color(.42, .28, .14), "boards"],
	"junkyard": [Color(.32, .19, .11), Color(.20, .16, .13), "sheet"], "bridge": [Color(.13, .15, .25), Color(.32, .18, .46), "resin"],
	"asylum": [Color(.345, .335, .275), Color(.125, .10, .08), "ward"], "crypt": [Color(.185, .178, .222), Color(.27, .255, .32), "gothic"],
	"city": [Color(.37, .32, .25), Color(.23, .19, .15), "plaster"],  # indoors
}
const FACADES: Array[Color] = [Color(.44, .33, .21), Color(.48, .40, .28), Color(.40, .27, .17), Color(.43, .38, .30), Color(.50, .37, .22), Color(.36, .29, .21)]
const ROOF := Color(.17, .138, .10)
## the desert is taking the city back
const SAND := Color(.50, .41, .285)
const DUST := Color(.30, .255, .195)  ## a thin layer of it
const QUARTER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
const GRAINS := 40  ## blown by the wind, at once

var world: World
var fx: Fx3D
var cam: Camera3D
var solid := PackedByteArray()  ## not 0: a wall or a shut door
var _walls := PackedByteArray()  ## the same without the doors
var _sight: Sight
var _shade: ImageTexture  ## where walls and furniture stand (Bake.set_shade)
var _actors: Dictionary = {}  ## node -> Actor or Hero3D
var _things: Dictionary = {}  ## node -> Node3D (doors, computer, keys...)
var _cap: MeshInstance3D = null  ## the vault's, until it's open
var _tubes: Array = []  ## [Flicker, the lit part of its neon]
var _lamps: Array = []  ## [Lamp, OmniLight3D, height, what it belongs to]
var _look := Vector2.INF
var _env: Environment
var _wind := FastNoiseLite.new()  ## the city: where the sand lies
var _drifts: Dictionary = {}  ## _sand_at, kept while the area is built
var _grains: Array = []  ## [where, time left, speed]
var _sun: DirectionalLight3D
var _lights := -1.0  ## the area's lights: 0 out .. 1 on (-1: not looked at yet)
var _doors_key := ""
var _vent_nodes: Array = []  ## per vent: its cover (or null)
var _rattle: Dictionary = {}
var _bursts: Array = []  ## [where (tiles), seconds left]: hounds born there are jumping out
var _overlay: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _chunks: Dictionary = {}
var _tops := PackedVector2Array()  ## _wall_top of every cell
var _solids: Dictionary = {}
var _shades: Dictionary = {}
var _cover: CanvasLayer
var _built := false
var _step := 0  ## how far build_step() got
static var _warmed := false
static var _jobs: Array[Callable] = []  ## models still to prepare (warm_step)
static var _jobs_n := 0
var _count: Label  ## frames a second (options, or F3)
var _worst := 0.0
var _worst_t := 0.0
var _last := 0


func _ready() -> void:
	process_priority = 100  # after everything it draws
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _built:
		return
	while not build_step():  # what the subway ride didn't have the time to do, if anything
		pass
	_built = true
	_air()
	add_child(_sight)
	Bake.set_sight(_sight.get_texture(), Vector2(MapGen.W, MapGen.H))
	Bake.set_shade(_shade, false, RoomLayouts.GRIME.get(world.area, 1.0))
	fx = Fx3D.new()
	fx.view = self
	fx.world = world
	add_child(fx)
	cam = Camera3D.new()
	cam.fov = 38
	cam.far = 60
	add_child(cam)
	cam.make_current()
	for n in world.entities.get_children() + world.decals.get_children():
		_adopt(n)
	world.entities.child_entered_tree.connect(_adopt_later)
	world.decals.child_entered_tree.connect(_adopt_later)
	for n in world.get_children():
		if n is Lamp:
			_lamp(n, 1.8 if not (n is Flicker and n.tube != Vector2.INF) else 2.6, null)
	_follow(1.0)
	_warm_up()


func _enter_tree() -> void:
	if _built:  # back on screen: this area's map of what's seen is the one to use again
		Bake.set_sight(_sight.get_texture(), Vector2(MapGen.W, MapGen.H))
		Bake.set_shade(_shade, false, RoomLayouts.GRIME.get(world.area, 1.0))
		cam.make_current()
		_sight.redraw()
		_look = Vector2.INF


func _air() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.55, .62, .75)
	env.ambient_light_energy = .018
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	var we := WorldEnvironment.new()
	we.environment = env
	_env = env
	add_child(we)
	var sun := DirectionalLight3D.new()  # a hint of light so that shapes read
	sun.rotation_degrees = Vector3(-60, 35, 0)
	sun.light_color = Color(.65, .74, .9)
	sun.light_energy = .018
	add_child(sun)
	_sun = sun
	if world.area == "asylum":  # old photographs
		env.ambient_light_color = Color(.66, .66, .58)
		sun.light_color = Color(.92, .88, .74)
	if world.area == "city":  # through the dust
		env.ambient_light_color = Color(.72, .67, .60)
		sun.light_color = Color(.95, .85, .70)
	var layer := CanvasLayer.new()  # vignette, grain, red pulse when hurt
	layer.layer = 1
	add_child(layer)
	var night := ColorRect.new()  # takes a little light away everywhere, so that dark corners are really black
	night.color = Color(.02, .02, .02) if world.area != "asylum" else Color(.02, .026, .055)
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night.material = CanvasItemMaterial.new()
	(night.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_SUB
	layer.add_child(night)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay = ShaderMaterial.new()
	_overlay.shader = preload("res://shaders/overlay.gdshader")
	r.material = _overlay
	layer.add_child(r)
	_count = Label.new()
	_count.position = Vector2(34, 344)
	_count.add_theme_font_size_override("font_size", 9)
	_count.modulate = Color(1, 1, 1, .6)
	layer.add_child(_count)


# ------------------------------------------------------------------ the facility
static func _bake(from: Dictionary, x: float, z: float, ground: bool) -> Bake:
	var c := Vector2i(int(x) / CHUNK, int(z) / CHUNK)
	if not from.has(c):
		from[c] = Bake.new()
		(from[c] as Bake).ground = ground
	return from[c]


## Builds the floors, walls and furniture, a bit more at each call: true once there's nothing left. The subway
## ride calls it before the area is shown (Game.prepare_area); otherwise _ready does it all.
func build_step() -> bool:
	var rows := MapGen.H
	if _step == 0:
		_rng.seed = hash(world.area)
		_wind.seed = 4
		_wind.frequency = .045
		_wind.fractal_octaves = 3
		_sight = Sight.new()
		_sight.setup()
		_refresh_solid()
	if _step < rows:
		for y in range(_step, mini(_step + 2, rows)):
			_build_row(y)
		_step += 2
		if _step >= rows:
			_step = rows
			_build_things()
		return false
	for from: Dictionary in [_chunks, _solids, _shades]:
		if from.is_empty():
			continue
		var c: Vector2i = from.keys()[0]
		var n := (from[c] as Bake).node(self)
		from.erase(c)
		if is_same(from, _chunks):  # (not ==: two empty dictionaries are equal)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif is_same(from, _shades):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		return false
	_drifts.clear()
	return true


func _build_row(y: int) -> void:
	for x in MapGen.W:
		var t := world.tiles[y * MapGen.W + x]
		if t == World.T_WALL:
			_wall(x, y)
		elif t < 0:
			if world.area == "city":
				_roof(x, y)
		else:
			_floor(_bake(_chunks, x, y, true), x, y, t)
			if world.area == "city":
				_sand(_bake(_chunks, x, y, true), x, y)
	# what stops the light: the walls at their full height, whatever the camera is shown
	var from := -1
	for x in MapGen.W + 1:
		var wall := x < MapGen.W and world.tiles[y * MapGen.W + x] == World.T_WALL
		if from >= 0 and (not wall or x % CHUNK == 0):
			_bake(_shades, from, y, false).box(Vector3(x - from - .08, WALL_H, .92), Color.WHITE, Vector3((from + x) / 2.0, WALL_H / 2, y + .5))
			from = -1
		if wall and from < 0:
			from = x


## A small map of what stands on the floor, blurred: the ground is darker around it
func _build_shade() -> void:
	const PX := 8
	var img := Image.create_from_data(MapGen.W, MapGen.H, false, Image.FORMAT_R8, _walls)
	img.resize(MapGen.W * PX, MapGen.H * PX, Image.INTERPOLATE_NEAREST)
	for n in world.entities.get_children():
		if n is Prop and (n as Prop).size != Vector2.ZERO:
			var at := Rect2((n.position - n.size / 2.0) * S * PX, n.size * S * PX)
			img.fill_rect(Rect2i(at.position.round(), at.size.round()), Color(.85, 0, 0))
	for e in world.enemies:  # a crate that isn't one must not be told apart by its shadow
		if e.get_script() == preload("res://scripts/mimic.gd"):
			img.fill_rect(Rect2i(Vector2i((e.position * S * PX).round()) - Vector2i(5, 3), Vector2i(10, 6)), Color(.85, 0, 0))
	img.resize(MapGen.W * 2, MapGen.H * 2, Image.INTERPOLATE_LANCZOS)
	_shade = ImageTexture.create_from_image(img)


func _build_things() -> void:
	_build_shade()
	var gen := world.gen
	for n in world.entities.get_children():
		if n is Prop and n.what == "poster":
			_put(Props3D.poster(), Fx3D.flat(n.global_position, 1.10) + Vector3(0, 0, -.34))
			continue
		if n is Prop:
			var p := (n as Prop).position * S
			var ground := _bake(_chunks, p.x, p.y, true)
			var h := _wall_top(floori(p.x), floori(p.y)).y
			ground.top = h if h > 0.0 else INF
			var chunk := _bake(_solids, p.x, p.y, false)
			var from := chunk.size()
			chunk.stuff = PROP_OF.get(n.what, -1)
			ground.stuff = chunk.stuff
			Props3D.add(chunk, ground, n)
			chunk.stuff = -1
			ground.stuff = -1
			ground.top = INF
			if world.is_street(Vector2i(p.floor())) and n.what != "corpse":
				if n.what != "army_truck" and not (n.what == "car" and n.placed):  # they came later
					chunk.dust(from, SAND)
				if n.size != Vector2.ZERO and n.what not in ["fountain", "swing", "roundabout", "spring_horse", "slide", "sandbags", "army_truck"]:  # it piles up around everything
					var s: Vector2 = n.size * S
					chunk.ball(1.0, SAND.darkened(.06), Vector3(p.x + .12, -.03, p.y + .06), Vector3(s.x * .56 + .22, .17, s.y * .56 + .26), 9)
	var st := gen.rooms[gen.start_room]
	for side in [-1, 1]:  # the track goes on into the tunnel
		var x := st.position.x if side < 0 else st.end.x
		if gen.is_wall(x - 1 if side < 0 else x, st.position.y):
			Props3D.tunnel(_bake(_solids, x, st.position.y, false), Vector3(x, 0, st.position.y + .44), side)
	for i in world.vents.size():
		var v := world.vents[i]
		_vent_nodes.append(null)
		if v.is_empty():
			continue
		var at := Vector3(v["wall"].x + .5, 0, v["wall"].y + .5)
		var a := atan2(v["out"].x, v["out"].y)
		_put(Props3D.vent_hole(), at).rotation.y = a
		if not v.get("open", false):
			var n := _put(Props3D.vent_cover(true), at)
			n.rotation.y = a
			_vent_nodes[i] = n


func _put(m: Mesh, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	(parent if parent else self).add_child(n)
	return n


func _floor(b: Bake, x: int, y: int, t: int) -> void:
	var look: String = FLOORS[t][0]
	var c: Color = (FLOORS[t][1] as Color).lightened(snappedf(_rng.randf_range(0, .09), .03))
	if look in ["plate", "platform"]:  # one colour (just enough apart for each to have its own scratches)
		c = (FLOORS[0][1] as Color).lightened(.04 + _rng.randf() * .012)
	elif look in ["checker", "tile", "slab", "resin", "cracked"]:
		c = (FLOORS[t][1] as Color).lightened(.04 + _rng.randf() * .012)
	var low := -snappedf(_rng.randf() * .03, .01)
	b.stuff = FLOOR_OF[look if look != "platform" else "plate"]
	if look in ["dirt", "rails"]:
		c = FLOORS[t][1]  # all of one piece
	b.seamless = true
	b.quad(x, y, x + 1, y + 1, -.04, c.darkened(.62))
	b.seamless = look in ["planks", "road", "dash_h", "dash_v", "crossing", "dirt", "rails"]
	_floor_top(b, x, y, t, look, c, low)
	b.seamless = false
	b.stuff = -1


func _floor_top(b: Bake, x: int, y: int, t: int, look: String, c: Color, low: float) -> void:
	match look:
		"road", "dash_h", "dash_v", "crossing", "pad", "paving":
			if look == "paving":
				for i in 2:
					b.quad(x + i * .5 + .012, y + .012, x + i * .5 + .488, y + .988, 0, c.darkened(_rng.randf() * .12))
			elif look == "pad":
				b.quad(x + (.012 if x % 4 == 0 else 0.0), y + (.012 if y % 4 == 0 else 0.0), x + 1, y + 1, 0, (FLOORS[t][1] as Color).lightened(.02 * ((x / 4 + y / 4) % 2)))
			else:
				b.quad(x, y, x + 1, y + 1, 0, (FLOORS[t][1] as Color).lightened(.02 * ((x / 5 + y / 5) % 2)))
				var paint := Color(.52, .50, .42)
				if look == "dash_h":
					b.quad(x, y + .45, x + 1, y + .55, .006, paint)
				elif look == "dash_v":
					b.quad(x + .45, y, x + .55, y + 1, .006, paint)
				elif look == "crossing" and (x + y) % 2 == 0:
					b.quad(x + .15, y + .15, x + .85, y + .85, .006, paint.darkened(.25))
				if _rng.randf() < .05:
					b.box(Vector3(.7, .006, .03), c.darkened(.6), Vector3(x + .5, .004, y + .5), Vector3(0, _rng.randf() * 180, 0))
			return
		"dirt":
			b.quad(x, y, x + 1, y + 1, 0, c)
			if _rng.randf() < .4:
				b.stuff = Bake.STONE
				b.ball(_rng.randf_range(.04, .08), c.lightened(.12), Vector3(x + _rng.randf(), 0, y + _rng.randf()), Vector3(1.2, .6, 1), 5)
				b.stuff = Bake.EARTH
			return
		"rails":
			Props3D.rails(b, Vector3(x, 0, y + .44), 1.0, _rng)
			return
		"checker":
			var d := Color(.055, .05, .055)
			for i in 4:
				var h := i % 2
				var v := i / 2
				b.quad(x + h * .5 + .008, y + v * .5 + .008, x + h * .5 + .492, y + v * .5 + .492, low * .3, c if (h + v) % 2 == 0 else d)
			return
		"tile", "cracked":
			for i in 4:
				var h := i % 2
				var v := i / 2
				var k := c.darkened(_rng.randf() * .10)
				b.quad(x + h * .5 + .012, y + v * .5 + .012, x + h * .5 + .488, y + v * .5 + .488, low * .4, k)
			if look == "cracked" and _rng.randf() < .03:
				b.box(Vector3(.6, .006, .02), c.darkened(.7), Vector3(x + .5, .004, y + .5), Vector3(0, _rng.randf() * 180, 0))
			return
		"planks":
			for i in 3:
				var board := c.darkened((hash(Vector2i(x / 3, y * 3 + i)) % 5) * .032)
				b.quad(x + (.012 if (x + i + y) % 3 == 0 else 0.0), y + i / 3.0 + .010, x + 1, y + (i + 1) / 3.0 - .010, low * .3, board)
			return
		"slab":
			if (x + y * 2) % 3 == 0:
				b.quad(x + .015, y + .015, x + .985, y + .49, low, c)
				b.quad(x + .015, y + .51, x + .985, y + .985, low * .5, c)
			else:
				b.quad(x + .015, y + .015, x + .985, y + .985, low, c)
			return
	if Vector2i(x, y) in world.grates:
		return  # Props3D's "vent"
	b.quad(x + .015, y + .015, x + .985, y + .985, low, c)
	if look in ["plate", "resin", "platform"] and (x + y) % 2 == 0:  # screwed down
		b.stuff = Bake.STEEL
		for q in [Vector2(.09, .09), Vector2(.91, .09), Vector2(.09, .91), Vector2(.91, .91)]:
			b.quad(x + q.x - .024, y + q.y - .024, x + q.x + .024, y + q.y + .024, low + .004, c.lightened(.25))
	match look:
		"platform":
			if y == world.gen.rooms[world.gen.start_room].position.y + 1:
				b.quad(x, y + .06, x + 1, y + .2, .006, Color(.72, .55, .14))
		"resin":
			if _rng.randf() < .02:
				b.stuff = Bake.RESIN
				b.ball(_rng.randf_range(.12, .34), Color(.26, .13, .36), Vector3(x + _rng.randf(), -.03, y + _rng.randf()), Vector3(1, .3, 1), 7)


## How high a wall stands at its back and at its front (zero = none here): full height, unless it would hide the
## floor behind it from the camera. Its top then follows the camera's slope, so the one in front of a room is only a
## low edge. What stands in the middle of a room comes up to the chest.
func _wall_top(x: int, y: int) -> Vector2:
	if x < 0 or y < 0 or x >= MapGen.W or y >= MapGen.H:
		return Vector2.ZERO
	if _tops.is_empty():
		_tops.resize(MapGen.W * MapGen.H)
		for v in MapGen.H:
			for u in MapGen.W:
				_tops[v * MapGen.W + u] = _slope(u, v)
			var from := 0
			for u in MapGen.W + 1:  # a room's back wall has one height all along: its lowest
				if u < MapGen.W and world.gen.is_floor(u, v + 1) and _tops[v * MapGen.W + u].y > 0.0:
					continue
				var least := WALL_H
				for k in range(from, u):
					least = minf(least, _tops[v * MapGen.W + k].y)
				for k in range(from, u):
					_tops[v * MapGen.W + k] = _tops[v * MapGen.W + k].min(Vector2(least, least))
				from = u + 1
	return _tops[y * MapGen.W + x]


func _slope(x: int, y: int) -> Vector2:
	var t := world.tiles[y * MapGen.W + x]
	if t != World.T_WALL and (t >= 0 or world.area != "city"):  # in the city, the blocks are roofed over
		return Vector2.ZERO
	var behind := 1
	while behind < 5 and not world.gen.is_floor(x, y - behind):
		behind += 1
	if behind == 5:
		return Vector2(WALL_H, WALL_H)
	var ahead := 1
	while ahead < 4 and not world.gen.is_floor(x, y + ahead):
		ahead += 1
	var low := .3 if ahead == 4 or behind > 1 and world.gen.is_floor(x, y + 1) else 1.2
	var up := tan(deg_to_rad(PITCH))
	return Vector2(clampf((behind - 1) * up, low, WALL_H), clampf(behind * up, low, WALL_H))


## a room of its own look (RoomLayouts.WALLS) lends it to the walls around it
func _wall_style(x: int, y: int) -> Array:
	var own: Dictionary = RoomLayouts.WALLS.get(world.area, {})
	if not own.is_empty():
		for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
			var i := world.gen.room_at(Vector2i(x, y) + d)
			if i >= 0 and own.has(world.gen.names[i]):
				return own[world.gen.names[i]]
	return WALLS[world.area]


func _wall(x: int, y: int) -> void:
	var gen := world.gen
	var b := _bake(_chunks, x, y, true)
	var style: Array = _wall_style(x, y)
	var c: Color = (style[0] as Color).lightened(.03 * (hash(Vector2i(x / 4, y)) % 2))
	var trim: Color = style[1]
	var top := Color(.012, .014, .018)  # black on top
	var facade := world.area == "city" and world.is_street(Vector2i(x, y + 1))
	if world.area == "city":
		top = ROOF
		if facade or world.is_street(Vector2i(x + 1, y)) or world.is_street(Vector2i(x - 1, y)):
			c = FACADES[hash(Vector2i(floori(x / 11.0), floori(y / 9.0))) % FACADES.size()].lightened(snappedf(_rng.randf_range(0, .04), .02))
	var h := _wall_top(x, y)
	b.wall = true
	b.top = h.y
	b.stuff = Bake.STONE if facade else (Bake.PAINT if world.area == "city" else int(WALL_OF[style[2]]))
	var corner := not (gen.is_floor(x - 1, y) or gen.is_floor(x + 1, y) or gen.is_floor(x, y - 1) or gen.is_floor(x, y + 1))
	# not the faces nobody sees: behind, against the next wall, or turned to the outside of the facility (a corner's too)
	if _wall_top(x, y + 1).x < h.y and (gen.is_floor(x, y + 1) or gen.is_wall(x, y + 1) and not corner):
		b.face([Vector3(x, 0, y + 1), Vector3(x + 1, 0, y + 1), Vector3(x + 1, h.y, y + 1), Vector3(x, h.y, y + 1)], Vector3.BACK, c)
	for side in [-1, 1]:
		var next := _wall_top(x + side, y)
		if (next.x < h.x or next.y < h.y) and (gen.is_floor(x + side, y) or gen.is_wall(x + side, y) and not corner):
			var at: float = x + (side + 1) / 2
			b.face([Vector3(at, 0, y), Vector3(at, 0, y + 1), Vector3(at, h.y, y + 1), Vector3(at, h.x, y)], Vector3.RIGHT * side, c)
	b.stuff = Bake.PLAIN if world.area != "city" else Bake.STONE
	b.face([Vector3(x, h.x, y), Vector3(x + 1, h.x, y), Vector3(x + 1, h.y, y + 1), Vector3(x, h.y, y + 1)], Vector3.UP, top)
	b.stuff = -1
	if facade:
		_facade(b, x, y + 1.0, c)
	elif gen.is_floor(x, y + 1):
		_wall_front(b, x, y, c, trim, str(style[2]))
	b.stuff = -1
	b.wall = false
	b.top = INF


## what the wall is made of, where nothing covers it
const WALL_OF := {"logs": Bake.WOOD, "panels": Bake.PAINT, "pipes": Bake.PAINT, "tiles": Bake.STONE, "blocks": Bake.BLOCKS, "boards": Bake.STONE, "sheet": Bake.STEEL, "resin": Bake.PAINT, "plaster": Bake.STONE, "ward": Bake.PAINT, "gothic": Bake.BLOCKS}


## what stands out on the front of a wall
func _wall_front(b: Bake, x: int, y: int, c: Color, trim: Color, look: String) -> void:
	var f := y + 1.0
	var at := x + .5
	match look:
		"panels":  # a cold room: insulated panels, frost where the cold falls
			b.stuff = Bake.PAINT
			b.box(Vector3(.975, WALL_H - .28, .05), c.darkened(_rng.randf() * .03), Vector3(at, WALL_H / 2 + .14, f + .015))
			b.stuff = Bake.STEEL
			b.box(Vector3(1, .26, .08), trim, Vector3(at, .13, f + .03))
			b.box(Vector3(1, .07, .10), trim.lightened(.1), Vector3(at, .92, f + .04))
			b.stuff = Bake.PLAIN
			for i in _rng.randi_range(2, 4):
				b.ball(_rng.randf_range(.10, .24), Color(.62, .70, .74), Vector3(x + _rng.randf(), _rng.randf_range(.28, .5) if i % 2 else _rng.randf_range(2.5, 2.9), f + .03), Vector3(1.2, .5, .12), 7)
		"gothic":  # a cathedral: pointed arches all along, a frieze above
			b.stuff = Bake.STONE
			b.box(Vector3(1, .30, .14), trim.darkened(.22), Vector3(at, .15, f + .05))
			b.box(Vector3(1, .07, .18), trim, Vector3(at, .33, f + .07))
			b.box(Vector3(1, .09, .16), trim, Vector3(at, 2.52, f + .06))
			b.box(Vector3(1, .12, .20), trim.darkened(.1), Vector3(at, WALL_H - .08, f + .08))
			for i in 2:  # four petals
				var mid := Vector3(x + .25 + i * .5, 2.80, f + .03)
				for k in 4:
					b.cyl(.065, .065, .03, trim.darkened(.1), mid + Vector3(cos(k * TAU / 4), sin(k * TAU / 4), 0) * .075, Vector3(90, 0, 0), 7)
			if not _hung(at, f, ["stained_glass", "burial_niche", "banner"], .7):
				b.box(Vector3(.70, 1.30, .02), c.darkened(.45), Vector3(at, 1.02, f + .012))
				b.prism(Vector3(.70, .52, .02), c.darkened(.45), Vector3(at, 1.93, f + .012))
				for side in [-1, 1]:
					b.limb(Vector3(at + side * .38, .36, f + .05), Vector3(at + side * .38, 1.68, f + .05), .050, .050, trim, 6)
					b.box(Vector3(.16, .08, .14), trim.lightened(.05), Vector3(at + side * .38, 1.68, f + .06))
					b.limb(Vector3(at + side * .40, 1.70, f + .05), Vector3(at + side * .26, 2.04, f + .05), .050, .048, trim, 6)
					b.limb(Vector3(at + side * .26, 2.04, f + .05), Vector3(at, 2.30, f + .05), .048, .045, trim, 6)
		"ward":  # an old hospital: panelling, plaster gone yellow, and the bricks showing where it fell
			b.stuff = Bake.WOOD
			b.box(Vector3(1, .20, .10), trim.darkened(.25), Vector3(at, .10, f + .04))
			b.box(Vector3(1, 1.02, .04), trim, Vector3(at, .70, f + .015))
			for i in 2:
				b.box(Vector3(.36, .74, .035), trim.lightened(.07), Vector3(x + .25 + i * .5, .70, f + .045))
				b.box(Vector3(.26, .64, .02), trim.lightened(.02), Vector3(x + .25 + i * .5, .70, f + .062))
			b.box(Vector3(1, .08, .12), trim.lightened(.10), Vector3(at, 1.24, f + .05))
			b.box(Vector3(1, .12, .12), trim, Vector3(at, WALL_H - .10, f + .05))
			if _hung(at, f, ["blood_writing"]):
				pass  # bare plaster to write on
			elif x % 5 == 0:
				b.box(Vector3(.20, WALL_H - 1.3, .09), trim.lightened(.04), Vector3(at, 1.3 + (WALL_H - 1.3) / 2, f + .04))
			elif _rng.randf() < .10:
				b.stuff = Bake.BLOCKS
				var hole := Vector2(at + _rng.randf_range(-.1, .1), _rng.randf_range(1.75, 2.6))
				for i in 4:
					b.box(Vector3(_rng.randf_range(.26, .52), _rng.randf_range(.14, .28), .012), Color(.15, .085, .065), Vector3(hole.x + _rng.randf_range(-.16, .16), hole.y + (i - 1.5) * .13, f + .012 + i * .001))
		"logs":  # a cabin: trunks lying on each other
			b.stuff = Bake.WOOD
			for i in 9:
				b.cyl(.172, .172, 1.0, c.lightened(.05).darkened(.10 * (hash(Vector2i(x / 3, i)) % 3)), Vector3(at, .17 + i * .335, f - .02), Vector3(0, 0, 90), 8)
			if x % 5 == 0:
				b.box(Vector3(.17, WALL_H, .20), trim, Vector3(at, WALL_H / 2, f + .08))
			return
		"pipes":
			b.stuff = Bake.PAINT
			b.box(Vector3(.97, 1.18, .05), c.lightened(.05), Vector3(at, .78, f + .015))
			b.box(Vector3(.97, 1.7, .04), c, Vector3(at, 2.28, f + .01))
			b.stuff = Bake.STEEL
			b.box(Vector3(1, .16, .09), trim, Vector3(at, .08, f + .03))
			for q in [Vector2(-.42, .26), Vector2(.42, .26), Vector2(-.42, 1.30), Vector2(.42, 1.30)]:
				b.cyl(.025, .03, .03, trim.lightened(.1), Vector3(at + q.x, q.y, f + .05), Vector3(90, 0, 0), 5)
			if x % 3 == 0:
				b.box(Vector3(.16, WALL_H, .12), trim.darkened(.2), Vector3(at, WALL_H / 2, f + .04))
				for up in [.5, 1.6, 2.5]:
					b.cyl(.03, .035, .03, trim.lightened(.1), Vector3(at, up, f + .11), Vector3(90, 0, 0), 5)
			for q in [[1.98, .055, Color(.30, .31, .33)], [2.14, .035, Color(.40, .20, .10)]]:  # pipes all along
				b.limb(Vector3(x, q[0], f + .11), Vector3(x + 1, q[0], f + .11), q[1], q[1], q[2], 7)
				if x % 3 == 1:
					b.box(Vector3(.06, .22, .13), trim.darkened(.3), Vector3(at, q[0], f + .07))
		"tiles":
			for i in 6:
				b.stuff = Bake.GLAZE
				b.box(Vector3(.485, .36, .03), c.lightened(.10).darkened(_rng.randf() * .05), Vector3(x + .25 + (i % 2) * .5, .36 + (i / 2) * .372, f + .012))
			b.stuff = Bake.GLAZE
			b.box(Vector3(1, .17, .06), trim.darkened(.25), Vector3(at, .085, f + .02))
			b.box(Vector3(1, .09, .06), trim, Vector3(at, 1.34, f + .02))
			b.stuff = Bake.PAINT
			if world.area == "laboratory":
				b.box(Vector3(.97, 1.7, .03), c.darkened(.08), Vector3(at, 2.30, f + .01))
				b.stuff = Bake.STEEL
				b.limb(Vector3(x, 1.62, f + .08), Vector3(x + 1, 1.62, f + .08), .03, .03, Color(.55, .57, .60), 6)  # gas
				b.limb(Vector3(x, 1.72, f + .08), Vector3(x + 1, 1.72, f + .08), .03, .03, Color(.16, .40, .30), 6)
		"blocks":
			b.stuff = Bake.STONE
			b.box(Vector3(1, .2, .12), c.lightened(.04), Vector3(at, .1, f + .04))
			if world.area == "prison":
				b.stuff = Bake.STEEL
				b.box(Vector3(1, .10, .07), trim.lightened(.12), Vector3(at, 2.28, f + .03))
				b.limb(Vector3(x, 2.42, f + .08), Vector3(x + 1, 2.42, f + .08), .035, .035, Color(.26, .27, .29), 6)
				if x % 5 == 0:
					b.limb(Vector3(at, .2, f + .06), Vector3(at, 2.42, f + .06), .03, .03, Color(.26, .27, .29), 6)
			else:
				if x % 4 == 0:  # half a column, and what it carries
					b.box(Vector3(.36, WALL_H, .16), c.lightened(.07), Vector3(at, WALL_H / 2, f + .05))
					b.box(Vector3(.5, .22, .24), c.lightened(.10), Vector3(at, .30, f + .08))
					b.box(Vector3(.5, .18, .24), c.lightened(.10), Vector3(at, 2.05, f + .08))
				b.box(Vector3(1, .14, .14), c.lightened(.05), Vector3(at, 2.22, f + .05))
				if _rng.randf() < .12:  # roots
					var from := Vector3(at + _rng.randf_range(-.3, .3), 2.2, f + .03)
					b.stuff = Bake.WOOD
					for i in 4:
						var to := from + Vector3(_rng.randf_range(-.14, .14), -.42, _rng.randf_range(-.01, .03))
						b.limb(from, to, .035 - i * .007, .028 - i * .007, Color(.17, .12, .08), 5)
						from = to
		"boards":
			b.stuff = Bake.WOOD
			for i in 3:
				b.box(Vector3(.325, .98, .05), Color(.30, .175, .09).darkened(_rng.randf() * .22), Vector3(x + .167 + i * .333, .68, f + .015))
			b.box(Vector3(1, .18, .09), trim.darkened(.35), Vector3(at, .09, f + .03))
			b.box(Vector3(1, .10, .12), trim.darkened(.15), Vector3(at, 1.22, f + .04))
			b.box(Vector3(1, .07, .07), trim.darkened(.25), Vector3(at, 2.35, f + .02))
		"plaster":
			b.stuff = Bake.WOOD
			b.box(Vector3(1, .2, .06), trim, Vector3(at, .1, f + .02))
			b.box(Vector3(1, .08, .06), trim.lightened(.08), Vector3(at, 1.1, f + .02))
			if _rng.randf() < .06:  # where it came off, the bricks show
				b.stuff = Bake.BLOCKS
				b.box(Vector3(_rng.randf_range(.4, .9), _rng.randf_range(.3, .8), .012), Color(.34, .17, .11), Vector3(at, _rng.randf_range(1.5, 2.0), f + .004), Vector3(0, 0, _rng.randf_range(-12, 12)))
		"sheet":
			b.stuff = Bake.STEEL
			for i in 6:
				b.cyl(.075, .075, WALL_H, c.darkened(.10 * (i % 2)).lightened(.04), Vector3(x + .083 + i * .1667, WALL_H / 2, f), Vector3.ZERO, 6)
			b.box(Vector3(1, .12, .16), trim, Vector3(at, 2.0, f + .05))
			b.box(Vector3(1, .14, .14), trim.darkened(.2), Vector3(at, .07, f + .05))
			if x % 4 == 0:
				b.box(Vector3(.14, WALL_H, .18), trim.darkened(.1), Vector3(at, WALL_H / 2, f + .07))
			if _rng.randf() < .12:  # patched up
				b.stuff = Bake.PAINT
				var way := _rng.randf_range(-9, 9)
				b.box(Vector3(.62, .52, .03), Color(.30, .31, .33) if _rng.randf() < .5 else Color(.18, .28, .34), Vector3(at, 1.1 + _rng.randf() * .4, f + .10), Vector3(0, 0, way))
		"resin":
			b.stuff = Bake.PAINT
			b.box(Vector3(.97, 1.3, .05), c.lightened(.04), Vector3(at, .84, f + .015))
			b.box(Vector3(.97, 1.5, .04), c, Vector3(at, 2.36, f + .01))
			b.stuff = Bake.STEEL
			b.box(Vector3(1, .16, .1), Color(.10, .12, .20), Vector3(at, .08, f + .03))
			b.box(Vector3(1, .08, .08), Color(.24, .30, .48), Vector3(at, 1.55, f + .03))
			if x % 3 == 0:  # the ribs of the ship
				b.box(Vector3(.2, WALL_H, .16), Color(.10, .12, .20), Vector3(at, WALL_H / 2, f + .06))
				b.box(Vector3(.08, WALL_H, .22), Color(.15, .18, .29), Vector3(at, WALL_H / 2, f + .08))
			b.stuff = Bake.RESIN
			if _rng.randf() < .07:
				var up := _rng.randf_range(.3, 1.7)
				var from := Vector3(x + _rng.randf(), up, f + .02)
				b.ball(_rng.randf_range(.2, .42), trim.darkened(.25), from, Vector3(1, 1.3, .4), 7)
				for i in 3:  # and what it hangs on by
					var way := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(.5, .9)
					b.limb(from, from + Vector3(way.x, way.y, 0), .07, .015, trim.darkened(.35), 6)
			if _rng.randf() < .08:
				b.ball(.08, Color(.55, .9, .25), Vector3(at, _rng.randf_range(.5, 1.6), f + .12), Vector3.ONE, 6, true)
	if world.vents.any(func(v: Dictionary) -> bool: return not v.is_empty() and v["wall"] == Vector2i(x, y)):
		return
	if world.area == "crypt" or world.area == "asylum" and _hung(at, f, ["ward_window", "wall_wire", "blood_writing"]):
		return
	_wall_thing(b, x, f)


## does something of the layout already hang there?
func _hung(at: float, f: float, what: Array, slack: float = 1.2) -> bool:
	return world.entities.get_children().any(func(n: Node) -> bool: return n is Prop and n.what in what and absf(n.position.x / 16.0 - at) < (3.2 if n.what == "blood_writing" else slack + n.size.x / 32.0) and absf(n.position.y / 16.0 - f) < 1.5)


## now and then, something fixed to it
func _wall_thing(b: Bake, x: int, f: float) -> void:
	var pick := _rng.randi() % 100
	var at := Vector3(x + .5, 1.72, f + .06)
	var tech := world.area in ["dormitory", "laboratory", "prison", "junkyard", "bridge", "cantina"]
	if pick < 4 and tech:  # a fuse box, its cable going up
		b.stuff = Bake.PAINT
		b.box(Vector3(.42, .56, .14), Color(.28, .31, .30), at)
		b.box(Vector3(.36, .50, .03), Color(.33, .36, .35), at + Vector3(0, 0, .08))
		b.box(Vector3(.14, .10, .02), Color(.70, .52, .10), at + Vector3(0, .1, .10))
		b.stuff = Bake.RUBBER
		b.limb(at + Vector3(.1, .25, 0), at + Vector3(.1, 1.4, -.02), .025, .025, Color(.05, .05, .06), 5)
	elif pick < 8 and tech:  # an air duct
		b.stuff = Bake.STEEL
		b.box(Vector3(.7, .42, .06), Color(.30, .32, .34), at + Vector3(0, .1, 0))
		for i in 5:
			b.box(Vector3(.58, .035, .05), Color(.17, .18, .20), at + Vector3(0, -.03 + i * .068, .04), Vector3(35, 0, 0))
	elif pick < 11 and world.area != "crypt" and world.area != "city":  # a fire extinguisher
		b.stuff = Bake.PAINT
		b.cyl(.085, .09, .42, Color(.50, .06, .05), at + Vector3(0, -.75, .06), Vector3.ZERO, 8)
		b.ball(.085, Color(.50, .06, .05), at + Vector3(0, -.54, .06), Vector3.ONE, 7)
		b.stuff = Bake.RUBBER
		b.limb(at + Vector3(0, -.46, .06), at + Vector3(.1, -.75, .10), .018, .018, Color(.04, .04, .045), 5)
		b.box(Vector3(.12, .05, .05), Color(.05, .05, .06), at + Vector3(0, -.44, .06))
	elif pick < 15 and world.area != "crypt":  # a notice, half torn off
		b.stuff = Bake.CLOTH
		b.box(Vector3(.36, .5, .008), Color(.52, .49, .40), at + Vector3(-.1, .02, -.02), Vector3(0, 0, _rng.randf_range(-6, 6)))
		b.box(Vector3(.26, .06, .01), Color(.42, .10, .08), at + Vector3(-.1, .17, -.014))
		for i in 3:
			b.box(Vector3(.26, .02, .01), Color(.20, .19, .17), at + Vector3(-.1, .06 - i * .07, -.014))


## how deep the sand is at a corner of the half tiles (none below 0), and how high it piles up against the walls
func _sand_at(i: int, j: int) -> Vector2:
	var k := i + j * MapGen.W * 2
	if _drifts.has(k):
		return _drifts[k]
	var out := false
	var wall := false
	for d in [Vector2(-.1, -.1), Vector2(.1, -.1), Vector2(-.1, .1), Vector2(.1, .1)]:
		var c := Vector2i((Vector2(i, j) / 2.0 + d).floor())
		if not world.gen.is_floor(c.x, c.y):
			wall = true
		elif world.is_street(c):
			out = true
	var n := _wind.get_noise_2d(i, j * 1.5)
	var park := world.gen.rooms[world.gen.room_with("tag", "park")].grow(1).has_point(Vector2i(i / 2, j / 2))
	var deep := n * 1.5 + (.02 if out else -.55) + (.45 if park else 0.0) + (.5 if wall and out else (.12 if wall else 0.0))
	var room := world.gen.names.find("hospital")
	if Rect2(world.gen.rooms[room]).grow(.01).has_point(Vector2(i, j) / 2.0):
		deep = -1.0  # swept
	elif Rect2(world.gen.rooms[world.gen.names.find("diner")]).grow(.01).has_point(Vector2(i, j) / 2.0):
		deep -= .16 * (world.gen.rooms[world.gen.names.find("diner")].end.x - i / 2.0)  # only by its door
	var at := Vector2(deep, clampf(.16 + n * .5, .04, .34) if wall and out else 0.0)
	_drifts[k] = at
	return at


## the sand lying on a tile: a layer of dust, and real sand where it's deep enough
func _sand(b: Bake, x: int, y: int) -> void:
	if world.gen.rooms[world.gen.start_room].has_point(Vector2i(x, y)):
		return
	for layer in 2:
		var need := .24 * layer
		var col := (SAND if layer == 1 else DUST).lightened(.03 * ((x / 2 + y / 3) % 2))
		var h := .009 + .003 * layer
		var low := INF
		var high := -INF
		var pile := 0.0
		for j in 3:
			for i in 3:
				var s := _sand_at(x * 2 + i, y * 2 + j)
				low = minf(low, s.x - need)
				high = maxf(high, s.x - need)
				pile = maxf(pile, s.y)
		if high <= 0.0:
			return
		if low > 0.0 and pile == 0.0:
			b.stuff = Bake.EARTH
			b.seamless = true
			b.quad(x, y, x + 1, y + 1, h, col)
			b.seamless = false
			b.stuff = -1
			continue
		for q in 4:
			var o := Vector2i(x * 2 + q % 2, y * 2 + q / 2)
			var shape: Array[Vector3] = []
			for c in 4:  # the part of this quarter that's covered
				var a := o + QUARTER[c]
				var d := o + QUARTER[(c + 1) % 4]
				var sa := _sand_at(a.x, a.y)
				var sd := _sand_at(d.x, d.y)
				var va := Vector3(a.x / 2.0, h + sa.y * layer, a.y / 2.0)
				if sa.x > need:
					shape.append(va)
				if (sa.x > need) != (sd.x > need):
					shape.append(va.lerp(Vector3(d.x / 2.0, h + sd.y * layer, d.y / 2.0), (need - sa.x) / (sd.x - sa.x)))
			var t := PackedVector3Array()
			for c in range(1, shape.size() - 1):
				t.append_array([shape[0], shape[c], shape[c + 1]])
			if not t.is_empty():
				b.stuff = Bake.EARTH
				b.add(t, Transform3D.IDENTITY, col)
				b.stuff = -1


## sand flying low over the streets
func _tick_wind(delta: float) -> void:
	if _grains.size() < GRAINS and randf() < delta * 45.0:
		var at := _look + Vector2(randf_range(-15, 11), randf_range(-9, 8))
		if shows(at / S, .1):
			_grains.append([Vector3(at.x, randf_range(.08, 1.3), at.y), randf_range(.5, 1.3), randf_range(6.0, 11.0)])
	for i in range(_grains.size() - 1, -1, -1):
		var g: Array = _grains[i]
		g[0] += Vector3(g[2], sin(g[1] * 9.0) * .4, g[2] * .16) * delta
		g[1] -= delta
		if g[1] <= 0.0 or not world.is_street(Vector2i(floori(g[0].x), floori(g[0].z))):
			_grains.remove_at(i)
			continue
		fx.line(g[0], g[0] + Vector3(.5, 0, .08), .022, Color(.75, .60, .38, minf(.38, g[1])))


## the front of a building: shutters, shop signs and doors below, windows above
func _facade(b: Bake, x: int, f: float, c: Color) -> void:
	var at := x + .5
	b.stuff = Bake.STONE
	b.box(Vector3(1, .22, .08), c.darkened(.35), Vector3(at, .11, f + .03))
	b.box(Vector3(1, .3 + .16 * absf(sin(x * .7)), .012), c.lerp(SAND, .6), Vector3(at, .3, f + .012))  # sand blasted
	b.box(Vector3(1, .16, .16), c.lightened(.12), Vector3(at, WALL_H - .1, f + .05))
	b.box(Vector3(1, .10, .08), c.lightened(.08), Vector3(at, 1.62, f + .03))
	b.stuff = -1
	var glass := Color(.045, .06, .085)
	if x % 2 == 0:  # upstairs
		b.box(Vector3(.74, 1.0, .05), c.lightened(.16), Vector3(at, 2.32, f + .015))
		match _rng.randi() % 12:
			0:
				b.box(Vector3(.6, .86, .03), Color(.95, .68, .32), Vector3(at, 2.32, f + .035), Vector3.ZERO, true)  # somebody left the light on
			1, 2, 3:
				_pane(b, Vector3(.6, .86, .03), glass, Vector3(at, 2.32, f + .035))
				for i in 2:
					b.box(Vector3(.78, .13, .04), Color(.36, .25, .14), Vector3(at, 2.15 + i * .36, f + .06), Vector3(0, 0, _rng.randf_range(-14, 14)))
			_:
				_pane(b, Vector3(.6, .86, .03), glass, Vector3(at, 2.32, f + .035))
				b.box(Vector3(.6, .04, .04), c.lightened(.16), Vector3(at, 2.32, f + .045))
	var shop := posmod(x, 11)
	if shop == 5:  # a door
		b.box(Vector3(.8, 1.36, .05), c.lightened(.1), Vector3(at, .70, f + .02))
		b.box(Vector3(.62, 1.24, .04), Color(.13, .09, .07), Vector3(at, .64, f + .045))
		b.box(Vector3(.05, .05, .06), Color(.7, .6, .3), Vector3(at + .2, .62, f + .07))
	elif shop in [1, 2, 3, 7, 8, 9]:
		if hash(Vector2i(floori(x / 11.0), int(shop > 5) + int(f) * 2)) % 3 > 0:  # an iron shutter
			for i in 6:
				b.box(Vector3(1, .13, .05), Color(.25, .27, .29).darkened(.12 * (i % 2)), Vector3(at, .30 + i * .18, f + .03))
		else:  # a broken shop window
			_pane(b, Vector3(1, 1.0, .03), glass, Vector3(at, .82, f + .015))
			b.box(Vector3(.05, 1.0, .05), c.lightened(.2), Vector3(at - .48, .82, f + .03))
			if _rng.randf() < .5:
				b.prism(Vector3(.4, .5, .03), Color(.35, .5, .55), Vector3(at + .1, .55, f + .04), Vector3(0, 0, _rng.randf_range(-30, 30)))
		var board: Color = [Color(.45, .12, .10), Color(.12, .28, .36), Color(.40, .32, .10), Color(.14, .30, .18)][hash(Vector2i(floori(x / 11.0), int(f))) % 4]
		b.box(Vector3(1, .26, .12), board, Vector3(at, 1.44, f + .06))
		if shop in [2, 8]:
			b.box(Vector3(1.3, .08, .02), board.lightened(.5), Vector3(at, 1.44, f + .13))


func _pane(b: Bake, size: Vector3, c: Color, at: Vector3) -> void:
	b.stuff = Bake.GLAZE
	b.box(size, c, at)
	b.stuff = -1


## the top of a block of buildings, and what stands on it
func _roof(x: int, y: int) -> void:
	var h := _wall_top(x, y)
	var b := _bake(_chunks, x, y, true)
	b.stuff = Bake.ASPHALT
	b.face([Vector3(x, h.x, y), Vector3(x + 1, h.x, y), Vector3(x + 1, h.y, y + 1), Vector3(x, h.y, y + 1)], Vector3.UP, ROOF.lerp(SAND, clampf(_wind.get_noise_2d(x * 2, y * 3) * .9, 0, .35)).lightened(.03 * ((x / 3 + y / 3) % 2)))
	b.stuff = -1
	if h.x < WALL_H:
		return
	match hash(Vector2i(x, y)) % 41:
		0:  # air conditioning
			b.box(Vector3(.8, .5, .7), Color(.19, .20, .22), Vector3(x + .5, WALL_H + .25, y + .5))
			b.cyl(.24, .24, .04, Color(.05, .05, .06), Vector3(x + .5, WALL_H + .52, y + .5), Vector3.ZERO, 8)
		1:
			b.cyl(.12, .12, .7, Color(.17, .16, .16), Vector3(x + .5, WALL_H + .35, y + .5), Vector3.ZERO, 6)
		2:  # a skylight
			b.box(Vector3(.9, .12, .7), Color(.10, .14, .18), Vector3(x + .5, WALL_H + .06, y + .5))


# ------------------------------------------------------------------ what can be seen
func is_solid(p: Vector2) -> bool:
	var x := floori(p.x)
	var y := floori(p.y)
	return x < 0 or y < 0 or x >= MapGen.W or y >= MapGen.H or solid[y * MapGen.W + x] != 0


func _refresh_solid() -> void:
	if _walls.is_empty():
		_walls.resize(MapGen.W * MapGen.H)
		for y in MapGen.H:
			for x in MapGen.W:
				_walls[y * MapGen.W + x] = 0 if world.gen.is_floor(x, y) else 255
	solid = _walls.duplicate()
	for d in world.locked_doors:
		if not d.is_open():
			_fill(d.global_position, d.size)
	for d in world.boss_doors:
		if d.locked:
			_fill(d.global_position, d.size)
	if world.vault_door and not world.vault_door.is_open():
		_fill(world.vault_door.global_position - Vector2(0, 8), Vector2(world.vault_door.width, 16))
	_sight.refresh(solid)


func _fill(at: Vector2, size: Vector2) -> void:
	var lo := Vector2i(((at - size / 2.0) * S + Vector2(.1, .1)).floor())
	var hi := Vector2i(((at + size / 2.0) * S - Vector2(.1, .1)).floor())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			solid[y * MapGen.W + x] = 255


func _eye() -> Vector2:
	return world.player.global_position * S if is_instance_valid(world.player) else _look


## px, tiles
func near(p: Vector2, tiles: float) -> bool:
	return (p * S).distance_squared_to(_look) < tiles * tiles


## can any part of a body `r` tiles wide be seen from the player? (px)
func shows(p: Vector2, r: float) -> bool:
	if not near(p, FAR):
		return false
	var eye := _eye()
	var at := p * S
	var side := (at - eye).orthogonal().normalized() * r
	return _clear(eye, at) or _clear(eye, at + side) or _clear(eye, at - side)


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / .3)
	for i in range(1, n):
		if is_solid(a.lerp(b, float(i) / n)):
			return false
	return true


## whoever this actor would look at (px), or INF
func nearest_foe(a: Node3D) -> Vector2:
	var at: Vector2 = a.node.global_position
	var foe: Variant = a.node.get("foe")
	if is_instance_valid(foe):
		return (foe as Node2D).global_position
	var best := Vector2.INF
	if a.node is Enemy and Enemy.is_tamed(a.node.get("sprite").modulate):  # Gold's chain: it's after its own
		for e in world.enemies:
			if e != a.node and not e.dead and not Enemy.is_tamed(e.sprite.modulate) and (best == Vector2.INF or e.global_position.distance_squared_to(at) < best.distance_squared_to(at)):
				best = e.global_position
		if best != Vector2.INF:
			return best
	for p in world.players:
		if is_instance_valid(p) and not p.dead and p.global_position.distance_to(at) < best.distance_to(at):
			best = p.global_position
	return best


## where the mouse points on the plane `h` tiles above the floor (px)
func mouse_at(h: float) -> Vector2:
	var m := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(m)
	var dir := cam.project_ray_normal(m)
	if dir.y > -.01:
		return _look / S
	var p := from + dir * ((h - from.y) / dir.y)
	return Vector2(p.x, p.z) / S


func tip_of(p: Player) -> Vector3:
	var h: Variant = _actors.get(p)
	return (h as Hero3D).tip if h != null else Fx3D.flat(p.global_position, .7)


# ------------------------------------------------------------------ taking things in
func _adopt_later(n: Node) -> void:
	_adopt.call_deferred(n)  # once it's been placed


func _adopt(n: Node) -> void:
	if not is_instance_valid(n) or n.is_queued_for_deletion() or _actors.has(n) or _things.has(n) or n is Prop:
		return
	if n is CocoonHull:
		return  # the cocoon itself is drawn
	if n is Player:
		_hero(n, "player", (n as Player).char_id, 1.0)
	elif n is PurpleBody:
		_hero(n, "clone", "purple", 1.0)
	elif n is Rival:
		_hero(n, "boss", (n as Rival).rival, 1.25)
	elif n is PurpleBoss:
		_hero(n, "boss", "purple", Models.SIZES[(n as Enemy).kind])
	elif n is Enemy:
		_actor(n, (n as Enemy).kind)
	elif n is Wolf:
		var wf := n as Wolf
		_actor(n, "pup" if wf.pup else ("alpha" if wf.alpha else "wolf"))
	elif n is Mine:
		_actor(n, "mine")
	elif n is Turret:
		_actor(n, "turret")
	elif n is Mirror:
		_actor(n, "mirror")
	elif n is Terminal:
		_thing(n, "terminal")
	elif n is Station:
		_thing(n, "station")
	elif n is Relic:
		_thing(n, "relic")
	elif n is Safe:
		_thing(n, "safe")
	elif n is StoneAngel:
		_thing(n, "angel")
	elif n is Swing:
		_thing(n, "swing")
		for x: float in [-.78, .78]:
			_put(Props3D.swing_seat(), Vector3(x, Props3D.SWING_H, 0), _things[n])
	elif n is Cocoon:
		_thing(n, "cocoon")
	elif n is Jukebox:
		_thing(n, "jukebox")
	elif n is LootSafe:
		_thing(n, "loot_safe")
	elif n is Extraction:
		_thing(n, "pod")
	elif n is SlotMachine:
		_thing(n, "slot")
	elif n is Dispenser:
		_thing(n, "dispenser")
	elif n is Memorial:
		_thing(n, "memorial")
		_words(n as Memorial)
	elif n is GoldNpc:
		_hero(n, "npc", "gold", 1.0)
	elif n is DroppedItem:
		_thing(n, "drop")
	elif n is ResStone:
		_thing(n, "stone")
	elif n is Merchant:
		var m := Models.merchant()
		m.position = Fx3D.flat((n as Node2D).global_position) - Vector3(0, 0, 1.5)
		add_child(m)
		_things[n] = m
	elif n is LockedDoor:
		_door(n, (n as LockedDoor).size, {"city": "wall", "free": {"cantina": "cold", "junkyard": "wood"}.get(world.area, "office")}.get((n as LockedDoor).key, "lock"), LockedDoor.COLORS[(n as LockedDoor).key], Vector2.ZERO)
	elif n is BossDoor:
		_door(n, (n as BossDoor).size, "shutter", Color.RED, Vector2.ZERO)
	elif n is VaultDoor:
		_door(n, Vector2((n as VaultDoor).width, 16), "vault", VaultDoor.SEAL, Vector2(0, -8))
		if not Game.vault_open:
			var st := world.gen.stamp_of("vault")
			var rows: Array = st["rows"]
			var o: Vector2i = st["origin"]
			_cap = _put(Props3D.roof(Rect2(o.x + 1, o.y + 1, str(rows[0]).length() - 2, rows.size() - 2), WALL_H), Vector3(0, WALL_H, 0))
	else:
		return
	for l in n.find_children("*", "", true, false):
		if l is Lamp:
			_lamp(l, 1.2, n)


## what's carved in the stone
func _words(n: Memorial) -> void:
	var l := Label3D.new()
	l.text = "IN MEMORY OF\nTHE FALLEN ONES"
	l.font_size = 40
	l.pixel_size = .0066
	l.outline_size = 0
	l.modulate = Color(.86, .66, .34)
	l.position = Vector3(0, 2.26, .28)
	(_things[n] as Node3D).add_child(l)


func _hero(n: Node2D, what: String, who: String, size: float) -> void:
	var h := Hero3D.new()
	add_child(h)
	h.setup(self, n, what, who, size)
	_actors[n] = h


func _actor(n: Node2D, kind: String) -> void:
	var a := Actor.new()
	add_child(a)
	a.setup(self, n, kind)
	_actors[n] = a
	for b in _bursts:
		if kind == "mutant" and (n.global_position * S).distance_to(b[0]) < 1.6:
			a.leap = 1.0


func _thing(n: Node2D, id: String) -> void:
	var r := Node3D.new()
	r.position = Fx3D.flat(n.global_position)
	r.set_meta("id", id)
	r.set_meta("state", "")
	add_child(r)
	_put(null, Vector3.ZERO, r)
	_things[n] = r


func _door(n: Node2D, size: Vector2, kind: String, c: Color, off: Vector2) -> void:
	var r := Node3D.new()
	r.position = Fx3D.flat(n.global_position + off)
	r.set_meta("id", "door")
	r.set_meta("wide", size.x >= size.y)
	r.set_meta("w", maxf(size.x, size.y) * S / 2.0)
	add_child(r)
	var tall := DOOR_H if size.x >= size.y else WALL_H - .3
	_put(Props3D.door_frame(size * S, tall), Vector3.ZERO, r)
	for side in [-1.0, 1.0]:
		var leaf := _put(Props3D.door_leaf(size * S, side, tall, kind, c), Vector3.ZERO, r)
		leaf.set_meta("side", side)
	if kind == "vault":  # its three slots
		for i in Game.VAULT_KEYS.size():
			var b := Bake.new()
			b.box(Vector3(.34, .22, .06), Game.RELICS[Game.VAULT_KEYS[i]]["color"], Vector3(-.75 + i * .75, 1.75, .3), Vector3.ZERO, true)
			_put(b.mesh(), Vector3.ZERO, r).set_meta("slot", Game.VAULT_KEYS[i])
	_things[n] = r


func _lamp(l: Lamp, h: float, owner_node: Node) -> void:
	var o := OmniLight3D.new()
	o.light_color = l.color
	o.omni_range = l.reach * 1.1 + .6
	o.light_energy = 0.0
	add_child(o)
	_lamps.append([l, o, h, owner_node])
	if l.has_meta("inside"):  # on the ceiling of the last train
		var under := Fx3D.flat(l.get_meta("inside"), 1.60) + Vector3(0, 0, .1)
		_put(Props3D.neon(false), under)
		_tubes.append([l, _put(Props3D.neon(true), under)])
	if l is Flicker and (l as Flicker).tube != Vector2.INF:
		var at := Fx3D.flat((l as Flicker).tube, 1.66) + Vector3(0, 0, .05)
		_put(Props3D.neon(false), at)
		_tubes.append([l, _put(Props3D.neon(true), at)])


# ------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	_measure()
	if _cover != null:
		return
	delta = minf(delta, .05)
	if get_tree().paused:
		delta = 0.0
	_tick(delta)
	_tick_leds()


## a small light on each locker, out once it's empty
const LED_AT := 1.55  ## how high on it
var _leds: MultiMeshInstance3D
var _leds_shown := ""


func _tick_leds() -> void:
	if Engine.get_process_frames() % 10 != 0:
		return
	var now := str(Game.searched.get(world.area, {}), Game.loot.get(world.area, {}), Game.tape_found)
	if now == _leds_shown:
		return
	_leds_shown = now
	if _leds == null:
		_leds = fx._multi(BoxMesh.new(), world.stashes.list.size(), Bake.mat("glow"))
	for i in world.stashes.list.size():
		var s := world.stashes.list[i]
		var seen := world.stashes.searched(s["id"])
		var rect: Rect2 = s["rect"]
		var at := Fx3D.flat(Vector2(rect.get_center().x, rect.end.y), LED_AT) + (Vector3(0, -.36, .20) if s.has("holds") else Vector3(0, 0, .10))
		var on := not seen or not world.stashes.contents(s["id"]).is_empty()
		_leds.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(.13, .05, .04) if on else Vector3.ZERO), at))
		_leds.multimesh.set_instance_color(i, Color(1.0, .8, .3) if seen else Color(.35, .95, .85))


## frames a second, and the slowest one of the last second
func _measure() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	_worst = maxf(_worst, ms)
	_worst_t += ms
	if Input.is_physical_key_pressed(KEY_F3):
		if not _count.has_meta("held"):
			_count.set_meta("held", true)
			Graphics.show_fps = not Graphics.show_fps
			Game.save_settings()
	elif _count.has_meta("held"):
		_count.remove_meta("held")
	_count.visible = Graphics.show_fps
	if _worst_t > 1000.0:
		_count.text = "%d FPS  ·  slowest frame %d ms" % [Engine.get_frames_per_second(), roundi(_worst)]
		_worst = 0.0
		_worst_t = 0.0


## The lights of the whole area come on, stuttering, once its computer is back (World.lit): rooms and corridors
## can all be made out, even those he doesn't see into. Monsters out of his sight still aren't shown.
func _tick_lights(delta: float) -> void:
	var goal := 1.0 if world.lit() else 0.0
	_lights = goal if _lights < 0.0 else move_toward(_lights, goal, delta / 1.6)
	var k := _lights * _lights
	if _lights > 0.0 and _lights < 1.0 and randf() < .3:
		k *= .25
	_env.ambient_light_energy = lerpf(.018, .5, k)
	_sun.light_energy = lerpf(.018, .85, k)
	Bake.set_lit(.38 * k)


func _tick(delta: float) -> void:
	_tick_lights(delta)
	_follow(1.0 - exp(-delta * 7.0))
	var key := ""
	for d in world.locked_doors:
		key += "1" if d.is_open() else "0"
	for d in world.boss_doors:
		key += "1" if d.locked else "0"
	key += "1" if Game.vault_open else "0"
	if key != _doors_key:
		_doors_key = key
		_refresh_solid()
	for i in range(_bursts.size() - 1, -1, -1):
		_bursts[i][1] -= delta
		if _bursts[i][1] <= 0.0:
			_bursts.remove_at(i)
	fx.tick(delta)
	if world.area == "city":
		_tick_wind(delta)
	for n in _actors.keys():
		var a := _actors[n] as Node3D
		if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
			_actors.erase(n)
			_gone(a)
		else:
			a.tick(delta)
	for n in _things.keys():
		if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
			(_things[n] as Node).queue_free()
			_things.erase(n)
		elif (_things[n] as Node).has_meta("id"):
			_tick_thing(n, _things[n])
	_tick_lamps()
	_tick_vents(delta)
	fx.flush()
	var p := world.player
	var hurt := 0.0
	if is_instance_valid(p):
		hurt = clampf(p.hurt_flash * 2.5, 0, 1)
		if not p.dead and p.hp <= p.max_hp * .3:
			hurt = maxf(hurt, .25 + .15 * sin(Time.get_ticks_msec() / 160.0))
	_overlay.set_shader_parameter("hurt", hurt)
	_overlay.set_shader_parameter("grainy", Graphics.now("grain"))


func _follow(k: float) -> void:
	var p := world.player
	if is_instance_valid(p):
		var to := p.global_position * S + (p.aim * 1.8 if not p.dead else Vector2.ZERO)
		_look = to if _look == Vector2.INF or _look.distance_to(to) > 12.0 else _look.lerp(to, k)
	elif _look == Vector2.INF:
		_look = world.start_point(world.station.arrival_point()) * S
	_sight.look_from(_eye())
	var a := deg_to_rad(PITCH)
	var s := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * world.shake * .03
	cam.position = Vector3(_look.x, .4, _look.y) + Vector3(0, sin(a), cos(a)) * DIST + s
	cam.rotation = Vector3(-a, 0, 0)


## a body that's no longer there: it comes apart, unless it just left (the Death) or wasn't in sight
func _gone(a: Node3D) -> void:
	var leaves := true
	if a is Actor:
		leaves = (a as Actor).model != "death" and (a as Actor).model != "mine"
	elif a is Hero3D:
		leaves = (a as Hero3D).kind != "player"
	if leaves and a.shown and world.is_displayed():
		fx.scatter(a.get("body"), Vector2.from_angle(randf() * TAU), 3.2)
	for i in range(_lamps.size() - 1, -1, -1):
		if not is_instance_valid(_lamps[i][0]):
			(_lamps[i][1] as Node).queue_free()
			_lamps.remove_at(i)
	a.queue_free()


func _tick_thing(n: Node2D, r: Node3D) -> void:
	var id: String = r.get_meta("id")
	if id == "door":
		_tick_door(n, r)
		return
	if id == "pod":
		_tick_pod(n, r)
		return
	r.visible = n.visible and near(n.global_position, FAR)
	if not r.visible:
		return
	var state := ""
	match id:
		"terminal":
			state = str((n as Terminal).state)
		"relic":
			state = str((n as Relic).taken())
		"safe":
			state = str(Game.safes_open.has(world.area))
		"angel":
			state = str((n as StoneAngel).watching)
			r.rotation.y = (n as StoneAngel).rotation_to
		"swing":
			(r.get_child(1) as Node3D).rotation.x = (n as Swing).angle
			state = "-"
		"cocoon":
			state = str((n as Cocoon).torn)
			_tick_cocoon(n as Cocoon, r)
		"loot_safe":
			state = str((n as LootSafe).is_open())
		"stone":
			state = str(Game.res_stone_used)
		"drop":
			var t := Time.get_ticks_msec() * .001
			r.position = Fx3D.flat(n.global_position, (.12 if Game.base_kind((n as DroppedItem).kind) in ["medkit", "ammo"] else .4) + sin(t * 3.0) * .07)
			r.rotation.y = t * 1.8
			state = "-"
		_:
			state = "-"
	if state == r.get_meta("state"):
		return
	r.set_meta("state", state)
	var m := r.get_child(0) as MeshInstance3D
	match id:
		"terminal":
			m.mesh = Props3D.terminal(int(state))
		"relic":
			m.mesh = Props3D.relic(world.area, state == "true")
		"safe", "loot_safe":
			m.mesh = Props3D.safe(state == "true")
		"angel":
			m.mesh = Props3D.stone_angel(state == "true")
		"cocoon":
			m.mesh = Props3D.cocoon(state == "true")
		"swing":
			m.mesh = Props3D.swing()
		"jukebox":
			m.mesh = Props3D.jukebox()
		"slot":
			m.mesh = Props3D.slot_machine()
		"dispenser":
			m.mesh = Props3D.dispenser((n as Dispenser).sells)
		"memorial":
			m.mesh = Props3D.memorial()
		"drop":
			m.mesh = Props3D.dropped((n as DroppedItem).kind)
		"stone":
			m.mesh = Props3D.res_stone(state == "true")
		"station":
			m.mesh = Props3D.station()


## what's in it breathes, and struggles while she tears it open
func _tick_cocoon(c: Cocoon, r: Node3D) -> void:
	if c.torn:
		r.scale = Vector3.ONE
		r.rotation = Vector3(0, r.rotation.y, 0)
		return
	var t := Time.get_ticks_msec() * .001 + c.global_position.x
	var k := sin(t * 1.9) * .022
	r.scale = Vector3(1.0 + k, 1.0 - k * .6, 1.0 + k)
	var torn_now := world.enemies.any(func(e: Enemy) -> bool: return e is Queen and e.sprite.frame in [6, 7] and e.global_position.distance_to(c.global_position) < 46.0)
	if is_instance_valid(c.hull) and c.hull.sprite.modulate.r > 2.0:  # hit
		c.shudder = 1.0
	if not get_tree().paused:
		c.shudder = maxf(0.0, c.shudder - get_process_delta_time() * 4.0)
	r.scale *= 1.0 - .06 * c.shudder
	r.rotation.x = sin(t * 31.0) * .05 * c.shudder
	r.rotation.z = sin(t * 23.0) * .05 if torn_now and not get_tree().paused else sin(t * .8) * .012


## the pod on its pad, the circle around it and how far the countdown is; then its take-off
func _tick_pod(x: Extraction, r: Node3D) -> void:
	var m := r.get_child(0) as MeshInstance3D
	var state := "shut" if x.state in [Extraction.IDLE, Extraction.AWAY, Extraction.LOST] else ("open" if x.state == Extraction.READY else "lit")
	if state != r.get_meta("state"):
		r.set_meta("state", state)
		m.mesh = Props3D.pod(state)
		if not r.has_meta("ring"):  # the lamps around the pad: they stay there when it goes
			r.set_meta("ring", _put(null, r.position))
		(r.get_meta("ring") as MeshInstance3D).mesh = Props3D.pad_lights(x.state in [Extraction.READY, Extraction.AWAY])
	var ring := r.get_meta("ring") as MeshInstance3D  # they blink during the countdown
	ring.visible = near(x.global_position, FAR + 12.0) and (x.state != Extraction.COUNT or fmod(x.left, 1.0) > .35)
	r.visible = near(x.global_position, FAR + 8.0)
	if not r.visible:
		return
	var p := x.global_position
	var c := Extraction.GREEN if x.state != Extraction.COUNT or x.held else Extraction.RED
	var hurt := 1.0 - x.hp / Extraction.HP
	if hurt > .5 and x.state != Extraction.AWAY and randf() < get_process_delta_time() * (4.0 + 14.0 * hurt):  # it smokes
		fx._puff.append({"p": Fx3D.flat(p + Vector2(randf_range(-10, 10), randf_range(-6, 6)), randf_range(1.6, 2.8)), "r": randf_range(.25, .3 + .5 * hurt), "t": 0.0, "c": Color(.09, .085, .08)})
	if x.state == Extraction.LOST:
		r.rotation.z = -.20 * minf(1.0, x.wreck_t * 2.5)
		fx.ablaze(p, 30.0, x.wreck_t)
		return
	if x.state != Extraction.AWAY:
		var t := Time.get_ticks_msec() * .001
		fx.arc(p, Extraction.RADIUS, 0, TAU, 4.0, Color(c, .35))
		fx.arc(p, Extraction.RADIUS + 5.0, 0, TAU, 1.5, Color(c, .25))
		if x.state == Extraction.COUNT:
			fx.arc(p, Extraction.RADIUS, -PI / 2, -PI / 2 + TAU * (1.0 - x.left / Extraction.TIME), 4.0, c)
			for i in 6:
				fx.fence(p, Extraction.RADIUS, t * .25 + i * TAU / 6, t * .25 + (i + .7) * TAU / 6, .5, Color(c, .30))
		if x.progress > 0.0 and x.state == Extraction.IDLE:
			fx.dial(Fx3D.flat(p, 4.6), .45, x.progress, .1, c)
		return
	var k := x.flight  # the engines first, then up it goes
	var up := pow(maxf(0.0, k - 1.0), 2.0) * 1.6
	r.position = Fx3D.flat(p, up) + Vector3(randf_range(-.04, .04), 0, randf_range(-.04, .04)) * minf(1.0, k)
	for i in 4:
		var a := TAU * i / 4 + PI / 4
		fx.lick(r.position + Vector3(cos(a) * .34, .25 - minf(1.4, k), sin(a) * .34), minf(1.6, .3 + k) + randf() * .3, Color(1, .75, .35))
	fx.burst(Fx3D.flat(p, .1), Vector2.from_angle(randf() * TAU), 3, SAND, 7.0, .12)
	if up < 6.0:
		fx.flash(r.position, Color(1, .7, .35), 8.0, .1)
		fx._puff.append({"p": Fx3D.flat(p + Vector2.from_angle(randf() * TAU) * randf_range(8, 40), .2), "r": randf_range(.4, .9), "t": 0.0, "c": DUST})


func _tick_door(n: Node2D, r: Node3D) -> void:
	var shut := 1.0
	if n is VaultDoor:
		var k: float = r.get_meta("k", 1.0)
		k = move_toward(k, 0.0 if Game.vault_open else 1.0, get_process_delta_time() * .8)
		r.set_meta("k", k)
		shut = k
		if _cap != null and shut < 1.0:  # it slides off with the door
			_cap.queue_free()
			_cap = null
	else:
		shut = n.get("_k")
	var w: float = r.get_meta("w")
	if n is LockedDoor and (n as LockedDoor).key == "city":  # it goes down
		if shut > 0.0 and shut < 1.0:
			fx.burst(r.position + Vector3(0, .1, randf_range(-w, w)), Vector2.ZERO, 1, Color(.4, .39, .37), 2.0, .12)
		r.position.y = -(1.0 - shut) * (WALL_H + .1)
		r.position.x = n.global_position.x * S + (randf_range(-.03, .03) if shut > 0.0 and shut < 1.0 else 0.0)
		r.visible = shut > 0.0
		return
	for c in r.get_children():
		if c.has_meta("side"):
			var x := float(c.get_meta("side")) * w * (1.0 - shut) * .97
			(c as Node3D).position = Vector3(x, 0, 0) if r.get_meta("wide") else Vector3(0, 0, x)
			(c as Node3D).visible = shut > 0.0
		elif c.has_meta("slot"):
			(c as Node3D).visible = shut > .95 and Game.relics.has(c.get_meta("slot"))


func _tick_lamps() -> void:
	for q in _tubes:
		(q[1] as Node3D).visible = (q[0] as Flicker).energy > .5 and not world.dark
	var lit: Array = []  # [how far, its light]
	var eye := _look / S
	for q in _lamps:
		var l: Variant = q[0]
		var o := q[1] as OmniLight3D
		if not is_instance_valid(l) or not (l as Lamp).is_inside_tree():
			o.visible = false
			continue
		var lamp := l as Lamp
		var on := lamp.is_visible_in_tree() and near(lamp.global_position, 20.0)
		var who: Variant = q[3]
		if on and who != null and is_instance_valid(who) and _actors.has(who):
			on = (_actors[who] as Node3D).shown
		o.visible = on
		if on:
			var at: Vector2 = (who as Node2D).global_position + Vector2(0, 5) if is_instance_valid(who) else lamp.global_position
			o.position = Fx3D.flat(at, q[2])
			o.light_energy = lamp.energy * .85 * (.12 if world.dark and not (who is Player) else 1.0)
			o.light_color = lamp.color
			lit.append([at.distance_squared_to(eye), o])
	var most: int = Graphics.now("lamps")
	if lit.size() > most:
		lit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in range(most, lit.size()):
			(lit[i][1] as Node3D).visible = false


# ------------------------------------------------------------------ vents
func rattle_vent(i: int) -> void:
	_rattle[i] = 1.0


## the cover is thrown across the corridor, bounces, and stays on the floor
func burst_vent(i: int) -> void:
	var v := world.vents[i]
	_rattle.erase(i)
	var at := world.vent_at(i) * S
	var out := Vector2(v["out"])
	_bursts.append([at, 1.6])
	fx.burst(Vector3(at.x + out.x * .15, .95, at.y + out.y * .15), out, 16, Color(.45, .48, .52), 6.0, .1)
	if _vent_nodes[i] == null:
		return
	(_vent_nodes[i] as Node).queue_free()
	var n := _put(Props3D.vent_cover(false), Vector3(at.x, .95, at.y))
	_vent_nodes[i] = null
	var reach := .6
	while reach < 2.4 and not is_solid(at + out * (reach + .9)):
		reach += .1
	var to := at + out * reach + out.orthogonal() * randf_range(-.8, .8)
	if is_solid(to):
		to = at + out * reach
	var a := atan2(out.x, out.y)
	var yaw := randf_range(-.7, .7)
	var move := func(k: float) -> void:  # one long flight, then a small bounce
		var f := minf(1.0, k / .7)
		var b := clampf((k - .7) / .3, 0, 1)
		var p := at.lerp(to, f * .88 + b * .12)
		n.position = Vector3(p.x, lerpf(.95, .05, f * f) + sin(f * PI) * .35 + sin(b * PI) * .16, p.y)
		n.rotation = Vector3(-PI / 2 - TAU * (1.0 - f) * .75 + sin(b * PI) * .25, a + yaw * f, 0)
	var tw := create_tween()
	tw.tween_method(move, 0.0, .7, .38)
	tw.tween_callback(func() -> void: Sfx.play_at("clank", to / S, -2.0, .2))
	tw.tween_method(move, .7, 1.0, .2)


func _tick_vents(delta: float) -> void:
	for i in _rattle.keys():
		_rattle[i] -= delta * 2.2
		var k := maxf(0.0, _rattle[i])
		var v := world.vents[i]
		var n := _vent_nodes[i] as Node3D
		if n:
			var out := Vector2(v["out"]) * randf_range(0, .08) * k
			n.position = Vector3(v["wall"].x + .5 + out.x, randf_range(-.02, .02) * k, v["wall"].y + .5 + out.y)
			n.rotation.z = randf_range(-.06, .06) * k
		if k <= 0.0:
			_rattle.erase(i)


# ------------------------------------------------------------------ loading
## Draws what's needed once behind a black screen: the graphics driver prepares each material and mesh
## the first time it shows up, which would freeze the game for an instant. The first area of a session
## shows one of each effect and look; the others only a few frames of themselves.
func _warm_up() -> void:
	_cover = CanvasLayer.new()
	_cover.layer = 90
	var c := ColorRect.new()
	c.color = Color.BLACK
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(c)
	add_child(_cover)
	var paused := get_tree().paused
	if not Net.online:
		get_tree().paused = true
	var extra: Array[Node] = []
	var home := _look
	if not _warmed:
		_warmed = true
		var since := Time.get_ticks_msec()
		while warm_step():
			if Time.get_ticks_msec() - since > 30:  # a picture now and then: the loading bar moves
				Game.loading.reach(.7 - .6 * _jobs.size() / _jobs_n)
				await get_tree().process_frame
				if not is_inside_tree():
					return
				since = Time.get_ticks_msec()
		for kind in ["thing", "armour", "steel", "beast", "glow", "aglow", "gilded", "flash", "veil", "veil_gilded", "veil_flash", "ghost_thing", "ghost_glow", "ground"]:
			var b := Bake.new()
			b.box(Vector3(.4, .4, .4), Color.WHITE, Vector3.ZERO)
			var m := b.node(self, Vector3(home.x + extra.size() * .3, .6, home.y))
			m.material_override = Bake.mat(kind)
			extra.append(m)
	var spots := [home]
	for r in world.gen.rooms:
		spots.append(Vector2(r.get_center()) + Vector2(.5, .5))
	for i in spots.size():
		var s: Vector2 = spots[i]
		Game.loading.reach(.7 + .3 * (i + 1) / spots.size())
		var a := deg_to_rad(PITCH)
		cam.position = Vector3(s.x, .4, s.y) + Vector3(0, sin(a), cos(a)) * DIST
		cam.rotation = Vector3(-a, 0, 0)
		_sight.look_from(s)
		_look = s
		for n in _actors:
			if not is_instance_valid(n) or not is_instance_valid(_actors[n]):  # online, one can die meanwhile
				continue
			var it := _actors[n] as Node3D
			it.visible = near((n as Node2D).global_position, 14.0)
		fx.tick(.016)
		fx.warm(s / S)
		_tick_lamps()
		fx.flush()
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for n in extra:
		n.queue_free()
	fx.clear()
	_look = Vector2.INF
	_doors_key = ""
	if not Net.online:
		get_tree().paused = paused
	_cover.queue_free()
	_cover = null
	Game.loading.close()


## Builds one more model, false once they're all done (their meshes are kept), so that none is made in the middle
## of a fight. The main menu already does it in the background (Loading).
static func warm_step() -> bool:
	if _jobs_n == 0:
		_jobs = _all_jobs()
		_jobs_n = _jobs.size()
	if _jobs.is_empty():
		return false
	(_jobs.pop_back() as Callable).call()
	return true


static func _all_jobs() -> Array[Callable]:
	var out: Array[Callable] = []
	for kind: String in Models.KINDS.keys() + Models.ZOMBIES:
		out.append(func() -> void:
			var n := Models._load(kind) if kind in Models.ZOMBIES else Models.make(kind)
			var parts := n.find_children("*", "MeshInstance3D", true, false)
			if kind not in Actor.TALL and parts.size() > 2:
				Welded.of(parts)
			n.free())
	for who in Models.HEROES:
		out.append(func() -> void: Models.hero(who).free())
	out.append(func() -> void:
		for made: Node in [Models.turret(false), Models.mine(false), Models.mirror()]:
			made.free())
	for icon in [0, 1, 2, 3, 4, 5, 6, 7, 10, 15, 18, 20]:
		out.append(func() -> void:
			var n := Node3D.new()
			Models.tool_mesh(n, Models.tool(icon))
			n.free())
	for id in ["bullet", "bile", "glob", "laser", "dart", "bone_arrow", "gold_arrow", "grenade", "hook", "cleaver"]:
		out.append(func() -> void: Fx3D.mesh(id))
	return out


## built during a ride that was cut short: the sight map never made it into the view
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_sight) and _sight.get_parent() == null:
		_sight.free()


func _exit_tree() -> void:
	if _cover != null:  # left while loading
		_cover.queue_free()
		_cover = null
		Game.loading.close()
		if not Net.online:
			get_tree().paused = false
