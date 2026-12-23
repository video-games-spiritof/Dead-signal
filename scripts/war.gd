class_name War
extends Rider
## War, the second rider: a horned knight in red iron on a red horse, a great sword in hand.
## A brawler who rides straight at you.
## - Sweep: a red cone shows in front of him, then the sword sweeps it (3).
## - Leap: a ring marks a spot near you; he lands there (3 under him) and leaves a ring of fire
##   that burns players for 4 s.
## - War horn: calls 3 zombie soldiers (up to 6 alive).
## - Enraged (below 50%): fire patches keep bursting out of the floor around the hall (a warning
##   ring first), and every sweep comes twice.

const SWEEP_REACH := 74.0
const SWEEP_ARC := 120.0
const LEAP_TIME := 0.6
const LEAP_RADIUS := 36.0
const RED := Color(1.0, 0.25, 0.15)

var _state := "move"  # move | windup | sweep | aim_leap | leap | land | horn
var _t := 0.0
var _sweep_cd := 0.5
var _leap_cd := 5.0
var _horn_cd := 6.0
var _fire_cd := 2.5
var _sweeps_left := 0
var _dir := Vector2.RIGHT
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _fires: Array = []  ## [position, time left] of each fire patch about to burst


func _init() -> void:
	super._init()
	max_hp = 1400.0
	speed = 46.0
	display_name = "WAR, THE SECOND RIDER"


func _texture() -> Texture2D:
	return preload("res://assets/sprites/war.png")


func on_enraged() -> void:
	speed = 56.0
	world.sfx_at("roar", global_position, 4.0, -0.2)
	world.say("WAR SETS THE HALL ABLAZE", RED)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_tick_fires(delta)
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_sweep_cd -= delta * Game.boss_cd_rate()
	_leap_cd -= delta * Game.boss_cd_rate()
	_horn_cd -= delta * Game.boss_cd_rate()
	_fire_cd -= delta * Game.boss_cd_rate()
	if mad and _fire_cd <= 0.0:
		_fire_cd = 2.5
		_mark_fire()
	match _state:
		"move":
			anim_t += delta * 7.0
			sprite.frame = int(anim_t) % 4
			if d > 30.0:
				desired = chase_dir(target_pos(), delta) * speed
			if ready_to_attack() and _sweep_cd <= 0.0 and d < SWEEP_REACH - 8.0:
				_sweeps_left = 2 if mad else 1
				_start_sweep(to_p)
			elif ready_to_attack() and _leap_cd <= 0.0 and d > 90.0 and can_see_target():
				_state = "aim_leap"
				_t = 1.0
				_to = in_hall(target_pos())
				world.fx_ring(_to, LEAP_RADIUS, _t, RED, false, null)
				world.sfx_at("roar", global_position, 0.0, 0.2)
			elif ready_to_attack() and _horn_cd <= 0.0 and minions_alive() < 6:
				_state = "horn"
				_t = 0.7
				world.sfx_at("roar", global_position, 4.0, -0.4)
		"windup":
			sprite.frame = 4
			sprite.flip_h = _dir.x < 0.0
			if _t <= 0.0:
				hit_arc(_dir, SWEEP_REACH, SWEEP_ARC, 3.0)
				world.fx_slash(global_position + Vector2(0, -10), _dir.angle(), SWEEP_REACH,
					deg_to_rad(SWEEP_ARC), Color(1.0, 0.5, 0.3))
				world.sfx_at("swing", global_position, 2.0, -0.3)
				world.shake_area(2.0)
				_sweeps_left -= 1
				_state = "sweep"
				_t = 0.25
		"sweep":
			sprite.frame = 0
			if _t <= 0.0:
				if _sweeps_left > 0:
					_start_sweep(to_p)
				else:
					_state = "move"
					attack_done()
					_sweep_cd = 1.2 if mad else 1.8
		"aim_leap":
			sprite.frame = 5
			if _t <= 0.0:
				_state = "leap"
				_t = LEAP_TIME
				_from = global_position
				world.sfx_at("drag", global_position, 2.0, 0.2)
		"leap":
			sprite.frame = 5
			var k := 1.0 - maxf(0.0, _t) / LEAP_TIME
			global_position = _from.lerp(_to, k)
			sprite.offset = sprite_offset + Vector2(0, -sin(k * PI) * 40.0)  # the arc of the jump
			if _t <= 0.0:
				sprite.offset = sprite_offset
				global_position = _to
				hit_around(_to, LEAP_RADIUS, 3.0)
				world.shake_area(7.0)
				world.sfx_at("slam", _to, 2.0, -0.3)
				for i in 10:
					var at := _to + Vector2.from_angle(TAU * i / 10.0) * (LEAP_RADIUS + 8.0)
					world.spawn_hazard(at, 10.0, 4.0, 0.0, false, "hellfire")
				_state = "land"
				_t = 0.6
		"land":
			sprite.frame = 0
			if _t <= 0.0:
				_state = "move"
				attack_done()
				_leap_cd = 5.0 if mad else 7.0
		"horn":
			sprite.frame = 4
			if _t <= 0.0:
				call_minions("zombie", 3, 6)
				_state = "move"
				attack_done()
				_horn_cd = 14.0


func _start_sweep(to_p: Vector2) -> void:
	_state = "windup"
	_t = 0.5 if _sweeps_left > 1 or not mad else 0.35
	_dir = to_p.normalized()
	# the cone he's about to sweep, shown in red
	world.fx_slash(global_position + Vector2(0, -6), _dir.angle(), SWEEP_REACH, deg_to_rad(SWEEP_ARC),
		Color(1.0, 0.1, 0.05, 0.6))


## enraged: a patch of floor glows, then bursts into fire
func _mark_fire() -> void:
	var players := players_in_hall()
	var at := Vector2(randf_range(home.position.x, home.end.x), randf_range(home.position.y, home.end.y))
	if not players.is_empty() and randf() < 0.6:
		var p: Player = players[randi() % players.size()]
		at = in_hall(p.global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
	world.fx_ring(at, 16.0, 0.8, RED, false, null)
	_fires.append([at, 0.8])


func _tick_fires(delta: float) -> void:
	for i in range(_fires.size() - 1, -1, -1):
		_fires[i][1] -= delta
		if _fires[i][1] <= 0.0:
			world.spawn_hazard(_fires[i][0], 16.0, 5.0, 0.0, false, "hellfire")
			_fires.remove_at(i)
