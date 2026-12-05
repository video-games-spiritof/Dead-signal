class_name Banshee
extends Enemy
## Laboratory banshee (a failed experiment): floats around her room keeping her distance, and screams
## to birth undead babies when she sees you.

const SPAWN_EVERY := 4.0
const MAX_BABIES := 6

var _spawn := 1.5
var _scream_t := 0.0
var _babies: Array[Baby] = []
var _float := 0.0
var is_boss := false
var spawn_every := SPAWN_EVERY
var max_babies := MAX_BABIES


func _init() -> void:
	max_hp = 18.0
	speed = 30.0
	hurt_radius = 10.0
	body_radius = 6.0
	xp_value = 6
	sense_range = 220.0
	medpack_chance = 0.3
	frames = 5
	sprite_offset = Vector2(0, -20)


## Laboratory boss version: much tougher, bigger, more babies, faster screams.
func make_boss() -> void:
	is_boss = true
	max_hp = 120.0
	hurt_radius = 14.0
	xp_value = 12
	heavy = true
	medpack_chance = 1.0
	spawn_every = 3.5
	max_babies = 8


func _ready() -> void:
	super._ready()
	if is_boss:
		sprite.scale = Vector2(1.5, 1.5)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/banshee.png")


func on_alert() -> void:
	_scream()
	if is_boss:
		world.on_boss_awake(self, "THE BANSHEE")


func think(delta: float, to_p: Vector2, d: float) -> void:
	_float += delta
	sprite.offset.y = sprite_offset.y + sin(_float * 2.5) * 2.0  # hovering
	_scream_t -= delta
	sprite.frame = 4 if _scream_t > 0.0 else int(_float * 4.0) % 4
	if not aggro:
		wander(delta)
		return
	# keep her distance
	if d < 80.0:
		desired = -to_p.normalized() * speed
	elif d > 150.0:
		desired = chase_dir(target_pos(), delta) * speed
	_spawn -= delta
	if _spawn <= 0.0 and d < 240.0 and (_los or wave):
		_spawn = spawn_every
		_scream()
		for i in (3 if is_boss else 2):
			_spawn_baby()


func _scream() -> void:
	_scream_t = 0.7
	world.sfx_at("scream", global_position, 0.0, 0.1)
	world.shake_area(2.0)


func _spawn_baby() -> void:
	for i in range(_babies.size() - 1, -1, -1):
		if not is_instance_valid(_babies[i]) or _babies[i].dead:
			_babies.remove_at(i)
	if _babies.size() >= max_babies:
		return
	var b := world.spawn_enemy(global_position + Vector2(randf_range(-8, 8), randf_range(4, 10)), "baby") as Baby
	if b:
		b.alert()
		if wave:  # The Horde: her babies march with her
			b.wave = true
			b.objective = objective
		_babies.append(b)
