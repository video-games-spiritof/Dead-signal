class_name Zombie
extends Enemy
## Slow shambler with a bone blade. Telegraphs every swing.

const WINDUP := 0.45
const RECOVER := 0.9
const REACH := 20.0

var _windup := 0.0
var _recover := 0.0
var _groan_t := 0.0


func _init() -> void:
	max_hp = 6.0
	speed = 27.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 1
	sense_range = 170.0
	frames = 5
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/zombie.png")


func on_alert() -> void:
	Sfx.play_at("groan1" if randf() < 0.5 else "groan2", global_position, -2.0, 0.2)
	_groan_t = randf_range(4.0, 9.0)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		wander(delta)
		_anim(delta)
		return
	_groan_t -= delta
	if _groan_t <= 0.0:
		_groan_t = randf_range(5.0, 10.0)
		Sfx.play_at("groan1" if randf() < 0.5 else "groan2", global_position, -6.0, 0.25)
	if _windup > 0.0:
		_windup -= delta
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		if _windup <= 0.0:
			if d < REACH + 4.0:
				world.player.hurt(1, to_p.normalized())
			_recover = RECOVER
		return
	if _recover > 0.0:
		_recover -= delta
		desired = to_p.normalized() * speed * 0.3
		_anim(delta)
		return
	if d < REACH:
		_windup = WINDUP
		return
	# speed up a little when close: the lurch
	var s := speed * (1.35 if d < 70.0 else 1.0)
	desired = chase_dir(world.player.global_position, delta) * s
	_anim(delta)


func _anim(delta: float) -> void:
	if desired.length() > 1.0:
		anim_t += delta * 5.0
	sprite.frame = int(anim_t) % 4
