class_name Screamer
extends Enemy
## Asylum screamer: a frail patient that never attacks. It keeps its distance, and when it sees you
## it raises its arms (yellow ring) and shrieks: everyone in the ring who can see it is frozen for
## a moment, and every monster within earshot comes running.

const RADIUS := 110.0
const WINDUP := 0.6
const DAZE := 0.8

var _cd := 1.0
var _windup := 0.0


func _init() -> void:
	max_hp = 6.0
	speed = 28.0
	hurt_radius = 8.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 200.0
	medpack_chance = 0.06
	frames = 5
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/screamer.png")


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		wander(delta)
		_walk(delta)
		return
	if _windup > 0.0:
		_windup -= delta
		sprite.frame = 4
		if _windup <= 0.0:
			_shriek()
		return
	_cd -= delta
	if _cd <= 0.0 and can_see_target() and d < RADIUS * 1.3:
		_windup = WINDUP
		world.fx_ring(global_position, RADIUS, WINDUP, Color(1.0, 0.9, 0.3), false, self)
		return
	if d < 90.0:
		desired = -to_p.normalized() * speed
	elif d > 160.0 or not can_see_target():
		desired = chase_dir(target_pos(), delta) * speed
	_walk(delta)


func _shriek() -> void:
	_cd = randf_range(5.5, 7.0)
	world.sfx_at("wail", global_position, 2.0, 0.1)
	world.shake_area(3.0)
	world.make_noise(global_position, 320.0)
	for p in world.alive_players():
		if p.global_position.distance_to(global_position) < RADIUS and world.has_los(global_position, p.global_position):
			p.daze(DAZE)
			world.fx_ring(p.global_position, 14.0, DAZE, Color(1.0, 0.9, 0.3), false, p)


func _walk(delta: float) -> void:
	if desired.length() > 1.0:
		anim_t += delta * 6.0
	sprite.frame = int(anim_t) % 4
