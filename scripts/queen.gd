class_name Queen
extends Enemy
## The Brood Queen, boss of the Bridge: a long-bodied alien matriarch that never leaves her room.
## - Barrage: lobs 3 acid globs on and around you (5 when wounded), each leaving a poison pool.
## - Charge: rears up (red ring), then rushes in a straight line and slams whoever she hits.
## Below 50% health she gets faster and births 2 spitters on every barrage (up to 4 alive).

const CHARGE_SPEED := 190.0
const CHARGE_TIME := 0.6

var _state := "move"  # move | barrage | windup | charge | recover
var _t := 0.0
var _barrage_cd := 2.0
var _charge_cd := 4.0
var _charge_dir := Vector2.RIGHT
var _charge_hit := false
var _wounded := false
var _brood: Array[Enemy] = []


func _init() -> void:
	max_hp = 320.0
	speed = 22.0
	hurt_radius = 20.0
	body_radius = 14.0
	xp_value = 12
	sense_range = 220.0
	medpack_chance = 0.0
	heavy = true
	is_boss = true
	green_blood = true
	frames = 6
	sprite_offset = Vector2(0, -24)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/queen.png")


func on_alert() -> void:
	world.sfx_at("screech", global_position, 4.0, 0.0)
	world.sfx_at("roar", global_position, 0.0, 0.2)
	world.shake_area(5.0)
	world.on_boss_awake(self, "THE BROOD QUEEN")


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, knockback * 0.15)
	if not _wounded and not dead and hp < max_hp * 0.5:
		_wounded = true
		speed = 30.0
		world.sfx_at("screech", global_position, 4.0, 0.0)
		world.say("THE BROOD QUEEN CALLS HER BROOD", Color(0.75, 1.0, 0.35))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_barrage_cd -= delta
	_charge_cd -= delta
	match _state:
		"move":
			if d > 40.0:
				desired = chase_dir(target_pos(), delta) * speed
			anim_t += delta * 5.0
			sprite.frame = int(anim_t) % 4
			if _charge_cd <= 0.0 and can_see_target() and d < 170.0:
				_state = "windup"
				_t = 0.7
				_charge_dir = to_p.normalized()
				world.fx_ring(global_position, 30.0, _t, Color(1.0, 0.2, 0.1), false, self)
				world.sfx_at("screech", global_position, 0.0, 0.2)
			elif _barrage_cd <= 0.0 and can_see_target():
				_state = "barrage"
				_t = 0.6
				world.sfx_at("spit", global_position, 2.0, 0.0)
		"barrage":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				var n := 5 if _wounded else 3
				var at := target_pos()
				world.spawn_glob(global_position, at)
				for i in n - 1:
					world.spawn_glob(global_position, at + Vector2.from_angle(TAU * i / (n - 1) + randf()) * 40.0)
				if _wounded:
					_birth()
				_state = "move"
				_barrage_cd = 2.6 if _wounded else 3.6
		"windup":
			sprite.frame = 5
			sprite.flip_h = _charge_dir.x < 0.0
			_charge_dir = _charge_dir.slerp(to_p.normalized(), minf(1.0, delta * 2.0))  # tracks you a little
			if _t <= 0.0:
				_state = "charge"
				_t = CHARGE_TIME
				_charge_hit = false
				world.sfx_at("drag", global_position, 2.0, 0.3)
		"charge":
			sprite.frame = 5
			desired = _charge_dir * CHARGE_SPEED
			if not _charge_hit and d < hurt_radius + 8.0:
				_charge_hit = true
				hit_target(2.0, _charge_dir)
				world.shake_area(5.0)
			if _t <= 0.0 or get_slide_collision_count() > 0:
				_state = "recover"
				_t = 0.8
		"recover":
			sprite.frame = 0
			if _t <= 0.0:
				_state = "move"
				_charge_cd = 3.5 if _wounded else 5.0


func _birth() -> void:
	for i in range(_brood.size() - 1, -1, -1):
		if not is_instance_valid(_brood[i]) or _brood[i].dead:
			_brood.remove_at(i)
	for i in 2:
		if _brood.size() >= 4:
			return
		var e := world.spawn_enemy(global_position + Vector2(randf_range(-16, 16), randf_range(6, 14)), "spitter")
		if e:
			e.alert()
			_brood.append(e)


func on_death() -> void:
	world.sfx_at("screech", global_position, 4.0, 0.4)
	world.shake_area(10.0)
	world.spawn_gibs(global_position, 16, true)
	for i in 6:
		world.spawn_blood_decal(global_position + Vector2(randf_range(-28, 28), randf_range(-18, 18)), true)
	world.spawn_medpack.call_deferred(global_position + Vector2(-14, 0))
	world.spawn_medpack.call_deferred(global_position + Vector2(14, 0))
