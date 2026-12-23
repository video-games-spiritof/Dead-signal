class_name Prisoner
extends Enemy
## The Prisoner: huge caged-head executioner. Lots of health, very slow walk,
## very slow swing that hits extremely hard at arm's length. Shrugs off stuns.
## Boss version (the Prison's) also has a run and smash: a 2 s wind-up (red ring), then he runs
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


func _init() -> void:
	max_hp = 70.0
	speed = 20.0
	hurt_radius = 14.0
	body_radius = 9.0
	xp_value = 8
	sense_range = 200.0
	medpack_chance = 0.4
	heavy = true
	frames = 6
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
	if is_boss and _run_and_smash(delta, to_p, d):
		return
	if d < REACH and ready_to_attack():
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
