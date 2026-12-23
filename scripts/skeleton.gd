class_name Skeleton
extends Enemy
## Crypt skeleton archer: keeps its distance, draws its bow (0.7 s) and looses a bone arrow.
## The first time it "dies" it collapses into a pile of bones and pulls itself back together
## 4 s later at half health, unless someone finishes the pile off with any hit.

const DRAW := 0.7
const PILE_TIME := 4.0

var _state := "walk"  # walk | draw | loose | pile
var _t := 0.0
var _cd := 1.0
var _reassembled := false


func _init() -> void:
	max_hp = 7.0
	speed = 26.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 210.0
	medpack_chance = 0.07
	bloodless = true
	frames = 7
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/skeleton.png")


func on_alert() -> void:
	world.sfx_at("rattle", global_position, -6.0, 0.2)


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if dead:
		return
	if _state == "pile":  # finished off for good
		super.take_damage(9999.0, dir, 0.0)
		return
	var real := amount * (Game.relic_mult("dmg") * Game.deal_damage(world.attacker, false) if amount < 1000.0 else 1.0)
	if not _reassembled and amount < 1000.0 and hp - real <= 0.0:
		_collapse()
		return
	super.take_damage(amount, dir, knockback)


func _collapse() -> void:
	hp = 1.0
	_state = "pile"
	_t = PILE_TIME
	aggro = true
	world.spawn_spark(global_position + Vector2(0, -10))
	world.sfx_at("rattle", global_position, 0.0, 0.1)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if _state == "pile":
		sprite.frame = 6
		_t -= delta
		if _t <= 0.0:
			_reassembled = true
			hp = max_hp * 0.5
			_state = "walk"
			_cd = 1.0
			world.sfx_at("rattle", global_position, 0.0, -0.2)
		return
	if not aggro:
		wander(delta)
		_walk(delta)
		return
	_t -= delta
	_cd -= delta
	match _state:
		"draw":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				var dir := to_p.normalized()
				world.spawn_bullet(global_position + dir * 8.0, dir, 190.0, 2.0, 1.4, 1, 0.0, "bone_arrow", 12.0)
				world.sfx_at("bow", global_position, -2.0, 0.2)
				_state = "loose"
				_t = 0.25
		"loose":
			sprite.frame = 5
			if _t <= 0.0:
				_state = "walk"
				_cd = randf_range(2.2, 2.8)
		_:
			if _cd <= 0.0 and can_see_target() and d < 200.0:
				_state = "draw"
				_t = DRAW
				return
			if d > 150.0 or not can_see_target():
				desired = chase_dir(target_pos(), delta) * speed
			elif d < 80.0:
				desired = -to_p.normalized() * speed
			_walk(delta)


func _walk(delta: float) -> void:
	if desired.length() > 1.0:
		anim_t += delta * 6.0
	sprite.frame = int(anim_t) % 4
