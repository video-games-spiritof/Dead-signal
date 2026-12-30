class_name Queen
extends Enemy
## The Brood Queen, boss of the Bridge: a long-bodied alien matriarch that never leaves her room.
## - Barrage: lobs 3 acid globs on and around you (5 when wounded), each leaving a poison pool.
## - Charge: rears up (red ring), then rushes in a straight line and slams whoever she hits.
## - Brood: rushes to one of the cocoons along the walls (Cocoon) at 3 times her speed and tears it open: the 2 spitters
##   trapped in it come out. There are five, once each, and never more than 4 of her spitters at a time.
## Below 50% health she gets faster, lobs more and goes to her cocoons more often.

const CHARGE_SPEED := 190.0
const CHARGE_TIME := 0.6
const RUSH := 3.0  ## times her speed, to a cocoon
const RUSH_MAX := 8.0  ## s: she gives up
const TEAR_TIME := 1.0
const BROOD_MAX := 4

var _state := "move"  # move | barrage | windup | charge | recover | rush | tear
var _t := 0.0
var _barrage_cd := 2.0
var _charge_cd := 4.0
var _charge_dir := Vector2.RIGHT
var _charge_hit := false
var _wounded := false
var _brood: Array[Enemy] = []
var _brood_cd := 6.0
var _cocoon: Cocoon


func _init() -> void:
	max_hp = 384.0
	speed = 22.0
	hurt_radius = 20.0
	body_radius = 14.0
	xp_value = 12
	sense_range = 220.0
	heavy = true
	is_boss = true
	green_blood = true
	sprite_offset = Vector2(0, -24)


func on_alert() -> void:
	world.sfx_at("alien_boss", global_position, 4.0, 0.0)
	world.sfx_at("roar", global_position, 0.0, 0.2)
	world.shake_area(5.0)
	world.on_boss_awake(self, "THE BROOD QUEEN")


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, knockback)
	if not _wounded and not dead and hp < max_hp * 0.5:
		_wounded = true
		_brood_cd = 0.0
		speed = 30.0
		world.sfx_at("alien_boss", global_position, 4.0, 0.0)
		world.say("THE BROOD QUEEN WANTS HER BROOD FREE", Color(0.75, 1.0, 0.35))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_barrage_cd -= delta * Game.boss_cd_rate()
	_charge_cd -= delta * Game.boss_cd_rate()
	_brood_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			if d > 40.0 or not can_see_target():  # no hiding behind the portal
				desired = chase_dir(target_pos(), delta) * speed
			anim_t += delta * 5.0
			sprite.frame = int(anim_t) % 4
			if ready_to_attack() and _brood_cd <= 0.0 and _pick_cocoon():
				_state = "rush"
				_t = RUSH_MAX
				leashed = false  # the leash looks further than she goes: a cocoon is always in her room
				_path = PackedVector2Array()
				_repath = 0.0
				world.fx_ring(_cocoon.global_position, 26.0, 1.2, Color(0.75, 1.0, 0.35), false, null)
				world.sfx_at("alien_boss", global_position, 2.0, 0.3)
			elif ready_to_attack() and _charge_cd <= 0.0 and can_see_target() and d < 170.0:
				_state = "windup"
				_t = 0.7
				_charge_dir = to_p.normalized()
				world.fx_ring(global_position, 30.0, _t, Color(1.0, 0.2, 0.1), false, self)
				world.sfx_at("alien_boss", global_position, 0.0, 0.2)
			elif ready_to_attack() and _barrage_cd <= 0.0 and can_see_target():
				_state = "barrage"
				_t = 0.6
				world.sfx_at("spit", global_position, 2.0, 0.0)
		"barrage":
			sprite.frame = 4
			if _t <= 0.0:
				var n := 5 if _wounded else 3
				var at := target_pos()
				world.spawn_glob(global_position, at)
				for i in n - 1:
					world.spawn_glob(global_position, at + Vector2.from_angle(TAU * i / (n - 1) + randf()) * 40.0)
				_state = "move"
				attack_done()
				_barrage_cd = 2.6 if _wounded else 3.6
		"windup":
			sprite.frame = 5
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
				attack_done()
				_charge_cd = 3.5 if _wounded else 5.0
		"rush":
			anim_t += delta * 14.0
			sprite.frame = int(anim_t) % 4
			var to := _cocoon.front() - global_position
			if to.length() < 9.0 or global_position.distance_to(_cocoon.global_position) < 30.0:
				_state = "tear"
				_t = TEAR_TIME
				world.sfx_at("snap", _cocoon.global_position, 2.0, -0.4)
			elif _t <= 0.0:
				_brood_over()
			else:
				desired = _wide_dir(_cocoon.front(), delta, world.has_los(global_position, _cocoon.front())) * speed * RUSH
		"tear":
			sprite.frame = 6 + int(_t * 7.0) % 2  # her head goes in and out
			if _t <= 0.0:
				world.tear_cocoon(_cocoon)
				for i in Cocoon.HOLDS:
					var at := _cocoon.landing(i)
					_summon("spitter", at if world.fits_at(at, 7.0) else global_position + Vector2(randf_range(-16, 16), randf_range(6, 14)), _brood)
				_brood_over()


## the nearest one that's still whole, unless enough of her brood is out
func _pick_cocoon() -> bool:
	_cocoon = null
	if _count_alive(_brood) > BROOD_MAX - Cocoon.HOLDS:
		return false
	for c in world.cocoons:
		if not c.torn and (_cocoon == null or c.global_position.distance_to(global_position) < _cocoon.global_position.distance_to(global_position)):
			_cocoon = c
	return _cocoon != null


func _brood_over() -> void:
	_state = "move"
	leashed = home.has_area()
	_brood_cd = 7.0 if _wounded else 12.0
	attack_done()


func on_death() -> void:
	world.sfx_at("alien_boss", global_position, 4.0, 0.4)
	world.shake_area(10.0)
	world.spawn_gibs(global_position, 16, true)
	for i in 6:
		world.spawn_blood_decal(global_position + Vector2(randf_range(-28, 28), randf_range(-18, 18)), true)
