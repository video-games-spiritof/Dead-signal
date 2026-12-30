class_name Queen
extends Enemy
## The Brood Queen, boss of the Bridge: a long-bodied alien matriarch that never leaves her room.
## - Barrage: lobs 3 acid globs on and around you (5 when wounded), each leaving a poison pool.
## - Charge: rears up (red ring), then rushes in a straight line and slams whoever she hits.
## - Brood: rushes to one of the cocoons along the walls (Cocoon) at 3 times her speed and tears it open: the 2 spitters
##   and 6 mechanical spiders trapped in it come out. There are five, once each, and players can destroy them first.
## - Ceiling drop: climbs out of reach, her shadow follows a player for 2 s, stops (it turns red), and she crashes there.
## Below 50% health she gets faster, lobs more, uses the others more often, and feeds: she runs to one of her spitters
## and eats it to heal, unless it's killed first.

const CHARGE_SPEED := 190.0
const CHARGE_TIME := 0.6
const RUSH := 3.0  ## times her speed, to a cocoon
const RUSH_MAX := 8.0  ## s: she gives up
const TEAR_TIME := 1.0
const CLIMB_TIME := 0.8
const SHADOW_TIME := 2.0
const SHADOW_SPEED := 78.0  ## px/s: a survivor walks at 82
const LOCK_TIME := 0.55  ## the shadow stops: get out of it
const FALL_TIME := 0.18
const DROP_RADIUS := 36.0
const DROP_DAMAGE := 5.0
const EAT_TIME := 1.5
const EAT_HEAL := 0.1  ## of her max health

var _state := "move"  # move | barrage | windup | charge | recover | rush | tear | climb | shadow | lock | fall | prey | eat
var _t := 0.0
var _barrage_cd := 2.0
var _charge_cd := 4.0
var _charge_dir := Vector2.RIGHT
var _charge_hit := false
var _wounded := false
var _brood: Array[Enemy] = []
var _spiders: Array[Enemy] = []
var _brood_cd := 6.0
var _cocoon: Cocoon
var _drop_cd := 10.0
var _feed_cd := 6.0
var _prey: Enemy
var _layers := Vector2i.ZERO  ## her collision layer and mask, while she's up there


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


## up there (every machine: friends only know her pose)
func out_of_reach() -> bool:
	return sprite.frame in [9, 13]


func apply_net(pos: Vector2, frame_i: int, tint: Color) -> void:
	super.apply_net(pos, frame_i, tint)
	disguised = frame_i in [9, 13]


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if out_of_reach() and amount < 1000.0:
		return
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
	_drop_cd -= delta * Game.boss_cd_rate()
	_feed_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			if d > 40.0 or not can_see_target():  # no hiding behind the portal
				desired = chase_dir(target_pos(), delta) * speed
			anim_t += delta * 5.0
			sprite.frame = int(anim_t) % 4
			if ready_to_attack() and _wounded and _feed_cd <= 0.0 and _pick_prey():
				_state = "prey"
				_t = 5.0
				leashed = false
				_path = PackedVector2Array()
				_repath = 0.0
				world.fx_ring(_prey.global_position, 18.0, 1.0, Color(1.0, 0.3, 0.6), true, _prey)
				world.sfx_at("alien_boss", global_position, 0.0, 0.5)
			elif ready_to_attack() and _drop_cd <= 0.0:
				_state = "climb"
				_t = CLIMB_TIME
				world.sfx_at("alien_boss", global_position, 2.0, 0.15)
				world.sfx_at("drag", global_position, 0.0, 0.5)
			elif ready_to_attack() and _brood_cd <= 0.0 and _pick_cocoon():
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
				_charge_cd = maxf(_charge_cd, 3.5 if _wounded else 5.0)
		"rush":
			anim_t += delta * 14.0
			sprite.frame = int(anim_t) % 4
			var to := _cocoon.front() - global_position
			if _cocoon.torn:  # they got to it first
				_brood_over()
			elif to.length() < 9.0 or global_position.distance_to(_cocoon.global_position) < 30.0:
				_state = "tear"
				_t = TEAR_TIME
				world.sfx_at("snap", _cocoon.global_position, 2.0, -0.4)
			elif _t <= 0.0:
				_brood_over()
			else:
				desired = _wide_dir(_cocoon.front(), delta, world.has_los(global_position, _cocoon.front())) * speed * RUSH
		"tear":
			sprite.frame = 6 + int(_t * 7.0) % 2  # her head goes in and out
			if _cocoon.torn:
				_brood_over()
			elif _t <= 0.0:
				world.tear_cocoon(_cocoon)
				for i in Cocoon.SPITTERS:
					_let_out("spitter", _cocoon.landing(i), 7.0, _brood)
				for i in Cocoon.SPIDERS:
					_let_out("mech_spider", _cocoon.spider_spot(i), 4.0, _spiders)
				_brood_over()
		"climb":
			sprite.frame = 8
			if _t <= 0.0:
				_state = "shadow"
				_t = SHADOW_TIME
				sprite.frame = 9
				disguised = true  # nothing aims at her
				_layers = Vector2i(collision_layer, collision_mask)
				collision_layer = 0
				collision_mask = 0
		"shadow":
			sprite.frame = 9
			var to := _under(target_player.global_position) - global_position
			desired = (to * 6.0).limit_length(SHADOW_SPEED)
			if _t <= 0.0:
				_state = "lock"
				_t = LOCK_TIME
				global_position = _landing(global_position)
				world.sfx_at("alien_boss", global_position, 4.0, 0.4)
		"lock":
			sprite.frame = 13  # her shadow turns red, on every machine
			if _t <= 0.0:
				_state = "fall"
				_t = FALL_TIME
				sprite.frame = 10
				disguised = false
		"fall":
			sprite.frame = 10
			if _t <= 0.0:
				_crash()
		"prey":
			anim_t += delta * 14.0
			sprite.frame = int(anim_t) % 4
			if not _hold_prey() or _t <= 0.0:
				_fed(false)
			elif global_position.distance_to(_prey.global_position) < body_radius + _prey.body_radius + 8.0:
				_state = "eat"
				_t = EAT_TIME
				world.fx_ring(global_position, 26.0, EAT_TIME, Color(1.0, 0.3, 0.6), true, self)
			else:
				desired = _wide_dir(_prey.global_position, delta, world.has_los(global_position, _prey.global_position)) * speed * RUSH
		"eat":
			sprite.frame = 11 + int(_t * 6.0) % 2
			if not _hold_prey():
				_fed(false)
			elif _t <= 0.0:
				_fed(true)


func _let_out(what: String, at: Vector2, wide: float, list: Array[Enemy]) -> void:
	_summon(what, at if world.fits_at(at, wide) else global_position + Vector2(randf_range(-16, 16), randf_range(6, 14)), list)


## as far as she can go over there: she stays in her room
func _under(at: Vector2) -> Vector2:
	return at.clamp(home.position + Vector2.ONE * 4.0, home.end - Vector2.ONE * 4.0) if home.has_area() else at


## the nearest spot to `at` where all of her fits
func _landing(at: Vector2) -> Vector2:
	if world.fits_at(at, body_radius):
		return at
	for far in range(6, 80, 6):
		for i in 12:
			var p := _under(at + Vector2.from_angle(TAU * i / 12) * far)
			if world.fits_at(p, body_radius):
				return p
	return at


func _crash() -> void:
	collision_layer = _layers.x
	collision_mask = _layers.y
	world.sfx_at("slam", global_position, 5.0, -0.2)
	world.shake_area(9.0)
	world.fx_ring(global_position, DROP_RADIUS + 10.0, 0.25, Color(0.75, 1.0, 0.35))
	for p in world.alive_players():
		var to := p.global_position - global_position
		if to.length() <= DROP_RADIUS + Hitbox.PLAYER:
			p.hurt(DROP_DAMAGE, to.normalized())
	_state = "recover"
	_t = 1.2  # the moment to hurt her
	_drop_cd = 10.0 if _wounded else 15.0


## one of her spitters to eat: the nearest
func _pick_prey() -> bool:
	_prey = null
	if hp > max_hp * 0.5:
		return false
	_count_alive(_brood)
	for e in _brood:
		if _prey == null or e.global_position.distance_to(global_position) < _prey.global_position.distance_to(global_position):
			_prey = e
	return _prey != null


## it doesn't run from her. False: somebody killed it
func _hold_prey() -> bool:
	if not is_instance_valid(_prey) or _prey.dead:
		return false
	_prey.stun = maxf(_prey.stun, 0.2)
	return true


func _fed(ate: bool) -> void:
	if ate:
		hp = minf(max_hp, hp + max_hp * EAT_HEAL)
		world.spawn_gibs(_prey.global_position, 8, true)
		world.sfx_at("splat", global_position, 4.0, -0.2)
		world.fx_ring(global_position, 30.0, 0.4, Color(0.4, 1.0, 0.5), false, self)
		_prey.vanish()
	_prey = null
	_state = "move"
	leashed = home.has_area()
	_feed_cd = 14.0
	attack_done()


## the nearest one that's still whole, unless enough of what came out of the last ones is alive
func _pick_cocoon() -> bool:
	_cocoon = null
	if _count_alive(_brood) > Cocoon.SPITTERS or _count_alive(_spiders) > Cocoon.SPIDERS:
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
