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


func _texture() -> Texture2D:
	return preload("res://assets/sprites/banshee.png")


func on_alert() -> void:
	_scream()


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
	if _spawn <= 0.0 and d < 240.0 and _los:
		_spawn = SPAWN_EVERY
		_scream()
		for i in 2:
			_spawn_baby()


func _scream() -> void:
	_scream_t = 0.7
	Sfx.play_at("scream", global_position, 0.0, 0.1)
	world.add_shake(2.0)


func _spawn_baby() -> void:
	for i in range(_babies.size() - 1, -1, -1):
		if not is_instance_valid(_babies[i]) or _babies[i].dead:
			_babies.remove_at(i)
	if _babies.size() >= MAX_BABIES:
		return
	var b := world.spawn_enemy(global_position + Vector2(randf_range(-8, 8), randf_range(4, 10)), "baby") as Baby
	if b:
		_babies.append(b)
