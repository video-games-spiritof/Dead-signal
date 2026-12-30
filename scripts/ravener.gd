class_name Ravener
extends Enemy
## The Ravener, boss of the Cantina: a huge green mutant hound with no lair. It prowls the whole area until
## it finds someone. Little health for a boss, but its bite is the worst in the facility.
## - Heavy bite: no warning at all, on whoever it can reach.
## - Pounce: it crouches (red ring), charges, then leaps where you stand (a ring marks the spot) and bites
##   whoever is still there.
## Between two attacks it circles you, out of reach. Enraged (below 50%): faster, crouches for less long, and
## pounces twice in a row.

const BITE_REACH := 27.0
const BITE_DMG := 7.0
const CHARGE_SPEED := 200.0
const CHARGE_TIME := 0.9
const LEAP_FROM := 62.0  ## it leaps once this close
const LEAP_TIME := 0.42
const LEAP_RADIUS := 21.0
const LEAP_DMG := 9.0
const CIRCLE := 125.0  ## how far it stays while it waits
const RED := Color(1.0, 0.2, 0.1)

var _state := "move"  # move | crouch | charge | leap | bite | land
var _t := 0.0
var _pounce_cd := 1.5
var _dir := Vector2.RIGHT
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _again := false  ## enraged: a second pounce follows
var _mad := false
var _side := 1.0  ## which way it circles
var _side_t := 0.0
var _goal := Vector2.INF  ## where it prowls to
var _goal_t := 0.0


func _init() -> void:
	max_hp = 120.0
	speed = 76.0  # a survivor runs at 82
	hurt_radius = 14.0
	body_radius = 8.0
	xp_value = 12
	sense_range = 230.0
	heavy = true
	is_boss = true
	never_sleeps = true
	green_blood = true
	sprite_offset = Vector2(0, -16)


func _ready() -> void:
	super._ready()
	if not puppet:
		collision_mask &= ~4  # it runs through the others


func on_alert() -> void:
	world.sfx_at("roar", global_position, 4.0, 0.1)
	world.sfx_at("hound_growl", global_position, 4.0, 0.0)
	world.shake_area(4.0)
	world.on_boss_awake(self, "THE RAVENER")


func on_hurt() -> void:
	if not _mad and hp > 0.0 and hp < max_hp * 0.5:
		_mad = true
		speed = 90.0
		attack_pause = minf(attack_pause, 0.6)
		world.sfx_at("roar", global_position, 4.0, 0.3)
		world.shake_area(5.0)
		world.say("THE RAVENER SMELLS ITS OWN BLOOD", Color(0.6, 1.0, 0.35))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		_prowl(delta)
		return
	_t -= delta
	_pounce_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			_move(delta, to_p, d)
		"crouch":
			sprite.frame = 4
			_dir = to_p.normalized()
			if _t <= 0.0:
				_state = "charge"
				_t = CHARGE_TIME
				world.sfx_at("bark", global_position, 3.0, -0.3)
		"charge":
			_stride(delta, 19.2)
			_dir = _dir.slerp(to_p.normalized(), minf(1.0, delta * 3.0))
			desired = _dir * CHARGE_SPEED
			if d < LEAP_FROM or _t <= 0.0 or (_t < CHARGE_TIME - 0.15 and get_slide_collision_count() > 0):
				_leap()
		"leap":
			sprite.frame = 5
			var k := 1.0 - maxf(0.0, _t) / LEAP_TIME
			global_position = _from.lerp(_to, k)
			sprite.offset = sprite_offset + Vector2(0, -sin(k * PI) * 22.0)
			if _t <= 0.0:
				sprite.offset = sprite_offset
				_land()
		"bite":
			sprite.frame = 7
			desired = to_p.normalized() * clampf((d - 28.0) * 10.0, 0.0, speed)
			if _t <= 0.0 or d > 62.0:  # done with that piece, or you got away
				_state = "move"
				attack_done()
		"land":
			sprite.frame = 6 if _t > 0.3 else 0
			if _t <= 0.0:
				if _again:
					_again = false
					_crouch(0.35)
				else:
					_state = "move"
					attack_done()
					_pounce_cd = 1.5 if _mad else 2.5


func _move(delta: float, to_p: Vector2, d: float) -> void:
	if ready_to_attack():
		if d < BITE_REACH and can_see_target():
			_bite(to_p)
			return
		if _pounce_cd <= 0.0 and d < 200.0 and d > 40.0 and can_see_target() and _open_ground(to_p):
			_again = _mad
			_crouch(0.45 if _mad else 0.7)
			return
		desired = chase_dir(target_pos(), delta) * speed * (1.35 if d > 200.0 else 1.0)
	elif can_see_target() and d < 170.0:  # it waits for its moment, going round you
		_side_t -= delta
		if _side_t <= 0.0 or get_slide_collision_count() > 0 and _side_t < 1.0:
			_side_t = randf_range(1.4, 2.6)
			_side = -_side
		var out := -to_p.normalized()
		desired = (out.orthogonal() * _side + out * clampf((CIRCLE - d) / 30.0, -1.0, 1.0)).normalized() * speed * 0.8
	else:
		desired = chase_dir(target_pos(), delta) * speed
	_stride(delta, 8.0)


## it doesn't charge into a table
func _open_ground(to_p: Vector2) -> bool:
	return world.clear_way(global_position, global_position + to_p.normalized() * maxf(0.0, to_p.length() - LEAP_FROM), body_radius) >= 1.0


func _bite(to_p: Vector2) -> void:
	_state = "bite"
	_t = 0.6
	sprite.frame = 7
	hit_target(BITE_DMG, to_p.normalized())
	world.sfx_at("bark", global_position, 4.0, -0.3)
	world.sfx_at("hit", global_position, 4.0, -0.3)
	world.shake_area(5.0)


func _crouch(time: float) -> void:
	_state = "crouch"
	_t = time
	world.fx_ring(global_position, 26.0, time, RED, true, self)
	world.sfx_at("hound_growl", global_position, 3.0, 0.1)


func _leap() -> void:
	_state = "leap"
	_t = LEAP_TIME
	_from = global_position
	var way := target_pos() - _from
	if way.length() > LEAP_FROM * 1.4:  # lost him: it lands short
		way = _dir * LEAP_FROM
	_to = _from + way
	var wall := world.ray_end(_from, _to)
	if wall.distance_to(_to) > 1.0:
		_to = wall - way.normalized() * minf(12.0, _from.distance_to(wall))
	_to = world.open_near(_to)
	world.fx_ring(_to, LEAP_RADIUS, LEAP_TIME, RED, false, null)


func _land() -> void:
	global_position = _to
	velocity = Vector2.ZERO
	_state = "land"
	_t = 0.4 if _again else 0.9
	for p in world.alive_players():
		if p.global_position.distance_to(_to) <= LEAP_RADIUS:
			p.hurt(LEAP_DMG, _from.direction_to(_to))
	if _struct_alive() and _struct.global_position.distance_to(_to) <= LEAP_RADIUS:
		hit_target(LEAP_DMG, _from.direction_to(_to))
	world.sfx_at("slam", _to, 0.0, 0.1)
	world.sfx_at("bark", _to, 3.0, -0.3)
	world.shake_area(4.0)


## from room to room, never into the station, until it finds someone
func _prowl(delta: float) -> void:
	_goal_t -= delta
	if _goal == Vector2.INF or _goal_t <= 0.0 or global_position.distance_to(_goal) < 24.0:
		_goal = world.prowl_point(global_position)
		_goal_t = 25.0
	desired = path_dir(_goal, delta) * speed * 0.5
	_stride(delta, 5.6 if desired != Vector2.ZERO else 0.0)
