class_name Robot
extends Enemy
## Junkyard sentry robot: keeps a firing distance, locks on (its eye turns amber and it whines),
## then fires a 3-round burst. Slow, but it hurts from range.

const AIM_TIME := 0.6
const BURST := 3
const SHOT_GAP := 0.13
const COOLDOWN := 1.8
const FIRE_RANGE := 170.0

var _cd := 1.0
var _aim_t := 0.0
var _shots := 0
var _shot_t := 0.0
var _strafe := 1.0
var _strafe_t := 0.0


func _init() -> void:
	max_hp = 10.0
	speed = 22.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 200.0
	medpack_chance = 0.08
	mech = true
	frames = 6
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/robot.png")


func on_alert() -> void:
	world.sfx_at("servo", global_position, -2.0, 0.15)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		wander(delta)
		_walk(delta)
		return
	if _aim_t > 0.0:  # locking on: stands still
		_aim_t -= delta
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		if _aim_t <= 0.0:
			_shots = BURST
			_shot_t = 0.0
		return
	if _shots > 0:
		sprite.frame = 5
		sprite.flip_h = to_p.x < 0.0
		_shot_t -= delta
		if _shot_t <= 0.0:
			_shot_t = SHOT_GAP
			_shots -= 1
			var dir := to_p.normalized().rotated(deg_to_rad(randf_range(-4.0, 4.0)))
			world.spawn_bullet(global_position + dir * 8.0, dir, 220.0, 1.0, 1.0, 1, 0.0, "laser", 12.0)
			world.sfx_at("laser", global_position, -4.0, 0.1)
			if _shots == 0:
				_cd = COOLDOWN + randf_range(0.0, 0.6)
		return
	_cd -= delta
	if _cd <= 0.0 and can_see_target() and d < FIRE_RANGE:
		_aim_t = AIM_TIME
		world.sfx_at("servo", global_position, -8.0, 0.2)
		return
	# keep a firing distance, strafing sideways while in range
	if d > 140.0 or not can_see_target():
		desired = chase_dir(target_pos(), delta) * speed
	elif d < 70.0:
		desired = -to_p.normalized() * speed
	else:
		_strafe_t -= delta
		if _strafe_t <= 0.0 or get_slide_collision_count() > 0:
			_strafe_t = randf_range(1.0, 2.5)
			_strafe = -_strafe
		desired = to_p.normalized().orthogonal() * _strafe * speed * 0.6
	_walk(delta)


func _walk(delta: float) -> void:
	if desired.length() > 1.0:
		anim_t += delta * 6.0
	sprite.frame = int(anim_t) % 4
