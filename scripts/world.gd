class_name World
extends Node2D
## One area of the ship (Dormitory, Laboratory, Prison or Cantina), set by `area`.
## Builds its procedural map, lighting, monsters, its boss, its computer and its subway
## station. Areas are kept alive by Game while you're elsewhere, so `arrive()` is called
## every time you get off the subway here.

const TILE := 16
const ZOOM := 1.5
const MAX_ENEMIES := 75
const MAX_DECALS := 250

# atlas columns in tiles.png
const T_GRATE := 4
const T_HAZARD := 5
const T_WALL_TOP := 6
const T_WALL_FACE: Array[int] = [7, 7, 7, 7, 7, 8, 8, 9, 10]
const T_PLATFORM := 14
const TILE_COUNT := 15
const DOG_PACKS := 2

@export var area := "dormitory"

var data: Dictionary  ## Game.AREAS[area]
var gen := MapGen.new()
var rng := RandomNumberGenerator.new()
var tilemap: TileMapLayer
var astar := AStarGrid2D.new()
var decals: Node2D
var entities: Node2D
var glow: CanvasLayer
var fog_layer: CanvasLayer
var fog_mat: ShaderMaterial
var hud: Hud
var camera: Camera2D
var player: Player
var station: Station
var enemies: Array[Enemy] = []
var terminals: Array[Terminal] = []
var active_boss: Enemy = null
var boss_name := ""
var state := "play"  # play | dead | won
var shake := 0.0
var hall_room := -1  ## cantina: the big hall whose zombies stay inside until you've entered it
var _decal_list: Array[Node2D] = []
var _cam_look := Vector2.ZERO
var _structures: Dictionary = {}  ## occultist builds by type -> Array[Node]
var _teleport_cd: Dictionary = {}  ## instance id -> msec when it may use a mirror again
var _fx_budget := 6  ## blood bursts allowed per frame (chainsaw hits many times a second)
var pings: Array[Dictionary] = []  ## minimap pings {pos, t, color}
var _visited := false
var _room_check := 0.0
var _event_t := 50.0  ## seconds until the next random event attempt

var tex := {
	"tiles": preload("res://assets/sprites/tiles.png"),
	"blood": preload("res://assets/sprites/blood.png"),
	"ichor": preload("res://assets/sprites/ichor.png"),
	"gibs": preload("res://assets/sprites/gibs.png"),
	"corpse": preload("res://assets/sprites/corpse.png"),
	"explosion": preload("res://assets/sprites/explosion.png"),
	"radial": preload("res://assets/sprites/light_radial.png"),
	"medpack": preload("res://assets/sprites/medpack.png"),
	"vent": preload("res://assets/sprites/vent.png"),
	"table": preload("res://assets/sprites/table.png"),
	"tank": preload("res://assets/sprites/tank.png"),
	"optable": preload("res://assets/sprites/optable.png"),
	"tray": preload("res://assets/sprites/tray.png"),
	"glass": preload("res://assets/sprites/glass.png"),
	"bars": preload("res://assets/sprites/bars.png"),
	"shackles": preload("res://assets/sprites/shackles.png"),
	"train": preload("res://assets/sprites/train.png"),
	"bunk": preload("res://assets/sprites/bunk.png"),
	"locker": preload("res://assets/sprites/locker.png"),
}


func _ready() -> void:
	data = Game.AREAS[area]
	if Game.run_seed == 0:
		Game.reset_run()
	var seed_value := hash(str(Game.run_seed) + area)
	rng.seed = seed_value
	gen.generate(seed_value, data["gen"])
	_build_layers()
	_build_tiles()
	_build_astar()
	_spawn_player()
	_spawn_station()
	_spawn_terminal_and_boss()
	_spawn_population()
	_spawn_props()


func _enter_tree() -> void:
	if not Game.leveled_up.is_connected(_on_level_up):
		Game.leveled_up.connect(_on_level_up)


func _exit_tree() -> void:
	if Game.leveled_up.is_connected(_on_level_up):
		Game.leveled_up.disconnect(_on_level_up)


## Called by Game every time the player gets off the subway here.
func arrive() -> void:
	state = "play"
	if not Game.player_state.is_empty():
		player.import_state(Game.player_state)
	player.global_position = station.arrival_point()
	player.velocity = Vector2.ZERO
	camera.position = player.position
	camera.make_current()
	camera.reset_smoothing()
	Sfx.ambient(true)
	Game.say(str(data["name"]), Color(0.75, 0.8, 0.85))
	if not _visited:
		_visited = true
		var left := Game.AREA_ORDER.size() - Game.online_count()
		await get_tree().create_timer(2.5).timeout
		if is_inside_tree() and state == "play":
			Game.say("REBOOT THIS AREA'S COMPUTER  ·  %d LEFT  ·  %s LOCATOR" % [left, Game.btn_for("locator")],
				Color(0.6, 0.9, 1.0))


# ------------------------------------------------------------------ build
func _build_layers() -> void:
	var cm := CanvasModulate.new()
	cm.color = data["tint"]
	add_child(cm)

	tilemap = TileMapLayer.new()
	tilemap.z_index = -20
	add_child(tilemap)

	decals = Node2D.new()
	decals.z_index = -10
	add_child(decals)

	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)

	fog_layer = CanvasLayer.new()
	fog_layer.layer = 1
	add_child(fog_layer)
	var fog := ColorRect.new()
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = preload("res://shaders/fog.gdshader")
	var fc: Color = data["fog"]
	fog_mat.set_shader_parameter("fog_color", Vector3(fc.r, fc.g, fc.b))
	fog.material = fog_mat
	fog_layer.add_child(fog)

	glow = CanvasLayer.new()  # unlit, drawn in world space above the fog
	glow.layer = 2
	glow.follow_viewport_enabled = true
	add_child(glow)

	camera = Camera2D.new()
	camera.zoom = Vector2(ZOOM, ZOOM)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MapGen.W * TILE
	camera.limit_bottom = MapGen.H * TILE
	add_child(camera)

	hud = Hud.new()
	hud.world = self
	add_child(hud)


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_occlusion_layer()
	var src := TileSetAtlasSource.new()
	src.texture = tex["tiles"]
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var h := TILE / 2.0
	var full := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	# face tiles only block light in their top strip so the lit face stays visible
	var top := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + 5), Vector2(-h, -h + 5)])
	for i in TILE_COUNT:
		var coords := Vector2i(i, 0)
		src.create_tile(coords)
		if i < T_WALL_TOP or i > 10:
			continue
		var td := src.get_tile_data(coords, 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, full)
		var occ := OccluderPolygon2D.new()
		occ.polygon = full if i == T_WALL_TOP else top
		td.add_occluder_polygon(0)
		td.set_occluder_polygon(0, 0, occ)
	return ts


func _build_tiles() -> void:
	tilemap.tile_set = _build_tileset()
	var floors: Array = data["floor"]
	for y in MapGen.H:
		for x in MapGen.W:
			var c := Vector2i(x, y)
			var v := gen.cell(x, y)
			if v == MapGen.ROOM:
				tilemap.set_cell(c, 0, Vector2i(int(floors[rng.randi() % floors.size()]), 0))
			elif v == MapGen.CORR:
				tilemap.set_cell(c, 0, Vector2i(T_GRATE, 0))
			elif gen.is_wall(x, y):
				if gen.is_floor(x, y + 1):
					tilemap.set_cell(c, 0, Vector2i(T_WALL_FACE[rng.randi() % T_WALL_FACE.size()], 0))
				else:
					tilemap.set_cell(c, 0, Vector2i(T_WALL_TOP, 0))
	# the cantina's side rooms (kitchens, storage) keep metal plates; only the hall is checkered
	if area == "cantina":
		for i in gen.rooms.size():
			if i == gen.terminal_rooms[0]:
				continue
			var r := gen.rooms[i]
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if gen.cell(x, y) == MapGen.ROOM:
						tilemap.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi() % 3, 0))


## random spot in a random room: where dog packs wander to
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


## random floor cell inside a room, away from its walls
func random_cell_in_room(i: int, margin: int = 1) -> Vector2i:
	var r := gen.rooms[i]
	return Vector2i(rng.randi_range(r.position.x + margin, r.end.x - 1 - margin),
		rng.randi_range(r.position.y + margin, r.end.y - 1 - margin))


func _spawn_player() -> void:
	player = Player.new()
	player.world = self
	player.position = cell_center(gen.rooms[gen.start_room].get_center())
	entities.add_child(player)


## The start room is the subway station: platform floor, a parked car and the route console.
func _spawn_station() -> void:
	var r := gen.rooms[gen.start_room]
	for x in range(r.position.x, r.end.x):  # platform edge along the north wall
		tilemap.set_cell(Vector2i(x, r.position.y), 0, Vector2i(T_PLATFORM, 0))
		tilemap.set_cell(Vector2i(x, r.position.y + 1), 0, Vector2i(T_PLATFORM, 0))
	var car := Sprite2D.new()
	car.texture = tex["train"]
	car.position = cell_center(Vector2i(r.get_center().x, r.position.y)) + Vector2(0, -6)
	decals.add_child(car)
	station = Station.new()
	station.world = self
	station.position = cell_center(Vector2i(r.position.x + 1, r.position.y + 1)) + Vector2(0, 6)
	entities.add_child(station)
	var l := PointLight2D.new()
	l.texture = tex["radial"]
	l.texture_scale = 0.8
	l.color = Color(0.6, 0.8, 1.0)
	l.energy = 0.8
	l.position = car.position
	add_child(l)


## The area's computer sits against the north wall of the computer room, guarded by
## the boss (never locked: the boss itself is the obstacle). The cantina has no boss.
func _spawn_terminal_and_boss() -> void:
	var ri: int = gen.terminal_rooms[0]
	var r := gen.rooms[ri]
	var c := Vector2i(r.get_center().x, r.position.y)
	for dx in range(-1, 2):  # hazard floor around the console
		for dy in range(0, 2):
			tilemap.set_cell(c + Vector2i(dx, dy), 0, Vector2i(T_HAZARD, 0))
	var t := Terminal.new()
	t.world = self
	t.position = cell_center(c) + Vector2(0, 6)
	entities.add_child(t)
	terminals.append(t)
	var arena := room_rect_px(ri).grow(-20)
	var at := cell_center(r.get_center() + Vector2i(0, 2))
	match str(data["boss"]):
		"meatbag":
			var b := Boss.new()
			b.world = self
			b.arena = arena
			b.position = at
			add_enemy(b)
		"banshee":
			var b := Banshee.new()
			b.make_boss()
			b.world = self
			b.position = at
			b.leashed = true
			b.home = arena
			add_enemy(b)
		"prisoner":
			var b := Prisoner.new()
			b.make_boss()
			b.world = self
			b.position = at
			b.leashed = true
			b.home = arena
			add_enemy(b)
		_:
			hall_room = ri


# ------------------------------------------------------------------ population (themed per area)
func _spawn_population() -> void:
	match area:
		"dormitory":
			_populate_dormitory()
		"laboratory":
			_populate_laboratory()
		"prison":
			_populate_prison()
		"cantina":
			_populate_cantina()
	_spawn_stragglers(5 if area != "cantina" else 2)


## rooms other than the station and the computer room
func _free_rooms() -> Array[int]:
	var out: Array[int] = []
	for i in gen.rooms.size():
		if i != gen.start_room and not (i in gen.terminal_rooms):
			out.append(i)
	return out


## Dormitory: bunk rooms with lockers, lone shamblers, dog packs.
func _populate_dormitory() -> void:
	for i in _free_rooms():
		for k in rng.randi_range(2, 4):
			_prop(tex["bunk"], cell_center(random_cell_in_room(i, 1)), Vector2(0, -4), true)
		for k in rng.randi_range(0, 2):
			_prop(tex["locker"], cell_center(random_cell_in_room(i, 1)), Vector2(0, -8), true)
		for k in rng.randi_range(1, 3):
			_spawn_enemy_at_cell(random_cell_in_room(i), "zombie")
	_spawn_packs(DOG_PACKS)


## Laboratory: tanks, operating tables, green glow. Escaped experiments: undead babies
## in groups, a couple of mutated hounds, a few zombies.
func _populate_laboratory() -> void:
	var rooms := _free_rooms()
	for i in rooms:
		_lab_dressing(i)
		var roll := rng.randf()
		if roll < 0.45:
			for k in rng.randi_range(3, 5):
				var b := _spawn_enemy_at_cell(random_cell_in_room(i), "baby")
				if b:
					b.aggro = false  # they wait in the dark until they notice you
		elif roll < 0.7:
			_spawn_enemy_at_cell(random_cell_in_room(i), "zombie")
	for k in 2:
		if rooms.size() > 0:
			_spawn_enemy_at_cell(random_cell_in_room(rooms[rng.randi() % rooms.size()]), "mutant")
	_lab_dressing(gen.terminal_rooms[0])


func _lab_dressing(i: int) -> void:
	var r := gen.rooms[i]
	var used: Array[int] = []
	for k in rng.randi_range(2, 4):  # tanks against the north wall
		var x := rng.randi_range(r.position.x + 1, r.end.x - 2)
		if x in used:
			continue
		used.append(x)
		var tank := _prop(tex["tank"], cell_center(Vector2i(x, r.position.y)) + Vector2(0, 4), Vector2(0, -12), true)
		tank.hframes = 2
		tank.frame = 1 if rng.randf() < 0.4 else 0
		if tank.frame == 1:  # shattered: glass and fluid on the floor
			var g := Sprite2D.new()
			g.texture = tex["glass"]
			g.position = tank.position + Vector2(rng.randf_range(-6, 6), rng.randf_range(8, 14))
			add_decal(g)
			spawn_blood_decal(g.position, true)
		if k == 0:  # eerie green glow
			var l := PointLight2D.new()
			l.texture = tex["radial"]
			l.texture_scale = 0.35
			l.color = Color(0.4, 1.0, 0.55)
			l.energy = 0.8
			l.position = tank.position + Vector2(0, -10)
			add_child(l)
	for k in rng.randi_range(0, 2):
		var t := _prop(tex["optable"], cell_center(random_cell_in_room(i, 2)), Vector2(0, -6), true)
		var tray := Sprite2D.new()
		tray.texture = tex["tray"]
		tray.position = t.position + Vector2(rng.randf_range(16, 20) * (1.0 if rng.randf() < 0.5 else -1.0), 4)
		add_decal(tray)
		for n in 2:
			spawn_blood_decal(t.position + Vector2(rng.randf_range(-12, 12), rng.randf_range(2, 10)), false)


## Prison: cells (small rooms) with bars and shackles, inmates (zombies), dog packs.
func _populate_prison() -> void:
	for i in gen.rooms.size():
		_prison_dressing(i)
	for i in _free_rooms():
		for k in rng.randi_range(1, 2):
			_spawn_enemy_at_cell(random_cell_in_room(i), "zombie")
	_spawn_packs(DOG_PACKS)


func _prison_dressing(i: int) -> void:
	var r := gen.rooms[i]
	for x in range(r.position.x, r.end.x):
		if gen.is_wall(x, r.position.y - 1) and gen.is_floor(x, r.position.y):
			var bars := Sprite2D.new()
			bars.texture = tex["bars"]
			bars.position = cell_center(Vector2i(x, r.position.y - 1))
			decals.add_child(bars)
	for k in rng.randi_range(0, 2):
		var s := Sprite2D.new()
		s.texture = tex["shackles"]
		s.position = cell_center(random_cell_in_room(i))
		add_decal(s)


## Cantina: the great hall is packed with zombies around tables (and 3 med packs).
## They don't leave the hall until you've stepped into it. Side rooms are quieter.
func _populate_cantina() -> void:
	var hall := gen.terminal_rooms[0]
	var home := room_rect_px(hall).grow(-6)
	for k in rng.randi_range(9, 12):
		var t := _prop(tex["table"], cell_center(random_cell_in_room(hall, 3)), Vector2(0, -6), true)
		for z in rng.randi_range(2, 3):
			var e := spawn_enemy(t.position + Vector2(rng.randf_range(-16, 16),
				(1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(10, 16)), "zombie")
			if e:
				e.leashed = true
				e.home = home
				e.home_room = hall
	for k in 3:
		spawn_medpack(cell_center(random_cell_in_room(hall, 2)))
	for i in _free_rooms():
		for k in rng.randi_range(0, 2):
			_spawn_enemy_at_cell(random_cell_in_room(i), "zombie")
	_spawn_packs(1)


func _prop(texture: Texture2D, pos: Vector2, offset: Vector2, solid_look: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.offset = offset
	s.position = pos
	if solid_look:
		entities.add_child(s)  # y-sorted with the characters
	else:
		add_decal(s)
	return s


func _spawn_packs(count: int) -> void:
	var rooms := _free_rooms().filter(func(i: int) -> bool: return gen.room_dist(i) > 25)
	if rooms.is_empty():
		rooms = _free_rooms()
	for k in mini(count, rooms.size()):
		_spawn_dog_pack(rooms[rng.randi() % rooms.size()])


## a few stragglers in corridors, never right next to the station
func _spawn_stragglers(count: int) -> void:
	var start := gen.rooms[gen.start_room]
	var placed := 0
	var tries := 0
	while placed < count and tries < 2000:
		tries += 1
		var x := rng.randi_range(1, MapGen.W - 2)
		var y := rng.randi_range(1, MapGen.H - 2)
		if gen.cell(x, y) != MapGen.CORR or gen.dist[gen.idx(x, y)] < 16:
			continue
		if start.grow(4).has_point(Vector2i(x, y)):
			continue
		_spawn_enemy_at_cell(Vector2i(x, y), "zombie")
		placed += 1


func _spawn_dog_pack(room_i: int) -> void:
	var c := random_cell_in_room(room_i, 1)
	var pack: Array[Dog] = []
	for k in 3:
		var d := _spawn_enemy_at_cell(c, "dog") as Dog
		if d:
			pack.append(d)
	for k in pack.size():
		pack[k].pack = pack
		pack[k].leader = pack[0]
		pack[k].pack_offset = Vector2.from_angle(TAU * k / 3.0) * 14.0 if k > 0 else Vector2.ZERO


func _spawn_enemy_at_cell(c: Vector2i, kind: String) -> Enemy:
	return spawn_enemy(cell_center(c) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)), kind)


func spawn_enemy(pos: Vector2, kind: String) -> Enemy:
	if enemies.size() >= MAX_ENEMIES:
		return null
	var e: Enemy
	match kind:
		"dog":
			e = Dog.new()
		"mutant":
			var d := Dog.new()
			d.make_mutant()
			e = d
		"baby":
			e = Baby.new()
		"banshee":
			e = Banshee.new()
		"prisoner":
			e = Prisoner.new()
		_:
			e = Zombie.new()
	e.world = self
	e.position = pos
	add_enemy(e)
	return e


func add_enemy(e: Enemy) -> void:
	enemies.append(e)
	entities.add_child(e)


func _spawn_props() -> void:
	# med packs
	var rooms_left := _free_rooms()
	rooms_left.shuffle()
	for k in mini(6, rooms_left.size()):
		spawn_medpack(cell_center(random_cell_in_room(rooms_left[k])))
	# dead crew & lamps
	var lamps: Array = data["lamps"]
	for i in gen.rooms.size():
		if i != gen.start_room and rng.randf() < 0.35:
			var s := Sprite2D.new()
			s.texture = tex["corpse"]
			s.position = cell_center(random_cell_in_room(i))
			s.flip_h = rng.randf() < 0.5
			add_decal(s)
			for b in 3:
				spawn_blood_decal(s.position + Vector2(rng.randf_range(-10, 10), rng.randf_range(-6, 6)), false)
		if rng.randf() < 0.6:
			_spawn_lamp(i, lamps[rng.randi() % lamps.size()])


func _spawn_lamp(room_i: int, color: Color) -> void:
	var r := gen.rooms[room_i]
	var l := Flicker.new()
	l.texture = tex["radial"]
	l.texture_scale = rng.randf_range(0.45, 0.7)
	l.color = color
	l.energy = 0.9
	l.shadow_enabled = false  # perf
	l.position = cell_center(Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), r.position.y)) + Vector2(0, 4)
	add_child(l)


func spawn_medpack(pos: Vector2) -> void:
	var m := Medpack.new()
	m.world = self
	m.texture = tex["medpack"]
	m.position = pos
	entities.add_child(m)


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


static func _seg_dist(a: Vector2, b: Vector2, p: Vector2) -> Vector2:
	## returns (distance, t along segment)
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return Vector2((a + ab * t).distance_to(p), t)


func enemy_on_segment(a: Vector2, b: Vector2) -> Enemy:
	var best: Enemy = null
	var best_t := 2.0
	for e: Enemy in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var r := _seg_dist(a, b, e.global_position)
		if r.x <= e.hurt_radius and r.y < best_t:
			best_t = r.y
			best = e
	return best


func player_on_segment(a: Vector2, b: Vector2, radius: float) -> bool:
	return not player.dead and _seg_dist(a, b, player.global_position).x <= radius


## gunfire wakes up nearby monsters
func make_noise(pos: Vector2, radius: float) -> void:
	for e: Enemy in enemies:
		if not e.dead and not (e is Boss) and e.global_position.distance_to(pos) < radius:
			e.alert()


# ------------------------------------------------------------------ spawns used by actors
func spawn_bullet(ground_pos: Vector2, dir: Vector2, speed: float, dmg: float, life: float,
		team: int, knock: float = 30.0, texture_name: String = "bullet", height: float = 11.0) -> void:
	var b := Bullet.new()
	b.world = self
	b.ground = ground_pos
	b.vel = dir * speed
	b.dmg = dmg
	b.life = life
	b.team = team
	b.knock = knock
	b.height = height
	b.texture = load("res://assets/sprites/%s.png" % texture_name)
	glow.add_child(b)


func spawn_grenade(ground_pos: Vector2, dir: Vector2, w: Dictionary) -> void:
	var g := Grenade.new()
	g.world = self
	var target := ground_pos + dir * float(w["range"])
	g.from = ground_pos
	g.to = ray_end(ground_pos, target) - dir * 6.0
	g.fuse = w["fuse"]
	g.radius = w["radius"]
	g.dmg = w["dmg"]
	glow.add_child(g)


## throw a grenade at a chosen landing spot (stops short of walls)
func spawn_grenade_at(ground_pos: Vector2, target: Vector2, w: Dictionary) -> void:
	var g := Grenade.new()
	g.world = self
	var dir := (target - ground_pos).normalized()
	g.from = ground_pos
	g.to = ray_end(ground_pos, target) - dir * 6.0
	g.fuse = w["fuse"]
	g.radius = w["radius"]
	g.dmg = w["dmg"]
	glow.add_child(g)


func explode(pos: Vector2, radius: float, dmg: float) -> void:
	Sfx.play_at("explosion", pos, 2.0)
	add_shake(7.0)
	make_noise(pos, 400.0)
	var fx := AnimatedFx.new()
	fx.setup(tex["explosion"], 6, 0.07)
	fx.position = pos + Vector2(0, -8)
	glow.add_child(fx)
	var l := PointLight2D.new()
	l.texture = tex["radial"]
	l.texture_scale = 1.1
	l.color = Color(1.0, 0.6, 0.25)
	l.energy = 2.5
	l.position = pos
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "energy", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	var scorch := Sprite2D.new()
	scorch.texture = tex["radial"]
	scorch.modulate = Color(0, 0, 0, 0.55)
	scorch.scale = Vector2(0.2, 0.14)
	scorch.position = pos
	add_decal(scorch)
	for e: Enemy in enemies.duplicate():
		if e.dead:
			continue
		var d := e.global_position.distance_to(pos)
		if d <= radius + e.hurt_radius * 0.5 and has_los(pos, e.global_position):
			var k := 1.0 - clampf(d / (radius + 1.0), 0.0, 1.0) * 0.5
			e.take_damage(dmg * k, (e.global_position - pos).normalized(), 160.0)


## Melee hit on every monster within reach and inside the arc (360 = all around).
## Returns how many were hit.
func melee(origin: Vector2, dir: Vector2, reach: float, arc_deg: float, dmg: float,
		knockback: float, stun: float) -> int:
	var hits := 0
	var half := deg_to_rad(arc_deg) / 2.0
	for e: Enemy in enemies.duplicate():
		if e.dead:
			continue
		var to := e.global_position - origin
		var d := to.length()
		if d > reach + e.hurt_radius:
			continue
		if arc_deg < 360.0 and d > 4.0 and absf(dir.angle_to(to)) > half:
			continue
		if not has_los(origin, e.global_position):
			continue
		if stun > 0.0:
			e.stun_for(stun)
		e.take_damage(dmg, to.normalized() if d > 0.1 else dir, knockback)
		hits += 1
	return hits


func structure_list(what: String) -> Array:
	var list: Array = []
	for node in _structures.get(what, []):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			list.append(node)
	_structures[what] = list
	return list


func structure_count(what: String) -> int:
	return structure_list(what).size()


## false (with a message) when a limited structure is at its cap and doesn't replace the oldest
func can_place(w: Dictionary) -> bool:
	var cap := int(w.get("max", 0))
	if cap <= 0 or w.get("replace", false) or structure_count(str(w["what"])) < cap:
		return true
	Game.say("MAX %d %sS" % [cap, str(w["name"])], Color(1.0, 0.6, 0.5))
	Sfx.play("denied", -4.0, 0.0)
	return false


## Occultist: build a shrine / trap / fountain / mirror at pos.
func place_structure(w: Dictionary, pos: Vector2) -> void:
	var what := str(w["what"])
	var list := structure_list(what)
	var cap := int(w.get("max", 0))
	while cap > 0 and list.size() >= cap:  # mirrors: the oldest one goes
		var old: Node = list.pop_front()
		old.queue_free()
	var n: Node2D
	match what:
		"shrine":
			var sh := BatShrine.new()
			sh.world = self
			sh.hp = float(w["hp"])
			sh.max_bats = int(w["bats"])
			sh.bat_dmg = float(w["dmg"])
			sh.bat_hp = float(w["bat_hp"])
			n = sh
			entities.add_child(sh)
		"trap":
			var t := SpikeTrap.new()
			t.world = self
			t.slow_time = float(w["slow_time"])
			n = t
			decals.add_child(t)
		"fountain":
			var f := HealFountain.new()
			f.world = self
			f.radius = float(w["radius"])
			f.heal_every = float(w["heal_every"])
			n = f
			entities.add_child(f)
		"mirror":
			var m := Mirror.new()
			m.world = self
			n = m
			entities.add_child(m)
	if n:
		n.global_position = pos
		list.append(n)
		spawn_spark(pos + Vector2(0, -4))
	_structures[what] = list


## closest bat shrine or snare trap near a monster, for monsters to attack instead of the player
func structure_target(pos: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := radius
	for what in ["shrine", "trap"]:
		for node in structure_list(what):
			var n := node as Node2D
			if n == null or bool(n.get("dead")):
				continue
			var d := n.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = n
	return best


func other_mirror(m: Mirror) -> Mirror:
	for node in structure_list("mirror"):
		if node != m:
			return node as Mirror
	return null


func can_teleport(b: Node) -> bool:
	return Time.get_ticks_msec() >= int(_teleport_cd.get(b.get_instance_id(), 0))


func mark_teleported(b: Node) -> void:
	_teleport_cd[b.get_instance_id()] = Time.get_ticks_msec() + 1000


## Bruiser aspiration: yank every (non-boss) monster in range right next to `center`.
func vacuum(center: Vector2, radius: float, stun: float) -> int:
	var n := 0
	for e: Enemy in enemies:
		if e.dead or e.heavy:
			continue
		var to := center - e.global_position
		var d := to.length()
		if d > radius or d < 1.0 or not has_los(center, e.global_position):
			continue
		# knockback decays at 700 px/s², so this speed stops it ~18 px from the centre
		e.knock = to / d * sqrt(2.0 * 700.0 * maxf(d - 18.0, 0.0))
		e.stun_for(stun)
		n += 1
	return n


## minimap event marker (e.g. a snare catching something)
func minimap_ping(pos: Vector2, color: Color) -> void:
	pings.append({"pos": pos, "t": 0.0, "color": color})
	Sfx.play("ping", -10.0, 0.0)


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func add_decal(n: Node2D) -> void:
	decals.add_child(n)
	_decal_list.append(n)
	if _decal_list.size() > MAX_DECALS:
		var old: Node2D = _decal_list.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func spawn_blood_decal(pos: Vector2, green: bool) -> void:
	var s := Sprite2D.new()
	s.texture = tex["ichor"] if green else tex["blood"]
	s.hframes = 2 if green else 4
	s.frame = rng.randi() % s.hframes
	s.position = pos
	s.rotation = rng.randf() * TAU
	add_decal(s)


func spawn_blood(pos: Vector2, dir: Vector2, amount: int, green: bool = false) -> void:
	if _fx_budget <= 0:
		return
	_fx_budget -= 1
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 0.95
	p.direction = dir if dir != Vector2.ZERO else Vector2.UP
	p.spread = 40.0 if dir != Vector2.ZERO else 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 130.0
	p.damping_min = 160.0
	p.damping_max = 260.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.color = Color(0.45, 0.7, 0.15) if green else Color(0.55, 0.05, 0.06)
	p.position = pos + Vector2(0, -8)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)
	spawn_blood_decal(pos + dir * rng.randf_range(4, 14), green)


func spawn_gibs(pos: Vector2, count: int, green: bool = false) -> void:
	for i in count:
		var g := Sprite2D.new()
		g.texture = tex["gibs"]
		g.hframes = 4
		g.frame = rng.randi() % 4
		if green:
			g.modulate = Color(0.7, 1.0, 0.5)
		g.position = pos + Vector2(0, -8)
		add_decal(g)
		var target := pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8, 30)
		var tw := g.create_tween().set_parallel(true)
		tw.tween_property(g, "position", target, 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "rotation", rng.randf_range(-6, 6), 0.35)
	for i in count / 2:
		spawn_blood_decal(pos + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)), green)


func spawn_spark(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 5
	p.lifetime = 0.2
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.color = Color(1.0, 0.85, 0.4)
	p.position = pos
	glow.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.5).timeout.connect(p.queue_free)


# ------------------------------------------------------------------ flow
func on_enemy_died(e: Enemy) -> void:
	enemies.erase(e)
	if e == active_boss:
		active_boss = null


func on_boss_awake(b: Enemy, display_name: String) -> void:
	active_boss = b
	boss_name = display_name


func on_terminal_online() -> void:
	Game.terminals_online[area] = true
	var n := Game.online_count()
	if n >= Game.AREA_ORDER.size():
		_win()
	else:
		Game.say("COMPUTER ONLINE  %d / %d  —  TAKE THE SUBWAY" % [n, Game.AREA_ORDER.size()], Color(0.5, 1.0, 0.8))


## Locator: path to this area's computer, or to the subway once it's online.
func show_locator() -> void:
	var target := station.global_position + Vector2(0, 10)
	if terminals.size() > 0 and terminals[0].state != Terminal.ONLINE:
		target = terminals[0].global_position + Vector2(0, 10)
	var path := find_path(player.global_position, target)
	if path.is_empty():
		return
	Sfx.play("beep", -4.0, 0.0)
	var lp := LocatorPath.new()
	lp.points = path
	glow.add_child(lp)


func on_player_dead() -> void:
	state = "dead"
	Sfx.play("roar", -4.0)
	await get_tree().create_timer(1.6).timeout
	hud.show_end(false)


func _win() -> void:
	state = "won"
	Sfx.play("online", 2.0, 0.0)
	Game.say("ALL COMPUTERS ONLINE — EVAC SIGNAL SENT", Color(0.6, 1.0, 0.8))
	for e: Enemy in enemies.duplicate():
		if not e.dead:
			e.take_damage(9999.0, Vector2.ZERO, 0.0)
	await get_tree().create_timer(2.5).timeout
	hud.show_end(true)


func _on_level_up(lv: int) -> void:
	if not is_inside_tree():
		return
	var w: Dictionary = Game.tools()[lv - 1]
	Sfx.play("levelup", 0.0, 0.0)
	Game.say("LEVEL %d — %s UNLOCKED  (%s / %s)" % [lv, w["name"], Game.btn_for("prev_weapon"),
		Game.btn_for("next_weapon")], Color(1.0, 0.85, 0.4))


## cantina: once you step into the hall, its zombies may follow you anywhere
func _tick_rooms(delta: float) -> void:
	_room_check -= delta
	if _room_check > 0.0 or hall_room < 0:
		return
	_room_check = 0.3
	var c := Vector2i((player.global_position / TILE).floor())
	if gen.room_at(c.x, c.y) == hall_room:
		for e: Enemy in enemies:
			if e.home_room == hall_room:
				e.leashed = false
		hall_room = -1


## Random scripted scares. For now: a vent bursts open in the corridor you're in
## and a mutated hound charges out of it.
func _tick_events(delta: float) -> void:
	_event_t -= delta
	if _event_t > 0.0:
		return
	if _vent_burst():
		_event_t = rng.randf_range(70.0, 120.0)
	else:
		_event_t = 3.0  # not in a corridor right now; try again soon


func _vent_burst() -> bool:
	var pc := Vector2i((player.global_position / TILE).floor())
	if gen.cell(pc.x, pc.y) != MapGen.CORR:
		return false
	for attempt in 40:
		var c := pc + Vector2i(rng.randi_range(-11, 11), rng.randi_range(-11, 11))
		var dist := Vector2(c - pc).length()
		if dist < 5.0 or dist > 11.0 or not gen.is_wall(c.x, c.y):
			continue
		for o in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var n: Vector2i = c + o
			if gen.cell(n.x, n.y) != MapGen.CORR:
				continue
			var spawn := cell_center(n)
			if not has_los(player.global_position, spawn):
				continue
			var v := Sprite2D.new()
			v.texture = tex["vent"]
			v.position = cell_center(c)
			v.rotation = Vector2(o).angle() - PI / 2.0
			decals.add_child(v)
			spawn_spark(cell_center(c))
			spawn_spark(cell_center(c) + Vector2(4, -4))
			Sfx.play("clank", 2.0, 0.0)
			Sfx.play("bark", 0.0, 0.0)
			add_shake(3.0)
			var dog := spawn_enemy(spawn, "mutant")
			if dog:
				dog.alert()
			return true
	return false


func _process(delta: float) -> void:
	if state == "play":
		Game.run_time += delta
	if player:
		Sfx.listener = player.global_position
		var look := player.aim * 28.0 if not player.dead else Vector2.ZERO
		_cam_look = _cam_look.lerp(look, minf(1.0, delta * 4.0))
		camera.position = camera.position.lerp(player.global_position + _cam_look + Vector2(0, -10), minf(1.0, delta * 9.0))
	for i in range(pings.size() - 1, -1, -1):
		pings[i]["t"] = float(pings[i]["t"]) + delta
		if float(pings[i]["t"]) > 2.0:
			pings.remove_at(i)
	_fx_budget = 6
	if state == "play" and player and not player.dead:
		_tick_rooms(delta)
		_tick_events(delta)
	shake = maxf(0.0, shake - delta * 18.0)
	camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	var view := get_viewport().get_visible_rect().size / ZOOM
	fog_mat.set_shader_parameter("cam_pos", camera.get_screen_center_position())
	fog_mat.set_shader_parameter("view_size", view)
	var hurt := 0.0
	if player:
		hurt = clampf(player.hurt_flash * 2.5, 0.0, 1.0)
		if not player.dead and player.hp <= player.max_hp * 0.3:
			hurt = maxf(hurt, 0.25 + 0.15 * sin(Time.get_ticks_msec() / 160.0))
	fog_mat.set_shader_parameter("hurt", hurt)
