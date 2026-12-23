class_name Prisoner
extends Enemy
## The Prisoner: huge caged-head executioner. Lots of health, very slow walk,
## very slow swing that hits extremely hard at arm's length. Shrugs off stuns.
## Boss version (the Prison's):
## - Cleave: from a distance too, each swing sends three crescents of force ahead of him (CleaveWave).
## - Throw: the cleaver flies in a straight line, through players, and lands. He can't attack without
##   it: he runs to it at 4 times his speed, then wrenches it out of the floor. That's the moment to hurt him.
## - Run and smash: a 2 s wind-up (red ring), then he runs
## at you at twice his speed for up to 3 s; if he reaches you, his punch stuns you for 2 s.
## Below 40% health he enrages: faster, and he swings the cleaver twice before recovering.
## Below 10% (enraged) he screams and heals back to 40% health, twice per fight.

const WINDUP := 1.2
const STRIKE := 0.35
const RECOVER := 1.4
const REACH := 34.0
const DAMAGE := 8.0
const RUN_WINDUP := 2.0
const RUN_TIME := 3.0
const RUN_COOLDOWN := 8.0
const PUNCH_STUN := 2.0
const REGEN_TO := 0.4  ## of max health
const CLEAVE_RANGE := 140.0
const THROW_WINDUP := 0.9
const THROW_MAX := 300.0
const THROW_COOLDOWN := 9.0
const FETCH_SPEED := 4.0  ## +300%
const FETCH_MAX := 8.0  ## s: then the cleaver is back in his hand, whatever happened
const PULL_TIME := 1.5  ## it's stuck in the floor: he wrenches it out, still defenceless

var _windup := 0.0
var _strike := 0.0
var _recover := 0.0
var _drag := 0.0
var enraged := false
var _swings_left := 0  ## cleaver swings left in this combo (2 when enraged)
var _run_cd := 4.0
var _run_windup := 0.0
var _run_t := 0.0
var _regens := 2
var _throw_cd := 3.0
var _throw_windup := 0.0
var _throw_dir := Vector2.RIGHT
var _fetching := false
var _fetch_t := 0.0
var _pull_t := 0.0


func _init() -> void:
	max_hp = 70.0
	speed = 20.0
	hurt_radius = 14.0
	body_radius = 9.0
	xp_value = 8
	sense_range = 200.0
	medpack_chance = 0.4
	heavy = true
	frames = 10  # walk, wind-up, strike, walk with empty hands
	sprite_offset = Vector2(0, -22)


## Prison boss version: even more health, a bit bigger, run and smash, an enraged phase.
func make_boss() -> void:
	is_boss = true
	max_hp = 300.0
	xp_value = 12
	hurt_radius = 16.0
	medpack_chance = 0.0  # bosses drop no med packs


func _ready() -> void:
	super._ready()
	if is_boss:
		sprite.scale = Vector2(1.25, 1.25)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/prisoner.png")


func on_alert() -> void:
	world.sfx_at("groan1", global_position, 2.0, 0.0)
	if is_boss:
		world.on_boss_awake(self, "THE PRISONER")


func on_hurt() -> void:
	if not is_boss:
		return
	if not enraged and hp > 0.0 and hp < max_hp * 0.4:
		enraged = true
		speed = 30.0
		world.sfx_at("roar", global_position, 4.0, -0.3)
		world.say("THE PRISONER BREAKS HIS CHAINS", Color(0.7, 0.8, 1.0))
	if enraged and _regens > 0 and hp < max_hp * 0.1:  # a scream, and the wounds close (even a killing blow)
		_regens -= 1
		hp = max_hp * REGEN_TO
		world.sfx_at("roar", global_position, 6.0, -0.5)
		world.shake_area(7.0)
		world.fx_ring(global_position, 40.0, 0.6, Color(1.0, 0.3, 0.2), false, self)
		world.say("THE PRISONER WON'T STAY DOWN (%d LEFT)" % _regens, Color(1.0, 0.4, 0.3))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_throw_cd -= delta * Game.boss_cd_rate()
	if _windup > 0.0:
		_windup -= delta
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		if _windup <= 0.0:
			_strike = STRIKE
			world.sfx_at("thud", global_position, 4.0, 0.0)
			world.shake_area(6.0)
			if d < REACH + 6.0:
				hit_target(DAMAGE, to_p.normalized())
			if is_boss:
				world.spawn_cleave(self, to_p.normalized())
		return
	if _strike > 0.0:
		_strike -= delta
		sprite.frame = 5
		if _strike <= 0.0:
			_swings_left -= 1
			if _swings_left > 0:  # enraged: the second swing comes right away
				_windup = WINDUP * 0.6
				world.sfx_at("drag", global_position, 0.0, 0.2)
			else:
				_recover = RECOVER
		return
	if _recover > 0.0:
		_recover -= delta
		sprite.frame = 0
		if _recover <= 0.0:
			attack_done()
		return
	if is_boss and (_throw_and_fetch(delta, to_p, d) or _run_and_smash(delta, to_p, d)):
		return
	if ready_to_attack() and (d < REACH or (is_boss and d < CLEAVE_RANGE and can_see_target())):
		_windup = WINDUP
		_swings_left = 2 if enraged else 1
		world.sfx_at("drag", global_position, 0.0, 0.0)
		return
	desired = chase_dir(target_pos(), delta) * speed
	anim_t += delta * 2.5
	sprite.frame = int(anim_t) % 4
	_drag -= delta
	if _drag <= 0.0:  # the blade scraping the floor
		_drag = 1.6
		world.sfx_at("drag", global_position, -6.0, 0.15)


## boss: throw the cleaver, then go and get it. True while it's going on.
func _throw_and_fetch(delta: float, to_p: Vector2, d: float) -> bool:
	if _fetching:
		_fetch(delta)
		return true
	if _throw_windup > 0.0:
		_throw_windup -= delta
		sprite.frame = 4
		sprite.flip_h = _throw_dir.x < 0.0
		if _throw_windup > 0.35:  # then he's committed: step aside
			_throw_dir = to_p.normalized()
		if _throw_windup <= 0.0:
			_throw()
		return true
	if _run_windup > 0.0 or _run_t > 0.0:
		return false
	if ready_to_attack() and _throw_cd <= 0.0 and d < THROW_MAX and can_see_target():
		_throw_windup = THROW_WINDUP
		_throw_dir = to_p.normalized()
		world.fx_ring(global_position, 24.0, THROW_WINDUP, Color(1.0, 0.8, 0.4), true, self)
		world.sfx_at("drag", global_position, 2.0, 0.4)
		return true
	return false


func _throw() -> void:
	# it lands where he can walk to: in his room, short of the first wall or prop
	var land := global_position
	var room := home.grow(-4.0)
	for i in range(1, int(THROW_MAX / 8.0) + 1):
		var at := global_position + _throw_dir * 8.0 * i
		if (home.has_area() and not room.has_point(at)) or not world.has_los(global_position, at):
			break
		if world.is_open(Vector2i((at / World.TILE).floor())):
			land = at
	world.throw_cleaver(self, land)
	world.sfx_at("throw", global_position, 4.0, -0.3)
	world.sfx_at("swing", global_position, 4.0, -0.3)
	_fetching = true
	_fetch_t = 0.0
	_pull_t = 0.0
	leashed = false  # the cleaver never leaves his room, so neither does he
	sprite.frame = 6


func _fetch(delta: float) -> void:
	_fetch_t += delta
	var c := world.cleaver
	sprite.frame = 6
	if is_instance_valid(c) and _fetch_t < FETCH_MAX:
		if not c.landed:
			return
		var to := c.global_position - global_position
		if to.length() > 14.0 and _pull_t <= 0.0:
			collision_mask &= ~2  # players can't stand in his way
			desired = chase_dir(c.global_position, delta) * speed * FETCH_SPEED
			anim_t += delta * 10.0
			sprite.frame = 6 + int(anim_t) % 4
			return
		if _pull_t <= 0.0:
			world.fx_ring(c.global_position, 18.0, PULL_TIME, Color(1.0, 0.8, 0.4))
		_pull_t += delta
		sprite.frame = 6 + int(_pull_t * 8.0) % 2  # tugging at it
		if _pull_t < PULL_TIME:
			return
	world.cleaver_gone()
	world.sfx_at("clank", global_position, 2.0, -0.4)
	collision_mask |= 2
	leashed = home.has_area()
	_fetching = false
	_throw_cd = THROW_COOLDOWN * (0.6 if enraged else 1.0)
	_recover = 0.3  # attack_done() comes at the end of it


func on_death() -> void:
	if is_instance_valid(world.cleaver):
		world.cleaver_gone()


## boss: wind up, then run at the target and punch. True while it's going on.
func _run_and_smash(delta: float, to_p: Vector2, d: float) -> bool:
	_run_cd -= delta * Game.boss_cd_rate()
	if _run_windup > 0.0:
		_run_windup -= delta
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		if _run_windup <= 0.0:
			_run_t = RUN_TIME
			world.sfx_at("roar", global_position, 2.0, 0.0)
		return true
	if _run_t > 0.0:
		_run_t -= delta
		desired = chase_dir(target_pos(), delta) * speed * 2.0
		anim_t += delta * 6.0
		sprite.frame = int(anim_t) % 4
		if d < REACH + 4.0:  # caught up: the punch
			_run_t = 0.0
			_run_cd = RUN_COOLDOWN
			world.sfx_at("slam", global_position, 3.0, 0.1)
			world.shake_area(6.0)
			if not _struct_alive() and target_player:
				target_player.daze(PUNCH_STUN)
				world.fx_ring(target_player.global_position, 14.0, PUNCH_STUN, Color(1.0, 0.85, 0.4), true,
					target_player)
			else:
				hit_target(2.0, to_p.normalized())  # a build in the way takes the blow
			_recover = 0.5
		elif _run_t <= 0.0:
			_run_cd = RUN_COOLDOWN
			attack_done()
		return true
	if ready_to_attack() and _run_cd <= 0.0 and d > REACH * 2.0 and can_see_target():
		_run_windup = RUN_WINDUP
		world.fx_ring(global_position, 30.0, RUN_WINDUP, Color(1.0, 0.2, 0.1), false, self)
		world.sfx_at("drag", global_position, 2.0, -0.2)
		return true
	return false
