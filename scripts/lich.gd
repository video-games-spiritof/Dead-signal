class_name Lich
extends Enemy
## The Lich, boss of the Crypt. A crowned skeleton king who never leaves his tomb.
## - Bone volley: a fan of 5 bone arrows (a ring of 10 when enraged).
## - Raise dead: 2 skeleton archers climb out beside him (3 when enraged, up to 4 alive).
## - Blink: when you stay close or hit him hard, he vanishes in a purple flash and reappears
##   elsewhere in the room (a ring marks the spot).

const VOLLEY_SPEED := 180.0

var _state := "move"  # move | cast_volley | cast_raise | vanish | appear
var _t := 0.0
var _volley_cd := 2.0
var _raise_cd := 5.0
var _close_t := 0.0
var _hurt_since := 0.0
var _mad := false
var _risen: Array[Enemy] = []


func _init() -> void:
	max_hp = 320.0
	speed = 20.0
	hurt_radius = 18.0
	body_radius = 12.0
	xp_value = 12
	sense_range = 220.0
	medpack_chance = 0.0
	heavy = true
	is_boss = true
	bloodless = true
	frames = 6
	sprite_offset = Vector2(0, -24)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/lich.png")


func on_alert() -> void:
	world.sfx_at("roar", global_position, 0.0, -0.3)
	world.sfx_at("rattle", global_position, 2.0, 0.0)
	world.shake_area(4.0)
	world.on_boss_awake(self, "THE LICH")


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if _state == "vanish" or _state == "appear":
		return  # out of this world for a moment
	var before := hp
	super.take_damage(amount, dir, knockback * 0.1)
	_hurt_since += before - hp
	if not _mad and not dead and hp < max_hp * 0.5:
		_mad = true
		speed = 26.0
		world.say("THE LICH CALLS THE DEAD", Color(0.75, 0.55, 1.0))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_volley_cd -= delta
	_raise_cd -= delta
	# crowding him (he backs off, so this only fades slowly when you step away)
	_close_t = _close_t + delta if d < 75.0 else maxf(0.0, _close_t - delta * 0.5)
	anim_t += delta * 4.0
	match _state:
		"move":
			sprite.frame = int(anim_t) % 4
			if d > 120.0 or not can_see_target():
				desired = chase_dir(target_pos(), delta) * speed
			elif d < 60.0:
				desired = -to_p.normalized() * speed
			if _close_t > 1.5 or _hurt_since >= 30.0:
				_state = "vanish"
				_t = 0.4
				_hurt_since = 0.0
				_close_t = 0.0
				world.sfx_at("zip", global_position, 0.0, -0.4)
			elif _raise_cd <= 0.0 and _risen_alive() < 4:
				_state = "cast_raise"
				_t = 0.8
			elif _volley_cd <= 0.0 and can_see_target():
				_state = "cast_volley"
				_t = 0.6
		"cast_volley":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				if _mad:
					for i in 10:
						_arrow(Vector2.from_angle(to_p.angle() + TAU * i / 10.0))
				else:
					for i in 5:
						_arrow(to_p.normalized().rotated(deg_to_rad((i - 2) * 11.0)))
				world.sfx_at("bow", global_position, 2.0, -0.2)
				_state = "move"
				_volley_cd = 2.0 if _mad else 2.8
		"cast_raise":
			sprite.frame = 4
			if _t <= 0.0:
				_raise()
				_state = "move"
		"vanish":
			sprite.frame = 5
			if _t <= 0.0:
				global_position = _blink_spot(to_p + global_position)
				world.fx_ring(global_position, 26.0, 0.4, Color(0.7, 0.45, 1.0), false, self)
				world.spawn_spark(global_position + Vector2(0, -20))
				_state = "appear"
				_t = 0.4
		"appear":
			sprite.frame = 5
			if _t <= 0.0:
				_state = "move"


func _arrow(dir: Vector2) -> void:
	world.spawn_bullet(global_position + dir * 16.0, dir, VOLLEY_SPEED, 1.0, 1.6, 1, 0.0, "bone_arrow", 20.0)


## a floor spot in his room, at least 90 px from the player when possible
func _blink_spot(player_pos: Vector2) -> Vector2:
	var best := global_position
	for i in 12:
		var p := Vector2(randf_range(home.position.x + 24.0, home.end.x - 24.0),
			randf_range(home.position.y + 24.0, home.end.y - 24.0))
		var c := Vector2i((p / World.TILE).floor())
		if not world.gen.is_floor(c.x, c.y):
			continue
		best = p
		if p.distance_to(player_pos) > 90.0:
			break
	return best


func _risen_alive() -> int:
	for i in range(_risen.size() - 1, -1, -1):
		if not is_instance_valid(_risen[i]) or _risen[i].dead:
			_risen.remove_at(i)
	return _risen.size()


func _raise() -> void:
	_raise_cd = 8.0 if _mad else 11.0
	world.sfx_at("rattle", global_position, 2.0, -0.2)
	for i in (3 if _mad else 2):
		if _risen.size() >= 4:
			break
		var at := global_position + Vector2.from_angle(TAU * i / 3.0 + randf()) * 26.0
		var e := world.spawn_enemy(at, "skeleton")
		if e:
			e.alert()
			_risen.append(e)


func on_death() -> void:
	world.shake_area(8.0)
	for i in 4:
		world.spawn_spark(global_position + Vector2(randf_range(-18, 18), randf_range(-30, 0)))
	world.spawn_medpack.call_deferred(global_position + Vector2(-14, 0))
	world.spawn_medpack.call_deferred(global_position + Vector2(14, 0))
