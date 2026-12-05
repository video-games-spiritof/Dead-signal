class_name Patient
extends Enemy
## Asylum patient in a straitjacket: shuffles toward you, shakes for a moment, then charges headfirst
## in a straight line. Dodge it and it slams into the wall, dazed for a while (free hits).

const CHARGE_SPEED := 170.0
const DAMAGE := 1.5

var _state := "chase"  # chase | windup | charge | dazed
var _t := 0.0
var _cd := 1.0
var _dir := Vector2.RIGHT
var _hit := false


func _init() -> void:
	max_hp = 6.0
	speed = 26.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 190.0
	medpack_chance = 0.08
	frames = 7
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/patient.png")


func on_alert() -> void:
	world.sfx_at("groan1", global_position, -4.0, 0.3)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		wander(delta)
		_walk(delta)
		return
	_t -= delta
	_cd -= delta
	match _state:
		"chase":
			desired = chase_dir(target_pos(), delta) * speed
			_walk(delta)
			if _cd <= 0.0 and can_see_target() and d < 150.0:
				_state = "windup"
				_t = 0.55
				_dir = to_p.normalized()
				world.sfx_at("groan2", global_position, 0.0, 0.1)
		"windup":
			sprite.frame = 4
			_dir = _dir.slerp(to_p.normalized(), minf(1.0, delta * 4.0))
			sprite.flip_h = _dir.x < 0.0
			sprite.offset.x = randf_range(-1.0, 1.0)  # shaking
			if _t <= 0.0:
				sprite.offset.x = 0.0
				_state = "charge"
				_t = 0.9
				_hit = false
				world.sfx_at("drag", global_position, -2.0, 0.3)
		"charge":
			sprite.frame = 5
			sprite.flip_h = _dir.x < 0.0
			desired = _dir * CHARGE_SPEED
			if not _hit and d < hurt_radius + 8.0:
				_hit = true
				hit_target(DAMAGE, _dir)
			if _t < 0.8 and get_slide_collision_count() > 0 and not _hit:
				_state = "dazed"  # straight into the wall
				_t = 1.4
				world.sfx_at("clank", global_position, 0.0, 0.0)
				world.spawn_spark(global_position + Vector2(_dir.x * 8.0, -16.0))
			elif _t <= 0.0:
				_state = "chase"
				_cd = randf_range(1.8, 2.6)
		"dazed":
			sprite.frame = 6
			if _t <= 0.0:
				_state = "chase"
				_cd = 1.5


func _walk(delta: float) -> void:
	if desired.length() > 1.0:
		anim_t += delta * 6.0
	sprite.frame = int(anim_t) % 4
