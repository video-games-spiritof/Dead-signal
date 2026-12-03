class_name Stalker
extends Enemy
## Fast insectoid alien: sprints at you, crouches, then lunges in a straight line.

const RUN := 105.0
const DASH := 250.0
const DASH_TIME := 0.32
const CROUCH := 0.32

var _state := "run"  # run | crouch | dash | recover
var _t := 0.0
var _dash_dir := Vector2.ZERO
var _hit_done := false


func _init() -> void:
	max_hp = 4.0
	speed = RUN
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 240.0
	medpack_chance = 0.1
	frames = 4
	sprite_offset = Vector2(0, -12)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/stalker.png")


func on_alert() -> void:
	Sfx.play_at("screech", global_position, -2.0, 0.2)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		wander(delta)
		_anim(delta, 0.5)
		return
	_t -= delta
	match _state:
		"run":
			desired = chase_dir(world.player.global_position, delta) * RUN
			_anim(delta, 1.6)
			if d < 85.0 and d > 20.0 and world.has_los(global_position, world.player.global_position):
				_state = "crouch"
				_t = CROUCH
				_dash_dir = to_p.normalized()
				Sfx.play_at("screech", global_position, -6.0, 0.3)
		"crouch":
			desired = Vector2.ZERO
			_dash_dir = _dash_dir.slerp(to_p.normalized(), minf(1.0, delta * 6.0))
			sprite.frame = 2
			sprite.flip_h = _dash_dir.x < 0.0
			if _t <= 0.0:
				_state = "dash"
				_t = DASH_TIME
				_hit_done = false
		"dash":
			desired = _dash_dir * DASH
			_anim(delta, 3.0)
			if not _hit_done and d < 15.0:
				_hit_done = true
				world.player.hurt(1, _dash_dir)
			if _t <= 0.0:
				_state = "recover"
				_t = 0.55
		"recover":
			desired = Vector2.ZERO
			sprite.frame = 1
			if _t <= 0.0:
				_state = "run"


func _anim(delta: float, rate: float) -> void:
	anim_t += delta * 8.0 * rate
	sprite.frame = int(anim_t) % 4
