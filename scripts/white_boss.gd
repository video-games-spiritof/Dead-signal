class_name WhiteBoss
extends Rival
## White, the Occultist: fragile, keeps his distance and lets his creations kill you.
## - Cyber wolves: one at a time (three below 50%).
## - Turret: stands still for 1.2 s to build it (one, two below 50%). Shoot it, or stay out of its sight.
## - Mines: drops them as he walks (up to 6). They blink before they blow (3, and half speed for 2 s).
## - Mirror: get close and he steps through one, somewhere else around you.
## All his creations can be destroyed, and die with him.

const KEEP := 125.0
const PALE := Color(0.85, 0.8, 1.0)

var _state := "move"  # move | build
var _t := 0.0
var _wolf_cd := 0.0
var _turret_cd := 3.0
var _mine_cd := 2.0
var _mirror_cd := 2.0
var _strafe := 1.0
var _strafe_t := 0.0
var _wall_t := 0.0


func _init() -> void:
	super._init()
	rival = "white"
	display_name = "THE OCCULTIST"
	taunt = "THE OCCULTIST TURNS TO YOU"
	color = PALE
	_hand_icon = 12
	max_hp = 380.0
	speed = 56.0


func _texture() -> Texture2D:
	return preload("res://assets/sprites/player_white.png")


func on_enraged() -> void:
	speed = 64.0
	_wolf_cd = 0.0
	world.say("THE OCCULTIST CALLS THE PACK", color)


func on_show() -> void:
	_call("rogue_wolf", 1, 24.0)
	_call("rogue_wolf", 2, 24.0)
	_call("rogue_turret", 1, 20.0)


func show_fight(delta: float, to: Vector2, d: float) -> void:
	for e in _minions:
		if is_instance_valid(e) and not e.dead:
			if not is_instance_valid(e.foe) or e.foe.dead:
				e.foe = foe
	if d < 60.0:  # they do the work, he backs off
		var away := -to.normalized()
		if home.grow(-14.0).has_point(global_position + away * 8.0):
			desired = away * speed
	_look(delta, to)


func _turn() -> void:
	super._turn()
	for e in _minions:
		if is_instance_valid(e):
			e.foe = null


func _count(kind: String) -> int:
	minions_alive()
	return _minions.filter(func(e: Enemy) -> bool: return e.kind == kind).size()


## a creation next to him, up to `cap` of its kind
func _call(kind: String, cap: int, dist: float) -> bool:
	if _count(kind) >= cap:
		return false
	var at := global_position
	for k in 10:
		var c := global_position + Vector2.from_angle(randf() * TAU) * dist
		if world.is_open(Vector2i((c / World.TILE).floor())) and world.has_los(global_position, c):
			at = c
			break
	var e := world.spawn_enemy(at, kind)
	if e == null:
		return false
	e.alert()
	_minions.append(e)
	world.fx_ring(at, 14.0, 0.35, color)
	return true


func fight(delta: float, to_p: Vector2, d: float) -> void:
	var rate := delta * Game.boss_cd_rate()
	_wolf_cd -= rate
	_turret_cd -= rate
	_mine_cd -= rate
	_mirror_cd -= rate
	_t -= delta
	_look(delta, to_p)
	if _state == "build":
		if _t <= 0.0:
			_state = "move"
			if _call("rogue_turret", 2 if mad else 1, 16.0):
				world.sfx_at("place", global_position, 0.0, 0.0)
			_turret_cd = 9.0
			attack_done()
		return
	_move(delta, to_p, d)
	if d < 52.0 and _mirror_cd <= 0.0:
		_step_through(to_p)
		return
	if _mine_cd <= 0.0 and _count("rogue_mine") < 6 and desired.length() > 4.0 and _no_mine_near():
		_mine_cd = 2.2 if mad else 3.2
		var m := world.spawn_enemy(global_position, "rogue_mine")
		if m:
			_minions.append(m)
			world.sfx_at("place", global_position, -6.0, 0.3)
	if not ready_to_attack():
		return
	if _wolf_cd <= 0.0 and _count("rogue_wolf") < (3 if mad else 1):
		_wolf_cd = 5.0
		for k in (3 if mad else 1):
			_call("rogue_wolf", 3 if mad else 1, 22.0)
		world.sfx_at("summon", global_position, 2.0, 0.0)
		attack_done()
	elif _turret_cd <= 0.0 and _count("rogue_turret") < (2 if mad else 1) and d > 70.0 and can_see_target():
		_state = "build"
		_t = 1.2
		world.fx_ring(global_position, 20.0, _t, color, true, self)
		world.sfx_at("channel", global_position, 0.0, 0.2)


func _no_mine_near() -> bool:
	return not _minions.any(func(e: Enemy) -> bool:
		return is_instance_valid(e) and e.kind == "rogue_mine" and e.global_position.distance_to(global_position) < 40.0)


## stay around KEEP px away, in sight, circling
func _move(delta: float, to_p: Vector2, d: float) -> void:
	if d > KEEP + 40.0 or not can_see_target():
		desired = chase_dir(target_pos(), delta) * speed
		return
	_strafe_t -= delta
	_wall_t = _wall_t + delta if get_slide_collision_count() > 0 else 0.0
	if _strafe_t <= 0.0 or _wall_t > 0.2:
		_wall_t = -0.6  # time to get away from it
		_strafe_t = randf_range(2.0, 4.0)
		_strafe = -_strafe
	var radial := to_p.normalized() * clampf((d - KEEP) / 30.0, -1.0, 1.0)
	desired = (to_p.normalized().orthogonal() * _strafe * 0.8 + radial).normalized() * speed


func _step_through(to_p: Vector2) -> void:
	var from := global_position
	var mid := global_position + to_p  # around whoever got close
	var best := Vector2.ZERO
	for k in 24:
		var p := mid + Vector2.from_angle(randf() * TAU) * randf_range(95.0, 170.0)
		var c := Vector2i((p / World.TILE).floor())
		if world.is_open(c) and world.find_path(from, world.cell_center(c)).size() > 1:
			var spot := world.cell_center(c)
			var path := world.find_path(from, spot)
			if path[path.size() - 1].distance_to(spot) < 2.0:  # not behind a locked door
				best = spot
				if world.has_los(mid, spot):
					break
	if best == Vector2.ZERO:
		_mirror_cd = 1.0
		return
	_mirror_cd = 5.0 if mad else 7.0
	world.fx_ring(from, 18.0, 0.35, Color(0.5, 0.75, 1.0), true)
	world.fx_ring(best, 18.0, 0.35, Color(0.5, 0.75, 1.0))
	world.sfx_at("portal", from, 2.0, 0.0)
	global_position = best
