class_name Spitter
extends Enemy
## Bridge spitter: an alien that keeps its distance and lobs acid globs where you're heading.
## Each glob leaves a poison pool on the floor for a few seconds.

const WINDUP := 0.5
const FIRE_RANGE := 190.0

var _cd := 1.0
var _windup := 0.0


func _init() -> void:
	max_hp = 6.0
	speed = 30.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 200.0
	medpack_chance = 0.07
	green_blood = true
	frames = 5
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/spitter.png")


func on_alert() -> void:
	world.sfx_at("screech", global_position, -8.0, 0.3)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		wander(delta)
		_walk(delta)
		return
	if _windup > 0.0:
		_windup -= delta
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		if _windup <= 0.0:
			var lead := target_player.velocity * 0.5 if target_player and not _struct_alive() else Vector2.ZERO
			world.spawn_glob(global_position, target_pos() + lead)
			_cd = randf_range(2.4, 3.2)
		return
	_cd -= delta
	if _cd <= 0.0 and can_see_target() and d < FIRE_RANGE:
		_windup = WINDUP
		world.sfx_at("spit", global_position, -2.0, 0.2)
		return
	if d > 150.0 or not can_see_target():
		desired = chase_dir(target_pos(), delta) * speed
	elif d < 90.0:
		desired = -to_p.normalized() * speed
	_walk(delta)


func _walk(delta: float) -> void:
	if desired.length() > 1.0:
		anim_t += delta * 6.0
	sprite.frame = int(anim_t) % 4
