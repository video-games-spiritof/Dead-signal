class_name World
extends Node2D
## One area of the ship (Dormitory, Laboratory, Prison, Cantina, Junkyard, Bridge, Asylum or Crypt),
## set by `area`.
## Builds its map (ShipMaps), lighting, monsters, its boss, its computer and its subway
## station. Areas are kept alive by Game while nobody is there.
## Multiplayer: on the host this is the real simulation (any number of players);
## on a client it's a `puppet` copy driven by Net (snapshots + events + dump).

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
const T_OIL := 20  ## Junkyard: oil slick (the Oil Pits)
const T_JUNK_FENCE: Array[int] = [22, 22, 22, 23]  ## Junkyard: rusty sheet-metal fence (wall faces)
const TILE_COUNT := 24
## physics layer of "bullet cover": shapes that only stop shots (Bullet), matching how tall props look
const LAYER_BULLET_COVER := 32
const LAYER_LOW := 64  ## low props (chairs, candles...): in the way of feet, not of shots or sight
const DOG_PACKS := 2

@export var area := "dormitory"
var puppet := false  ## client copy: no simulation, mirrors the host

## every player standing in this area; `player` is the one the camera / HUD follow
var players: Array[Player] = []
var events: Array = []  ## host: things that happened this frame, sent to clients by Net
var enemy_by_id: Dictionary = {}
var med_by_id: Dictionary = {}
var struct_by_id: Dictionary = {}
var bat_by_id: Dictionary = {}
var melee_kills := 0  ## set by melee()
var _next_id := 0
var _built := false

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
var attacker := 0  ## peer whose attack is being resolved (0 = nobody's): damage deals, kills, noise
var station: Station
var enemies: Array[Enemy] = []
var terminals: Array[Terminal] = []
var relic: Relic = null  ## hidden team bonus (every area but the dormitory)
var res_stone: ResStone = null  ## Crypt only: brings a dead teammate back, once
var locked_doors: Array[LockedDoor] = []
var key_items: Array[KeyItem] = []
var safe: Safe = null  ## Cantina and Bridge
var half_key: HalfKey = null  ## Crypt and Junkyard
var _keep_clear: Array[Vector2i] = []  ## cells random furniture stays away from (computer, keys, relic...)
var _spawned: Array[bool] = []  ## per zone (MapGen.zones): its monsters are out
var _vents: Array[Dictionary] = []  ## hounds waiting for their moment: {"t", "n", "peer"}
var _vents_used: Array[int] = []
var merchant: Merchant = null  ## the devil deal merchant (3 areas per run, Game.merchant_areas)
var merchant_room := -1
var vault_room := -1  ## the Dormitory vault (RoomTemplates.VAULTS), sealed until the disks open it
var vault_door: VaultDoor = null
var dark := false  ## the pale rider put the lights out (synced): only flashlights are left
var _cm: CanvasModulate
var active_boss: Enemy = null
## the boss of this area's boss room and the shutters on that room's entrances (BossDoor): they
## lock DOOR_LOCK_DELAY s after a player walks in (if still inside) and open again once nobody
## living is inside or the boss is dead
const DOOR_LOCK_DELAY := 3.0
const DOOR_ALLY_WAIT := 1.0  ## a teammate waiting this long outside a locked shutter gets it opened
var room_boss: Enemy = null
var cleaver: ThrownCleaver = null  ## the Prisoner's, while it's out of his hand
var boss_doors: Array[BossDoor] = []
var boss_room_rect := Rect2()
var doors_locked := false
var _inside_t := 0.0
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
	"junk_car": preload("res://assets/sprites/junk_car.png"),
	"car_stack": preload("res://assets/sprites/car_stack.png"),
	"tires": preload("res://assets/sprites/tires.png"),
	"scrap_heap": preload("res://assets/sprites/scrap_heap.png"),
	"rust_drum": preload("res://assets/sprites/rust_drum.png"),
	"workbench": preload("res://assets/sprites/workbench.png"),
	"console": preload("res://assets/sprites/console.png"),
	"chair": preload("res://assets/sprites/chair.png"),
	"crate": preload("res://assets/sprites/crate.png"),
	"hbed": preload("res://assets/sprites/hbed.png"),
	"wheelchair": preload("res://assets/sprites/wheelchair.png"),
	"sarcophagus": preload("res://assets/sprites/sarcophagus.png"),
	"candles": preload("res://assets/sprites/candles.png"),
	"bones": preload("res://assets/sprites/bones.png"),
	"cryo_pod": preload("res://assets/sprites/cryo_pod.png"),
	"counter": preload("res://assets/sprites/counter.png"),
	"shelf": preload("res://assets/sprites/shelf.png"),
	"pew": preload("res://assets/sprites/pew.png"),
	"pillar": preload("res://assets/sprites/pillar.png"),
}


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
	_apply_stamps()
	_spawn_doors()
	_spawn_items()
	_spawn_boss()
	_spawn_vault()
	_spawn_merchant()
	for n: Node in [station, relic, safe, res_stone, merchant] + terminals:
		_block_body(n)
	_dress_rooms()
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


## The area became the displayed one (camera, ambience, name).
func on_shown() -> void:
	camera.make_current()
	if player:
		camera.position = player.position
	camera.reset_smoothing()
	Sfx.ambient(true)
	Game.say(str(data["name"]), Color(0.75, 0.8, 0.85))


## Host: a player gets off the subway here (`state` carries health / ammo between areas).
func add_player(peer: int, char_id: String, state: Dictionary) -> Player:
	var p := Player.new()
	p.world = self
	p.peer_id = peer
	p.char_id = char_id
	p.position = station.arrival_point() + Vector2(players.size() * 12, 0)
	entities.add_child(p)
	players.append(p)
	if not state.is_empty():
		p.import_state(state)
	if peer == Net.my_id and not _visited:
		_visited = true
		_first_visit_hint()
	return p


func _first_visit_hint() -> void:
	var left := Game.AREA_ORDER.size() - Game.online_count()
	await get_tree().create_timer(2.5).timeout
	if is_inside_tree() and state == "play":
		Game.say("REBOOT THIS AREA'S COMPUTER  ·  %d LEFT  ·  %s LOCATOR" % [left, Game.btn_for("locator")],
			Color(0.6, 0.9, 1.0))


func remove_player(peer: int) -> void:
	var p := player_by_peer(peer)
	if p == null:
		return
	if not puppet:
		_remove_builds_of(p)
	players.erase(p)
	if p == player:
		player = null
	p.queue_free()


## White's mines, turrets, mirrors and wolves don't stay behind when White leaves the area
func _remove_builds_of(p: Player) -> void:
	for what in ["mine", "turret", "mirror"]:
		for n in structure_list(what):
			if int(n.get_meta("owner", 0)) == p.peer_id:
				n.queue_free()
	for wf in structure_list("wolf"):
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
		camera.position = p.position
		camera.reset_smoothing()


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
		if p.invisible or is_smoked(p.global_position):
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
	var cm := CanvasModulate.new()
	cm.color = data["tint"]
	add_child(cm)
	_cm = cm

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
	fog_mat.set_shader_parameter("noise_tex", preload("res://assets/sprites/fog_noise.png"))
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
		if (i < T_WALL_TOP or i > 10) and not (i in T_JUNK_FENCE):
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
	var corridor := int(data.get("corridor", T_GRATE))
	var faces: Array = data.get("walls", T_WALL_FACE)
	for y in MapGen.H:
		for x in MapGen.W:
			var c := Vector2i(x, y)
			var v := gen.cell(x, y)
			if v == MapGen.ROOM:
				tilemap.set_cell(c, 0, Vector2i(int(floors[rng.randi() % floors.size()]), 0))
			elif v == MapGen.CORR:
				tilemap.set_cell(c, 0, Vector2i(corridor, 0))
			elif gen.is_wall(x, y):
				if gen.is_floor(x, y + 1):
					tilemap.set_cell(c, 0, Vector2i(int(faces[rng.randi() % faces.size()]), 0))
				else:
					tilemap.set_cell(c, 0, Vector2i(T_WALL_TOP, 0))
	# the cantina's side rooms (kitchens, storage) keep metal plates; only the hall is checkered
	if area == "cantina":
		for i in gen.rooms.size():
			if i == gen.room_with("item", "computer"):
				continue
			var r := gen.rooms[i]
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if gen.cell(x, y) == MapGen.ROOM:
						tilemap.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi() % 3, 0))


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
	_add_body(car, Vector2(0, 5), Vector2(54, 14), false)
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


## The computer against the north wall of its room. Never locked, and never in the boss room.
func _spawn_terminal(room: int) -> void:
	var c := _wall_spot(room)
	for dx in range(-1, 2):  # hazard floor around the console
		for dy in range(0, 2):
			tilemap.set_cell(c + Vector2i(dx, dy), 0, Vector2i(T_HAZARD, 0))
	var t := Terminal.new()
	t.world = self
	if Game.terminals_online.has(area):  # a resumed run: already rebooted
		t.state = Terminal.ONLINE
	t.position = cell_center(c) + Vector2(0, 6)
	entities.add_child(t)
	terminals.append(t)


## a cell against the north wall, the nearest to the middle with solid wall behind it (never in a
## corridor's mouth). The room's centre if there is none.
func _wall_spot(room: int) -> Vector2i:
	var r := gen.rooms[room]
	var mid := r.get_center().x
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


## what lies in the rooms: the computer, keys, the relic (or floppy disk), the safe
func _spawn_items() -> void:
	for i in gen.rooms.size():
		if gen.infos[i].get("stone", false):
			_spawn_res_stone(i)
		match str(gen.infos[i].get("item", "")):
			"computer":
				_spawn_terminal(i)
			"relic":
				_spawn_relic(i)
			"key":
				var k := KeyItem.new()
				k.world = self
				k.id = Game.key_id(area, gen.names[i])
				var c := _open_spot(gen.rooms[i])
				_keep_clear.append(c)
				k.position = cell_center(c)
				entities.add_child(k)
				key_items.append(k)
			"half":
				half_key = HalfKey.new()
				half_key.world = self
				for id: String in Game.RIVALS:
					if Game.RIVALS[id]["half"] == area:
						half_key.id = id
				var hc := _open_spot(gen.rooms[i])
				_keep_clear.append(hc)
				half_key.position = cell_center(hc)
				entities.add_child(half_key)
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
	_spawn_reachable()


## The area's boss, in its own room (the cantina has none). Dead for good once killed in this run.
func _spawn_boss() -> void:
	var ri := gen.boss_room
	if ri < 0:
		return
	var r := gen.rooms[ri]
	var arena := room_rect_px(ri).grow(-20)
	var at := cell_center(r.get_center() + Vector2i(0, 2))
	var st := gen.stamp_of("arena")
	if not st.is_empty():  # the arena layout says where the boss stands
		var b_cells := RoomTemplates.cells({"rows": st["rows"]}, "B")
		if not b_cells.is_empty():
			at = cell_center(Vector2i(st["origin"]) + b_cells[0])
	match "" if Game.bosses_killed.has(area) else str(data["boss"]):
		"meatbag":
			var b := Boss.new()
			b.kind = "boss"
			b.world = self
			b.arena = arena
			b.position = at
			add_enemy(b)
			room_boss = b
		"banshee":
			var b := Banshee.new()
			b.make_boss()
			b.kind = "banshee_boss"
			b.world = self
			b.position = at
			b.leashed = true
			b.home = arena
			add_enemy(b)
			room_boss = b
		"prisoner":
			var b := Prisoner.new()
			b.make_boss()
			b.kind = "prisoner_boss"
			b.world = self
			b.position = at
			b.leashed = true
			b.home = arena
			add_enemy(b)
			room_boss = b
		"foreman", "queen", "doctor", "lich":
			var b := make_enemy(str(data["boss"]))
			b.world = self
			b.position = at
			b.leashed = true
			b.home = arena
			add_enemy(b)
			room_boss = b
	if room_boss:
		_build_boss_doors(ri)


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
		d.for_ally = doors_locked and (d.wait_t >= DOOR_ALLY_WAIT or (d.for_ally and (waiting or in_way)))
		d.set_locked(doors_locked and not d.for_ally)


## The relic (or floppy disk): where the room's own layout wants it, else against the north wall.
func _spawn_relic(room: int) -> void:
	var st := gen.stamp_of("relic", room)
	var spot: Vector2i
	if st.is_empty():
		spot = _wall_spot(room)
	else:
		spot = Vector2i(st["origin"]) + RoomTemplates.cells({"rows": st["rows"]}, "R")[0]
	_keep_clear.append(spot)
	relic = Relic.new()
	relic.world = self
	relic.position = cell_center(spot) + Vector2(0, 6)
	entities.add_child(relic)


## Crypt: the resurrection stone, near the back of the Chapel
func _spawn_res_stone(room: int) -> void:
	var c := _wall_spot(room)
	res_stone = ResStone.new()
	res_stone.world = self
	res_stone.position = cell_center(c) + Vector2(0, 6)
	entities.add_child(res_stone)


# ------------------------------------------------------------------ monsters and furniture
## Puts out the monsters and med packs of every room and corridor that can be walked to and hasn't been
## filled yet: all of them at first but what lies behind a locked door, then that once it opens.
func _spawn_reachable() -> void:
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
			_fill_zone(i, zones[i])


func _fill_zone(i: int, r: Rect2i) -> void:
	var info := gen.infos[i]
	var post := Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE).grow(-6.0)
	var crowd := area == "cantina" and str(info.get("item", "")) == "computer"
	if crowd:
		hall_room = i
	if str(info.get("tag", "")) == "cell":
		_fill_cell(gen.names[i], r, info)
		return
	for kind: String in info.get("has", {}):
		var pack: Array[Dog] = []
		for k in int(info["has"][kind]):
			var e := _spawn_enemy_at_cell(_random_cell(r, 1), kind)
			if e == null:
				continue
			e.post = post
			if crowd and kind == "zombie":  # the hall's crowd only leaves it after someone it has seen
				e.leashed = true
				e.home = post
				e.home_room = i
			if kind == "dog":
				pack.append(e as Dog)
		for d in pack:
			d.pack = pack
			d.leader = pack[0]
	for k in int(info.get("heal", 0)):
		spawn_medpack(cell_center(_random_cell(r, 2)))


## a bright lamp over Green's or White's cell: what goes on in there is meant to be seen
func _light_cells() -> void:
	for i in gen.rooms.size():
		if str(gen.infos[i].get("tag", "")) != "cell":
			continue
		var l := PointLight2D.new()
		l.texture = tex["radial"]
		l.texture_scale = 1.3
		l.color = Color(1.0, 0.92, 0.8)
		l.energy = 1.0
		l.shadow_enabled = false  # perf
		l.position = room_rect_px(i).get_center()
		add_child(l)


## Green's or White's cell: he's in there, fighting a few monsters. Once beaten, it's just a heal.
func _fill_cell(id: String, r: Rect2i, info: Dictionary) -> void:
	if Game.cells["open"].has(id) or Game.rivals_beaten.has(id):
		for k in int(info.get("heal", 0)):
			spawn_medpack(cell_center(_random_cell(r, 2)))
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


## rooms that get random furniture: not the station, boss, vault, merchant or cells, nor the small
## ones a layout already fills
func _free_rooms() -> Array[int]:
	var out: Array[int] = []
	for i in gen.rooms.size():
		var small := gen.rooms[i].get_area() < 200
		if (gen.infos[i].has("stamps") and small) or str(gen.infos[i].get("tag", "")) in ["metro", "boss", "vault", "cell"] \
				or i == merchant_room:
			continue
		out.append(i)
	return out


func _dress_rooms() -> void:
	if area == "prison":
		for i in gen.rooms.size():
			_prison_dressing(i)
	for i in _free_rooms():
		match area:
			"dormitory":
				_dormitory_dressing(i)
			"laboratory":
				_lab_dressing(i)
			"cantina":
				_cantina_dressing(i)
			"junkyard":
				_junkyard_dressing(i)
			"bridge":
				_bridge_dressing(i)
			"asylum":
				_asylum_dressing(i)
			"crypt":
				_crypt_dressing(i)


## Dormitory: a row of beds along the north wall and one along the south wall, all evenly spaced, heads
## to the wall, some with a locker beside them. An aisle runs between the rows.
func _dormitory_dressing(i: int) -> void:
	var r := gen.rooms[i]
	var n := (r.size.x + 1) / 3
	var first := r.position.x + (r.size.x - (3 * n - 2)) / 2
	for k in n:
		var x := first + 3 * k
		for south in [false, true]:
			var row := r.end.y - 2 if south else r.position.y  # the upper of its two cells
			var locker := rng.randf() < 0.5
			if not _bed_fits(x, row, south):
				continue
			var at := Vector2(x + 0.5, row + 1) * TILE + Vector2(0, 2 if south else -2)
			var bed := _solid_prop(tex["bunk"], at, Vector2.ZERO, Vector2(14, 24))
			bed.flip_v = south
			var by := Vector2i(x + 1, row)
			if locker and not south and by.x < r.end.x - 1 and is_open(by) and not _kept_clear(by) and not _by_corridor(by, 1):
				_solid_prop(tex["locker"], cell_center(by) + Vector2(0, 2), Vector2(0, -8), Vector2(12, 8))


func _bed_fits(x: int, row: int, south: bool) -> bool:
	for y in [row, row + 1]:
		var c := Vector2i(x, y)
		if not is_open(c) or _kept_clear(c) or _by_corridor(c, 1):
			return false
	var foot := row - 1 if south else row + 2
	for dx in range(-1, 2):  # the aisle at its foot
		if gen.is_floor(x + dx, row) and not is_open(Vector2i(x + dx, foot)):
			return false
	return true


## Laboratory: tanks, operating tables, green glow.
func _lab_dressing(i: int) -> void:
	var r := gen.rooms[i]
	for k in rng.randi_range(2, 4):  # tanks against the north wall
		var x := rng.randi_range(r.position.x + 1, r.end.x - 2)
		var at := cell_center(Vector2i(x, r.position.y)) + Vector2(0, 4)
		if not _fits(Rect2(at - Vector2(7, 4), Vector2(14, 8)), true):
			continue
		var tank := _solid_prop(tex["tank"], at, Vector2(0, -12), Vector2(14, 8))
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
		var t := _place_prop(tex["optable"], i, 2, Vector2(0, -6), Vector2(24, 8), false, Vector2(50, 10))
		if t == null:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		_solid_prop(tex["tray"], t.position + Vector2(20.0 * side, 2), Vector2(0, -2), Vector2(8, 8), true)
		for n in 2:
			spawn_blood_decal(t.position + Vector2(rng.randf_range(-12, 12), rng.randf_range(2, 10)), false)


## Prison: bars and shackles.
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


## Cantina: tables, many of them in the great hall.
func _cantina_dressing(i: int) -> void:
	var hall := str(gen.infos[i].get("item", "")) == "computer"
	for k in (rng.randi_range(9, 12) if hall else rng.randi_range(0, 2)):
		_place_prop(tex["table"], i, 3 if hall else 2, Vector2(0, -6), Vector2(22, 8))


## Junkyard: car wrecks, stacks of crushed cars, tyre piles, scrap heaps and rusty drums behind
## sheet-metal fences.
func _junkyard_dressing(i: int) -> void:
	var r := gen.rooms[i]
	for k in rng.randi_range(1, 2):
		_place_prop(tex["junk_car"], i, 2, Vector2(0, -8), Vector2(34, 8))
	for k in rng.randi_range(0, 2):  # stacks of crushed cars against the north fence
		var x := rng.randi_range(r.position.x + 1, r.end.x - 2)
		var at := cell_center(Vector2i(x, r.position.y)) + Vector2(0, 6)
		if _fits(Rect2(at - Vector2(14, 4), Vector2(28, 8)), true):
			_solid_prop(tex["car_stack"], at, Vector2(0, -13), Vector2(28, 8))
	for k in rng.randi_range(0, 2):
		_place_prop(tex["scrap_heap"], i, 2, Vector2(0, -6), Vector2(22, 6))
	for k in rng.randi_range(0, 2):
		_place_prop(tex["tires"], i, 1, Vector2(0, -5), Vector2(14, 6))
	for k in rng.randi_range(0, 2):
		_place_prop(tex["rust_drum"], i, 1, Vector2(0, -6), Vector2(9, 5))
	if rng.randf() < 0.3:
		spawn_blood_decal(cell_center(random_cell_in_room(i, 1)), false)


## Bridge: consoles, crew chairs and supply crates (some of the crates around are mimics).
func _bridge_dressing(i: int) -> void:
	var r := gen.rooms[i]
	for k in rng.randi_range(1, 3):  # consoles against the north wall
		var x := rng.randi_range(r.position.x + 1, r.end.x - 2)
		var at := cell_center(Vector2i(x, r.position.y)) + Vector2(0, 2)
		var chair := rng.randf() < 0.6
		if not _fits(Rect2(at - Vector2(10, 3), Vector2(20, 26 if chair else 6)), true):
			continue
		_solid_prop(tex["console"], at, Vector2(0, -6), Vector2(20, 6))
		if chair:
			_solid_prop(tex["chair"], cell_center(Vector2i(x, r.position.y + 1)) + Vector2(0, 4), Vector2(0, -6), Vector2(10, 10), true)
	for k in rng.randi_range(0, 2):
		spawn_blood_decal(cell_center(random_cell_in_room(i, 1)), true)
	for k in rng.randi_range(1, 3) + int((gen.infos[i].get("has", {}) as Dictionary).get("mimic", 0)):
		_place_prop(tex["crate"], i, 1, Vector2(0, -12), Vector2(18, 8))


## Asylum: restraint beds, wheelchairs, blood.
func _asylum_dressing(i: int) -> void:
	for k in rng.randi_range(0, 2):
		_place_prop(tex["hbed"], i, 1, Vector2(0, -6), Vector2(24, 6))
	if rng.randf() < 0.5:
		_place_prop(tex["wheelchair"], i, 1, Vector2(0, -6), Vector2(12, 12), true)
	for k in rng.randi_range(0, 2):
		spawn_blood_decal(cell_center(random_cell_in_room(i, 1)), false)


## Crypt: sarcophagi, candles and old bones.
func _crypt_dressing(i: int) -> void:
	for k in rng.randi_range(1, 2):
		_place_prop(tex["sarcophagus"], i, 2, Vector2(0, -6), Vector2(22, 8))
	for k in rng.randi_range(1, 3):
		_place_prop(tex["candles"], i, 1, Vector2(0, -5), Vector2(10, 10), true)
	for k in rng.randi_range(0, 2):
		_prop(tex["bones"], cell_center(random_cell_in_room(i, 1)), Vector2(0, -3), false)


## ------------------------------------------------------------------ boss regeneration
const BOSS_REGEN := 0.2  ## fraction of max health per second while nobody is in the boss room


## host: a boss that nobody is fighting (no living player inside its room) heals back quickly,
## so it can't be whittled down from a doorway or a corridor
func _tick_boss_regen(delta: float) -> void:
	for e in enemies:
		if not e.is_boss or e.dead or e.kind == "death" or e is Rival or e.hp >= e.max_hp:  # rivals hunt you anywhere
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


## lights out (the pale rider): the area's tint drops close to black, flashlights still work
func set_dark(on: bool) -> void:
	if on == dark or _cm == null:
		return
	dark = on
	var tw := create_tween()
	tw.tween_property(_cm, "color", Color(data["tint"]) * Color(0.3, 0.3, 0.3, 1.0) if on else Color(data["tint"]), 1.2)


## healing multiplier at a spot: an enraged Famine halves all healing inside his hall
func heal_mult_at(pos: Vector2) -> float:
	for e in enemies:
		if e is Famine and not e.dead and e.mad and e.home.grow(28.0).has_point(pos):
			return 0.5
	return 1.0


## ------------------------------------------------------------------ Purple
var _smokes: Array = []  ## [position, msec it clears] of Purple's smoke clouds (host)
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
	spawn_hazard(pos, SMOKE_RADIUS, life, 0.0, false, "smoke")
	_smokes.append([pos, Time.get_ticks_msec() + int(life * 1000.0)])


func is_smoked(pos: Vector2) -> bool:
	if _smokes.is_empty():
		return false
	var now := Time.get_ticks_msec()
	for i in range(_smokes.size() - 1, -1, -1):
		if int(_smokes[i][1]) < now:
			_smokes.remove_at(i)
		elif (_smokes[i][0] as Vector2).distance_to(pos) < SMOKE_RADIUS:
			return true
	return false


## Purple's net, thrown along his aim
func throw_net(p: Player, w: Dictionary) -> void:
	var from := p.global_position + p.aim * 10.0
	emit(["net", from, p.aim, float(w["speed"]), float(w["range"])])
	_net_local(p, from, p.aim, float(w["speed"]), float(w["range"]), float(w["stun"]),
		int(w.get("spiders", 0)), puppet)


func _net_local(p: Player, from: Vector2, dir: Vector2, spd: float, reach: float, stun: float,
		spiders: int, visual: bool, hostile: bool = false) -> PurpleNet:
	var n := PurpleNet.new()
	n.hostile = hostile
	n.world = self
	n.owner_player = p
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
		on_catch: Callable = Callable()) -> void:
	emit(["net", from, dir, 240.0, 220.0, tint])
	var n := _net_local(null, from, dir, 240.0, 220.0, 1.5, 4, puppet, true)
	n.modulate = tint
	n.on_catch = on_catch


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


## he picked it up, or died
func cleaver_gone() -> void:
	emit(["cleaver_gone"])
	_cleaver_gone_local()


func _cleaver_gone_local() -> void:
	if is_instance_valid(cleaver):
		cleaver.queue_free()
	cleaver = null


## upgraded net: mechanical spiders (twice an undead baby's stats) pin the caught monster
func spawn_spiders(p: Player, prey: Enemy, count: int) -> void:
	var list := structure_list("spider")
	for i in count:
		var wf := Wolf.new()
		wf.world = self
		wf.owner_player = p
		wf.spider = true
		wf.prey = prey
		wf.hp = 4.0
		wf.dmg = 1.0
		wf.run_speed = 144.0
		wf.position = ray_end(prey.global_position, prey.global_position + Vector2.from_angle(TAU * i / count) * 14.0)
		entities.add_child(wf)
		wf.net_id = new_id()
		bat_by_id[wf.net_id] = wf
		emit(["bat_add", wf.net_id, wf.position, minion_kind(wf)])
		list.append(wf)
	_structures["spider"] = list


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
	var rider := make_enemy(str(Game.RIDERS[Game.vault_rider()]["kind"]))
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
	var rug := Sprite2D.new()
	rug.texture = preload("res://assets/sprites/merchant_rug.png")
	rug.position = merchant.position
	decals.add_child(rug)  # not add_decal: blood must never push it out of the capped list
	entities.add_child(merchant)


## props, hazards and decor of every stamped layout (every machine: it's all part of the map)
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
					_round_column(tex[props[sym]], origin, block)
				continue
			for group in _prop_groups(t, sym):
				_prop_group(tex[props[sym]], origin, group)
		for c in RoomTemplates.cells(t, "~"):
			var at := origin + c
			match str(t.get("hazard", "")):
				"acid":  # alien acid that never dries: hurts players standing in it
					_hazard_local(cell_center(at), 9.0, 1e9, 0.0, false, "acid", puppet)
				"oil":  # a black slick of oil (just the look of it)
					tilemap.set_cell(at, 0, Vector2i(T_OIL, 0))
				_:  # warning stripes
					tilemap.set_cell(at, 0, Vector2i(T_HAZARD, 0))
		if str(t.get("decor", "")) == "bones":
			for c in RoomTemplates.cells(t, "#"):
				_prop(tex["bones"], cell_center(origin + c + Vector2i(0, 1)), Vector2(0, -3), false)


## a template's cells of one symbol, grouped into solid blocks: horizontal runs first, then the
## single cells left over stacked vertically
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
		if run.size() == 1:
			n = c + Vector2i(0, 1)
			while n in cells and not taken.has(n) and not (n + Vector2i(1, 0) in cells) \
					and not (n - Vector2i(1, 0) in cells):
				run.append(n)
				n += Vector2i(0, 1)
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


## a round column over a block of cells: one sprite and a round body (no shadow)
func _round_column(texture: Texture2D, origin: Vector2i, block: Array) -> void:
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
	# shots fly drawn 11-20 px above their ground point, so a shot that looks like it crosses the
	# column's shaft is a little south of its base: this cover stops those too
	var cover := StaticBody2D.new()
	cover.collision_layer = LAYER_BULLET_COVER
	cover.collision_mask = 0
	cover.position = center + Vector2(0, radius + 4.0)
	var cover_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(radius * 2.0 - 4.0, radius * 2.0 + 10.0)
	cover_shape.shape = rect
	cover.add_child(cover_shape)
	entities.add_child(cover)
	_block(Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0))
	_prop(texture, center + Vector2(0, radius), Vector2(0, -texture.get_height() / 2.0 + 4.0), true)


## one solid block over the group's cells, with the prop's sprite spread along it
func _prop_group(texture: Texture2D, origin: Vector2i, group: Array) -> void:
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
	var lift := Vector2(0, -texture.get_height() / 2.0)
	if hi.y == lo.y:  # horizontal: sprites side by side along the run
		var count := maxi(1, roundi(size.x / texture.get_width()))
		for i in count:
			var x := top_left.x + size.x * (i + 0.5) / count
			_prop(texture, Vector2(x, top_left.y + size.y - 2.0), lift, true)
	else:  # vertical: one per cell
		for c: Vector2i in group:
			_prop(texture, cell_center(origin + c) + Vector2(0, 6), lift, true)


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
		var health := helper.hp + helper.shield
		if health < float(body.get_meta("rv_health", health)):
			body.revive_progress = 0.0  # hit while reviving: start over
		body.set_meta("rv_health", health)
		body.revive_progress += delta / Net.REVIVE_TIME
		if int(body.revive_progress * 6.0) != int((body.revive_progress - delta / Net.REVIVE_TIME) * 6.0):
			sfx_at("beep", body.global_position, -8.0, 0.1)
		if body.revive_progress >= 1.0:
			Net.revive(body.peer_id)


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
		death = make_enemy("death") as Reaper  # not spawn_enemy: the monster cap never keeps it out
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
func _solid_prop(texture: Texture2D, pos: Vector2, offset: Vector2, size: Vector2, low: bool = false) -> Sprite2D:
	var s := _prop(texture, pos, offset, true)
	_add_body(s, Vector2.ZERO, size, low)
	return s


func _add_body(to: Node2D, at: Vector2, size: Vector2, low: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER_LOW if low else 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape2D.new()
	if low:  # round, so whoever walks into it slides past
		var circle := CircleShape2D.new()
		circle.radius = size.x / 2.0
		shape.shape = circle
	else:
		var rect := RectangleShape2D.new()
		rect.size = size
		shape.shape = rect
	body.add_child(shape)
	to.add_child(body)
	_block(Rect2(to.position + at - size / 2.0, size))


## the same prop somewhere in a room, with a clear way all around it (null if there's no room left).
## `reserve`: a bigger area to keep for it, when something goes with it
func _place_prop(texture: Texture2D, room: int, margin: int, offset: Vector2, size: Vector2, low: bool = false,
		reserve: Vector2 = Vector2.ZERO) -> Sprite2D:
	var need := size.max(reserve)
	for k in 12:
		var at := cell_center(random_cell_in_room(room, margin))
		if _fits(Rect2(at - need / 2.0, need), false):
			return _solid_prop(texture, at, offset, size, low)
	return null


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


## can a prop stand there? Every cell around it must stay free, so nothing can ever be walled in;
## `at_wall`: except behind it, against the north wall
func _fits(rect: Rect2, at_wall: bool) -> bool:
	var cells := _covered(rect)
	var top := cells[0].y
	for c in cells:
		if _kept_clear(c) or _by_corridor(c, 2):
			return false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n := c + Vector2i(dx, dy)
				if at_wall and n.y < top:
					if gen.is_floor(n.x, n.y):
						return false
				elif not is_open(n):
					return false
	return true


## within `d` cells of a corridor: a prop there would be in its mouth
func _by_corridor(c: Vector2i, d: int) -> bool:
	return gen.halls.any(func(h: Rect2i) -> bool: return h.grow(d).has_point(c))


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


func _spawn_enemy_at_cell(c: Vector2i, kind: String) -> Enemy:
	return spawn_enemy(cell_center(c) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)), kind)


func spawn_enemy(pos: Vector2, kind: String) -> Enemy:
	if enemies.size() >= MAX_ENEMIES:
		return null
	var e := make_enemy(kind)
	e.world = self
	e.position = pos
	add_enemy(e)
	return e


## monster of a given kind (also used by clients to mirror the host's monsters)
## damage multiplier of the monster acting right now (Enemy sets it around think(); 1 otherwise):
## player hits, shots, globs and floor hazards it creates are scaled by it
var hostile_mult := 1.0


func make_enemy(kind: String) -> Enemy:
	return create_enemy(kind)


## a fresh monster of a given kind, outside any world (also read by the stats menu for its defaults)
static func create_enemy(kind: String) -> Enemy:
	var e: Enemy
	match kind:
		"boss":
			e = Boss.new()
		"banshee_boss":
			var b := Banshee.new()
			b.make_boss()
			e = b
		"prisoner_boss":
			var pr := Prisoner.new()
			pr.make_boss()
			e = pr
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
		"banshee":
			e = Banshee.new()
		"prisoner":
			e = Prisoner.new()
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
	# dead crew & lamps
	var lamps: Array = data["lamps"]
	for i in gen.rooms.size():
		if i == merchant_room:  # he keeps his room tidy, and has his own light
			continue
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


func spawn_medpack(pos: Vector2, id: int = 0) -> void:
	var m := Medpack.new()
	m.world = self
	m.net_id = id if id > 0 else new_id()
	m.texture = tex["medpack"]
	m.position = pos
	med_by_id[m.net_id] = m
	entities.add_child(m)
	emit(["med_add", m.net_id, pos])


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


## a shot moving a -> b on the ground, drawn `height` px above it, hits the first monster whose
## sprite it crosses on screen (Hitbox: the opaque pixels of the frame being shown)
func enemy_on_segment(a: Vector2, b: Vector2, height: float = 0.0) -> Enemy:
	var lift := Vector2(0, -height)
	var best: Enemy = null
	var best_d := INF
	for e: Enemy in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if Hitbox.segment_hits(e.sprite, a + lift, b + lift):
			var d := a.distance_squared_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best


## first living player whose sprite a monster shot crosses (drawn `height` px above the ground)
func player_on_segment(a: Vector2, b: Vector2, height: float = 0.0) -> Player:
	var lift := Vector2(0, -height)
	for p in players:
		if is_instance_valid(p) and not p.dead and Hitbox.segment_hits(p.body_sprite(), a + lift, b + lift):
			return p
	return null


## gunfire wakes up nearby monsters
func make_noise(pos: Vector2, radius: float) -> void:
	if attacker > 0:
		radius *= Game.deal_mult(attacker, "noise")
	for e: Enemy in enemies:
		if not e.dead and not (e is Boss) and e.global_position.distance_to(pos) < radius:
			e.alert()


# ------------------------------------------------------------------ spawns used by actors
func spawn_bullet(ground_pos: Vector2, dir: Vector2, speed: float, dmg: float, life: float,
		team: int, knock: float = 30.0, texture_name: String = "bullet", height: float = 11.0,
		retarget: float = 0.0) -> void:
	dmg *= hostile_mult  # fired by a monster: its stats-menu damage multiplier
	emit(["bullet", ground_pos, dir * speed, life, team, texture_name, height, retarget])
	_bullet_local(ground_pos, dir * speed, life, team, texture_name, height, dmg, knock, puppet, retarget)


## `retarget` > 0: the shot turns once toward the nearest player after that many seconds
func _bullet_local(ground_pos: Vector2, vel: Vector2, life: float, team: int, texture_name: String,
		height: float, dmg: float, knock: float, visual: bool, retarget: float = 0.0) -> void:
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
	b.peer = attacker
	b.slow_on_hit = 2.0 if texture_name == "dart" else 0.0
	b.texture = load("res://assets/sprites/%s.png" % texture_name)
	glow.add_child(b)


func spawn_grenade(ground_pos: Vector2, dir: Vector2, w: Dictionary) -> void:
	spawn_grenade_at(ground_pos, ground_pos + dir * float(w["range"]), w)


## throw a grenade at a chosen landing spot (stops short of walls)
func spawn_grenade_at(ground_pos: Vector2, target: Vector2, w: Dictionary) -> void:
	var dir := (target - ground_pos).normalized()
	var to := ray_end(ground_pos, target) - dir * 6.0
	emit(["grenade", ground_pos, to, float(w["fuse"]), float(w["radius"])])
	_grenade_local(ground_pos, to, float(w["fuse"]), float(w["radius"]), float(w["dmg"]), puppet,
		bool(w.get("cluster", false)))


func _grenade_local(from: Vector2, to: Vector2, fuse: float, radius: float, dmg: float, visual: bool,
		cluster: bool = false) -> void:
	var g := Grenade.new()
	g.cluster = cluster
	g.world = self
	g.from = from
	g.to = to
	g.fuse = fuse
	g.radius = radius
	g.dmg = dmg
	g.peer = attacker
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
	await get_tree().create_timer(0.3, false).timeout
	if not is_inside_tree():
		return
	var start := randf() * TAU
	for i in 3:
		var at := ray_end(pos, pos + Vector2.from_angle(start + TAU * i / 3.0) * radius * 0.9)
		attacker = peer
		explode(at, radius * 0.55, dmg * 0.5)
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
func spawn_hazard(pos: Vector2, radius: float, life: float, dps: float, slows: bool, kind: String) -> void:
	emit(["hazard", pos, radius, life, kind])
	_hazard_local(pos, radius, life, dps, slows, kind, puppet)


func _hazard_local(pos: Vector2, radius: float, life: float, dps: float, slows: bool, kind: String,
		visual: bool) -> void:
	var h := Hazard.new()
	h.world = self
	h.radius = radius
	h.life = life
	h.dps = dps
	h.slows = slows
	h.kind = kind
	h.dmg_mult = hostile_mult  # left by a monster: its stats-menu damage multiplier
	h.peer = attacker
	h.visual_only = visual
	h.global_position = pos
	glow.add_child(h)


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
	bm.a = a + Vector2(0, -14)
	bm.b = b + Vector2(0, -10)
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
## Returns how many were hit.
## grapple: first med pack lying across this segment, if any
func medpack_on_segment(a: Vector2, b: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for id in med_by_id:
		var m := _live(med_by_id, id) as Node2D
		if m == null or m.is_queued_for_deletion():
			continue
		var p := Geometry2D.get_closest_point_to_segment(m.global_position, a, b)
		if p.distance_to(m.global_position) < 9.0 and a.distance_to(p) < best_d:
			best_d = a.distance_to(p)
			best = m
	return best


## Returns how many monsters were hit; `melee_kills` says how many of them died.
func melee(origin: Vector2, dir: Vector2, reach: float, arc_deg: float, dmg: float,
		knockback: float, stun: float) -> int:
	var hits := 0
	melee_kills = 0
	var half := deg_to_rad(arc_deg) / 2.0
	for e: Enemy in enemies.duplicate():
		if e.dead:
			continue
		# reach and arc are measured to the monster's sprite as drawn, from the swing's height
		var swing := origin + Vector2(0, -8)
		var rect := Hitbox.screen_rect(e.sprite)
		var near := Vector2(clampf(swing.x, rect.position.x, rect.end.x), clampf(swing.y, rect.position.y, rect.end.y))
		var to := near - swing
		var d := to.length()
		if d > reach:
			continue
		if arc_deg < 360.0 and d > 4.0 and absf(dir.angle_to(to)) > half:
			continue
		to = e.global_position - origin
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


func structure_count(what: String) -> int:
	return structure_list(what).size()


## false (with a message) when a limited structure is at its cap and doesn't replace the oldest
func can_place(w: Dictionary) -> bool:
	var cap := int(w.get("max", 0))
	if cap <= 0 or w.get("replace", false) or structure_count(str(w["what"])) < cap:
		return true
	say("MAX %d %sS" % [cap, str(w["name"])], Color(1.0, 0.6, 0.5))
	sfx("denied", -4.0, 0.0)
	return false


## Occultist (`owner_peer`): build a mine / turret / mirror at pos.
func place_structure(w: Dictionary, pos: Vector2, owner_peer: int = 0) -> void:
	var what := str(w["what"])
	var list := structure_list(what)
	var cap := int(w.get("max", 0))
	while cap > 0 and list.size() >= cap:  # the oldest one goes
		var old: Node = list.pop_front()
		old.queue_free()
	var params := {"hp": w.get("hp", 0.0), "dmg": w.get("dmg", 0.0),
		"slow_time": w.get("slow_time", 0.0),
		"haste": w.get("haste", false), "blast": w.get("blast", 0.0), "seek": w.get("seek", false),
		"rounds": w.get("rounds", 0), "reload_time": w.get("reload_time", 0.0),
		"heal_radius": w.get("heal_radius", 0.0), "owner": owner_peer}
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
			n = tu
			entities.add_child(tu)
		"mirror":
			var m := Mirror.new()
			m.world = self
			m.haste = bool(w.get("haste", false))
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


## Minions mirrored to clients (the "bat" channel): kind 1 wolf, 2 small wolf, 3 spider.
static func minion_kind(n: Node) -> int:
	if n is Wolf and (n as Wolf).spider:
		return 3
	return 2 if n is Wolf and (n as Wolf).pup else 1


## White's cyber wolf (only one at a time: casting again replaces the pack)
func summon_wolves(p: Player, w: Dictionary) -> void:
	for old in structure_list("wolf"):
		(old as Node).queue_free()
	var list: Array = []
	var lead := _make_wolf(p, p.global_position + p.aim * 10.0, float(w["hp_frac"]), float(w["dmg"]), false, null)
	list.append(lead)
	var base: Dictionary = Game.WHITE_TOOLS[0]
	for i in int(w["pups"]):  # upgrade: small wolves with the base stats follow the leader
		var at := p.global_position + p.aim.rotated(0.8 * (1 - 2 * i)) * 10.0
		list.append(_make_wolf(p, at, float(base["hp_frac"]), float(base["dmg"]), true, lead))
	_structures["wolf"] = list
	spawn_spark(p.global_position + p.aim * 10.0)


func _make_wolf(p: Player, pos: Vector2, hp_frac: float, dmg: float, pup: bool, lead: Wolf) -> Wolf:
	var wf := Wolf.new()
	wf.world = self
	wf.owner_player = p
	wf.hp = p.max_hp * hp_frac
	wf.dmg = dmg
	wf.run_speed = p.speed * 2.0
	wf.pup = pup
	wf.leader = lead
	wf.position = ray_end(p.global_position, pos)
	entities.add_child(wf)
	wf.net_id = new_id()
	bat_by_id[wf.net_id] = wf
	emit(["bat_add", wf.net_id, wf.position, minion_kind(wf)])
	return wf


## closest Occultist build near a monster, for monsters to attack instead of the player
func structure_target(pos: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := radius
	for what in ["mirror", "wolf", "mine", "turret", "clone", "spider"]:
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
		if e.dead or e.heavy or e.disguised:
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


func add_decal(n: Node2D) -> void:
	decals.add_child(n)
	_decal_list.append(n)
	if _decal_list.size() > MAX_DECALS:
		var old: Node2D = _decal_list.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func spawn_blood_decal(pos: Vector2, green: bool) -> void:
	emit(["decal", pos, green])
	_decal_local(pos, green)


func _decal_local(pos: Vector2, green: bool) -> void:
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
	emit(["blood", pos, dir, amount, green])
	_blood_local(pos, dir, amount, green)


func _blood_local(pos: Vector2, dir: Vector2, amount: int, green: bool) -> void:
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
	_decal_local(pos + dir * rng.randf_range(4, 14), green)


func spawn_gibs(pos: Vector2, count: int, green: bool = false) -> void:
	emit(["gibs", pos, count, green])
	_gibs_local(pos, count, green)


func _gibs_local(pos: Vector2, count: int, green: bool) -> void:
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
		_decal_local(pos + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)), green)


func spawn_spark(pos: Vector2) -> void:
	emit(["spark", pos])
	_spark_local(pos)


func _spark_local(pos: Vector2) -> void:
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
	enemy_by_id.erase(e.net_id)
	if e == active_boss:
		active_boss = null
	if e.is_boss and e.kind != "death" and not puppet and state == "play":
		Game.on_boss_killed(area, e.kind)


func on_boss_awake(b: Enemy, display_name: String) -> void:
	active_boss = b
	boss_name = display_name


func on_terminal_online() -> void:
	Game.terminals_online[area] = true
	Game.grant_picks()
	Net.mark_global_dirty()
	var n := Game.online_count()
	if n >= Game.AREA_ORDER.size():
		Game.clear_save()
		_win()
	else:
		Game.save_run(area)
		Game.say("PROGRESS SAVED", Color(0.6, 0.8, 1.0))
		Net.global_say("%s COMPUTER ONLINE  %d / %d" % [str(data["name"]), n, Game.AREA_ORDER.size()],
			Color(0.5, 1.0, 0.8))


## Locator (local): path to this area's computer, or to the subway once it's online.
func show_locator() -> void:
	if player == null:
		return
	if Game.deal_flag(Net.my_id, "no_map"):
		Game.say("BLIND FAITH: NO LOCATOR", Color(1.0, 0.5, 0.4))
		return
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


## host: a player died. Solo: game over. Multiplayer: Net puts them in spectator mode.
func on_player_dead(p: Player) -> void:
	sfx("roar", -4.0)
	if Net.online:
		Net.on_player_died(p.peer_id)
		return
	state = "dead"
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		end_screen(false)


func _win() -> void:
	Sfx.play("online", 2.0, 0.0)
	Net.global_say("ALL COMPUTERS ONLINE — EVAC SIGNAL SENT", Color(0.6, 1.0, 0.8))
	for w in Game.areas.values():
		var aw := w as World
		if aw and aw.is_inside_tree():
			aw.state = "won"
			for e: Enemy in aw.enemies.duplicate():
				if not e.dead:
					e.take_damage(9999.0, Vector2.ZERO, 0.0)
	await get_tree().create_timer(2.5).timeout
	Net.end_game(true)


## end screen on this machine (called by Net on every peer)
func end_screen(won: bool) -> void:
	state = "won" if won else "dead"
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


## cantina: hall zombies leave the hall one by one, when they see you or get hit (see Enemy)
## Fixed scares (ShipMaps "vents"): someone steps on the spot, and a moment later a vent bursts open near
## them and mutated hounds charge out.
func _tick_events(delta: float) -> void:
	for i in gen.vents.size():
		if i in _vents_used:
			continue
		var v := gen.vents[i]
		if v["after"] != "" and not Game.keys_taken.has(Game.key_id(area, v["after"])):
			continue
		var r: Rect2i = v["rect"]
		var px := Rect2(Vector2(r.position) * TILE, Vector2(r.size) * TILE)
		for p in alive_players():
			if px.has_point(p.global_position):
				_vents_used.append(i)
				_vents.append({"t": float(v["delay"]), "n": int(v["n"]), "peer": p.peer_id, "rect": r, "late": 0.0})
				break
	for i in range(_vents.size() - 1, -1, -1):
		var w := _vents[i]
		w["t"] = float(w["t"]) - delta
		if float(w["t"]) > 0.0:
			continue
		var victim := player_by_peer(int(w["peer"]))
		if victim == null or victim.dead:
			_vents.remove_at(i)
			continue
		if _vent_burst(victim, w["rect"], float(w["late"]) > 3.0):
			w["n"] = int(w["n"]) - 1
			w["t"] = 0.15  # the next one of the same group, right behind
			if int(w["n"]) <= 0:
				_vents.remove_at(i)
		else:
			w["t"] = 0.25  # no good spot in view: try again, then settle for the trigger's corridor
			w["late"] = float(w["late"]) + 0.25


## a vent in a corridor wall in view of `victim`, 4 to 11 tiles away; `anywhere`: next to `spot` instead
func _vent_burst(victim: Player, spot: Rect2i, anywhere: bool) -> bool:
	var pc := Vector2i((victim.global_position / TILE).floor()) if not anywhere else spot.get_center()
	for attempt in 60:
		var c := pc + Vector2i(rng.randi_range(-11, 11), rng.randi_range(-11, 11))
		var dist := Vector2(c - pc).length()
		if (dist < 4.0 and not anywhere) or dist > 11.0 or not gen.is_wall(c.x, c.y):
			continue
		for o in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var n: Vector2i = c + o
			if gen.cell(n.x, n.y) != MapGen.CORR or gen.dist[gen.idx(n.x, n.y)] < 0:
				continue  # not a corridor, or behind a locked door
			var spawn := cell_center(n)
			if not anywhere and not has_los(victim.global_position, spawn):
				continue
			var rot := Vector2(o).angle() - PI / 2.0
			emit(["vent", cell_center(c), rot])
			_vent_local(cell_center(c), rot)
			spawn_spark(cell_center(c))
			spawn_spark(cell_center(c) + Vector2(4, -4))
			sfx_at("clank", cell_center(c), 4.0, 0.0)
			sfx_at("bark", cell_center(c), 2.0, 0.0)
			var dog := spawn_enemy(spawn, "mutant")
			if dog:
				dog.alert()
			return true
	return false


func _vent_local(pos: Vector2, rot: float) -> void:
	var v := Sprite2D.new()
	v.texture = tex["vent"]
	v.position = pos
	v.rotation = rot
	decals.add_child(v)
	add_shake(3.0)


func _process(delta: float) -> void:
	if state == "play" and is_displayed() and Net.is_host():
		Game.run_time += delta
		Game.tick_death(delta)
	if not puppet and _built and state == "play":
		_sync_death()
		_tick_boss_regen(delta)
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
		var look := player.aim * 28.0 if not player.dead else Vector2.ZERO
		_cam_look = _cam_look.lerp(look, minf(1.0, delta * 4.0))
		camera.position = camera.position.lerp(player.global_position + _cam_look + Vector2(0, -10), minf(1.0, delta * 9.0))
	for i in range(pings.size() - 1, -1, -1):
		pings[i]["t"] = float(pings[i]["t"]) + delta
		if float(pings[i]["t"]) > 2.0:
			pings.remove_at(i)
	_fx_budget = 6
	if state == "play" and not puppet and not alive_players().is_empty():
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


## locator and spectator controls (local machine only)
func _local_buttons() -> void:
	if Input.is_action_just_pressed("locator"):
		show_locator()
	if Input.is_action_just_pressed("map"):
		hud.toggle_map()
	if Net.online and state == "play":
		var me := player_by_peer(Net.my_id)
		if me == null or me.dead:
			if Input.is_action_just_pressed("next_weapon"):
				Net.request_spectate(1)
			elif Input.is_action_just_pressed("prev_weapon"):
				Net.request_spectate(-1)


# ------------------------------------------------------------------ network mirroring
## host -> clients, 20 times a second: everything that moves
func build_snapshot() -> Dictionary:
	var ps := []
	for p in players:
		if is_instance_valid(p):
			ps.append(p.net_state())
	var es := PackedFloat32Array()
	for e: Enemy in enemies:
		if e.dead:
			continue
		var tint := e.sprite.modulate
		es.append_array([e.net_id, e.position.x, e.position.y, e.sprite.frame, 1.0 if e.sprite.flip_h else 0.0,
			tint.r, tint.g, tint.b])
	var bs := PackedFloat32Array()
	for id in bat_by_id.keys():
		var b := _live(bat_by_id, id) as Node2D
		if b and not b.is_queued_for_deletion():
			bs.append_array([id, b.position.x, b.position.y, minion_kind(b)])
		else:
			bat_by_id.erase(id)
	var meds := PackedInt32Array()
	for id in med_by_id.keys():
		if _live(med_by_id, id):
			meds.append(id)
		else:
			med_by_id.erase(id)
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
	var t: Terminal = terminals[0]
	var boss := []
	if is_instance_valid(active_boss) and not active_boss.dead:
		boss = [active_boss.net_id, boss_name, active_boss.hp / active_boss.max_hp]
	return {"p": ps, "e": es, "b": bs, "md": meds, "st": sts, "t": [t.state, t.progress], "boss": boss,
		"hall": hall_room, "dl": boss_doors.map(func(d: BossDoor) -> bool: return d.locked), "tr": crawlers, "rl": relic.progress if relic else 0.0, "dk": dark}


## client: apply a snapshot (`view_peer` = whose eyes this client looks through)
func apply_snapshot(snap: Dictionary, view_peer: int) -> void:
	# players
	var seen := {}
	for d in snap["p"]:
		var peer := int(d["id"])
		seen[peer] = true
		var p := player_by_peer(peer)
		if p == null:
			p = add_player(peer, str(d["c"]), {})
		p.apply_net_state(d)
	for p in players.duplicate():
		if not seen.has(p.peer_id):
			remove_player(p.peer_id)
	var vp := player_by_peer(view_peer)
	if vp and vp != player:
		view_player(view_peer)
	# monsters (anything missing from the snapshot has died)
	var es: PackedFloat32Array = snap["e"]
	var alive := {}
	for i in range(0, es.size(), 8):
		var id := int(es[i])
		alive[id] = true
		var e := _live(enemy_by_id, id) as Enemy
		if e:
			e.apply_net(Vector2(es[i + 1], es[i + 2]), int(es[i + 3]), es[i + 4] > 0.5,
				Color(es[i + 5], es[i + 6], es[i + 7]))
	for id in enemy_by_id.keys():
		if not alive.has(id):
			var e := _live(enemy_by_id, id) as Enemy
			enemy_by_id.erase(id)
			enemies.erase(e)
			if is_instance_valid(e):
				e.queue_free()
	# bats
	var bs: PackedFloat32Array = snap["b"]
	var bats_alive := {}
	for i in range(0, bs.size(), 4):
		var id := int(bs[i])
		bats_alive[id] = true
		var b := _live(bat_by_id, id) as Node2D
		if b == null:
			b = _bat_local(id, Vector2(bs[i + 1], bs[i + 2]), int(bs[i + 3]))
		b.set("net_pos", Vector2(bs[i + 1], bs[i + 2]))
	_prune(bat_by_id, bats_alive)
	# med packs and builds that are gone
	var meds := {}
	for id in snap["md"]:
		meds[int(id)] = true
	_prune(med_by_id, meds)
	var sts := {}
	for id in snap["st"]:
		sts[int(id)] = true
	_prune(struct_by_id, sts)
	var crawlers: PackedFloat32Array = snap.get("tr", PackedFloat32Array())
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
	var t: Terminal = terminals[0]
	t.net_set(int(snap["t"][0]), float(snap["t"][1]))
	var boss: Array = snap["boss"]
	if boss.is_empty():
		active_boss = null
	else:
		var be := _live(enemy_by_id, int(boss[0])) as Enemy
		if be:
			active_boss = be
			boss_name = str(boss[1])
			be.hp = float(boss[2]) * be.max_hp
	hall_room = int(snap["hall"])
	var dl: Array = snap.get("dl", [])
	for i in mini(dl.size(), boss_doors.size()):
		boss_doors[i].set_locked(bool(dl[i]))
	if relic:
		relic.progress = float(snap.get("rl", 0.0))
	set_dark(bool(snap.get("dk", false)))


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
	var meds := []
	for id in med_by_id:
		var m := _live(med_by_id, id) as Node2D
		if is_instance_valid(m):
			meds.append([id, m.position])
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
	return {"e": es, "md": meds, "st": sts, "b": bats}


## client: make this copy match the host's area exactly
func apply_dump(dump: Dictionary) -> void:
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
			e = make_enemy(str(row[1]))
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
	var meds := {}
	for row in dump["md"]:
		meds[int(row[0])] = true
		if not med_by_id.has(int(row[0])):
			spawn_medpack(row[1], int(row[0]))
		(_live(med_by_id, int(row[0])) as Node2D).position = row[1]
	_prune(med_by_id, meds)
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
	wf.spider = kind == 3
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
				float(ev[7]) if ev.size() > 7 else 0.0)
		"grenade":
			_grenade_local(ev[1], ev[2], float(ev[3]), float(ev[4]), 0.0, true)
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
			_vent_local(ev[1], float(ev[2]))
		"ping":
			_ping_local(ev[1], ev[2])
		"enemy_add":
			if not enemy_by_id.has(int(ev[1])):
				var e := make_enemy(str(ev[2]))
				e.world = self
				e.position = ev[3]
				add_enemy(e, int(ev[1]))
		"med_add":
			if not med_by_id.has(int(ev[1])):
				spawn_medpack(ev[2], int(ev[1]))
		"st_add":
			if not struct_by_id.has(int(ev[1])):
				_structure_local(int(ev[1]), str(ev[2]), ev[3], ev[4])
		"net":
			var vn := _net_local(null, ev[1], ev[2], float(ev[3]), float(ev[4]), 0.0, 0, true)
			if ev.size() > 5:
				vn.modulate = ev[5]
		"cleave":
			_cleave_local(ev[1], ev[2], null, true)
		"cleaver":
			_cleaver_local(ev[1], ev[2], null, true)
		"cleaver_gone":
			_cleaver_gone_local()
		"bat_add":
			if not bat_by_id.has(int(ev[1])):
				_bat_local(int(ev[1]), ev[2], int(ev[3]))
		"hazard":
			_hazard_local(ev[1], float(ev[2]), float(ev[3]), 0.0, false, str(ev[4]), true)
		"bolts":
			var bp := player_by_peer(int(ev[1]))
			if bp:
				_bolts_local(bp, float(ev[2]), true)
