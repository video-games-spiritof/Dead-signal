class_name GreenBoss
extends Rival
## Green, the Bruiser, with the kit he'll give you:
## - Chainsaw: revs up, then cuts everything in front of him as long as you stay in reach (2).
## - Stim: x1.7 speed for 3.5 s (he glows green); recovers a little health.
## - Shock burst: a green ring, then a blast all around (4), and he dashes back.
## - Aspiration: a wide ring closes in for 1 s, then drags everyone still inside to him, dazed.
## Below 50%: faster, abilities come back sooner, and the aspiration leaves flames around him.

const SAW_REACH := 36.0
const SAW_EVERY := 0.35
const REV := 0.4
const PULL_RADIUS := 130.0
const BURST_RADIUS := 60.0
const LIME := Color(0.45, 1.0, 0.45)

var _state := "hunt"  # hunt | burst | dash | pull
var _t := 0.0
var _saw := 0.0  ## how long the blade has been running
var _saw_t := 0.0
var _stim_t := 0.0
var _stim_cd := 4.0
var _burst_cd := 3.0
var _pull_cd := 6.0


func _init() -> void:
	super._init()
	rival = "green"
	display_name = "THE BRUISER"
	taunt = "THE BRUISER TURNS TO YOU"
	color = LIME
	_hand_icon = 4
	max_hp = 500.0
	speed = 70.0


func _texture() -> Texture2D:
	return preload("res://assets/sprites/player_green.png")


func on_enraged() -> void:
	speed = 78.0
	world.say("THE BRUISER REVS HARDER", color)


func status_tint() -> Color:
	return Color(0.7, 1.5, 0.7) if _stim_t > 0.0 and flash <= 0.0 else super.status_tint()


func hand_shake() -> float:
	return sin(Time.get_ticks_msec() * 0.03) * 0.12


func show_fight(delta: float, to: Vector2, d: float) -> void:
	if d > 20.0:
		desired = chase_dir(foe.global_position, delta) * speed
	_look(delta, to)
	if _run_saw(delta, d):
		foe.take_damage(5.0, to.normalized(), 50.0)


## true each time the blade bites something within reach
func _run_saw(delta: float, d: float) -> bool:
	if d > SAW_REACH + 6.0:
		_saw = maxf(0.0, _saw - delta)
		return false
	if _saw <= 0.0:
		world.sfx_at("chainsaw", global_position, -2.0, 0.1)
	_saw += delta
	_saw_t -= delta
	if _saw < REV or _saw_t > 0.0:
		return false
	_saw_t = SAW_EVERY
	if fmod(_saw, 1.0) < SAW_EVERY:
		world.sfx_at("chainsaw", global_position, -2.0, 0.1)
	world.fx_slash(global_position + Vector2(0, -8), _aim.angle() + randf_range(-0.4, 0.4), SAW_REACH,
		deg_to_rad(60.0), Color(1.0, 0.85, 0.5))
	return true


func fight(delta: float, to_p: Vector2, d: float) -> void:
	var rate := delta * Game.boss_cd_rate() * (1.5 if mad else 1.0)
	_stim_cd -= rate
	_burst_cd -= rate
	_pull_cd -= rate
	_t -= delta
	if _stim_t > 0.0:
		_stim_t -= delta
		hp = minf(max_hp, hp + 4.0 * delta)
	match _state:
		"hunt":
			if d > 16.0:
				desired = chase_dir(target_pos(), delta) * speed * (1.7 if _stim_t > 0.0 else 1.0)
			_look(delta, to_p)
			if _run_saw(delta, d):
				_cut()
			if _stim_cd <= 0.0 and d > 80.0:
				_stim_cd = 14.0
				_stim_t = 3.5
				world.sfx_at("stim", global_position, 2.0, 0.0)
				world.fx_ring(global_position, 22.0, 0.4, color, false, self)
			if not ready_to_attack():
				return
			if _burst_cd <= 0.0 and d < BURST_RADIUS - 8.0:
				_state = "burst"
				_t = 0.7
				world.fx_ring(global_position, BURST_RADIUS, _t, color, true, self)
				world.sfx_at("channel", global_position, 0.0, 0.3)
			elif _pull_cd <= 0.0 and d > 50.0 and d < PULL_RADIUS - 10.0 and can_see_target():
				_state = "pull"
				_t = 1.0
				world.fx_ring(global_position, PULL_RADIUS, _t, Color(0.6, 0.85, 1.0), true, self)
				world.sfx_at("channel", global_position, 2.0, 0.0)
		"burst":
			_look(delta, to_p)
			if _t <= 0.0:
				blast(global_position, BURST_RADIUS, 4.0, 260.0)
				world.fx_ring(global_position, BURST_RADIUS, 0.2, Color.WHITE)
				world.sfx_at("slam", global_position, 0.0, 0.2)
				world.shake_area(5.0)
				_burst_cd = 8.0
				_state = "dash"
				_t = 0.22
		"dash":  # backwards, like yours
			desired = -_aim * 280.0
			if _t <= 0.0:
				_state = "hunt"
				_saw = 0.0
				attack_done()
		"pull":
			_look(delta, to_p)
			if _t <= 0.0:
				world.sfx_at("vacuum", global_position, 2.0, 0.0)
				for p in world.alive_players():
					var to := global_position - p.global_position
					if to.length() <= PULL_RADIUS and world.has_los(global_position, p.global_position):
						p.knock = to.normalized() * sqrt(1000.0 * maxf(0.0, to.length() - 24.0))  # stops next to him
						p.daze(0.5)
				if mad:
					world.spawn_hazard(global_position, 46.0, 4.0, 0.0, false, "hellfire")
				_pull_cd = 11.0
				_state = "hunt"
				_saw = 0.0
				attack_done()


func _cut() -> void:
	if _struct_alive():  # one of White's builds in his way
		hit_target(2.0, _aim)
	for p in world.alive_players():
		var to := p.global_position - global_position
		if to.length() <= SAW_REACH and absf(_aim.angle_to(to)) < deg_to_rad(40.0) \
				and world.has_los(global_position, p.global_position):
			p.hurt(2.0, to.normalized() * 0.4)
