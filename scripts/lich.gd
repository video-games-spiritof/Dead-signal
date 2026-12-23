class_name Lich
extends Enemy
## The Lich, boss of the Crypt. A crowned skeleton king who never leaves his tomb.
## - Frozen trail: a line of ice races from his staff toward you and stays on the floor for 4 s;
##   standing in it slows you and hurts you over time.
## - Raise mages: 2 skeleton mages climb out beside him (up to 4 alive). They drain the health of
##   anyone within range and give it to him.
## - Blink: when you stay close or hit him hard, he vanishes in a purple flash and reappears
##   elsewhere in the room (a ring marks the spot). At most once every 6 s.
## Below 50% health he enrages: faster, the trail is deep frost (more damage, a stronger slow) and
## ends in a big circle of ice, and he raises 4 mages at a time (up to 6 alive).

const TRAIL_SPEED := 190.0
const TRAIL_REACH := 240.0
const TRAIL_STEP := 10.0  ## a patch of ice every this many px
const TRAIL_RADIUS := 11.0
const TRAIL_LIFE := 4.0
const TIP_RADIUS := 40.0  ## enraged: the circle of ice at the end of the trail
const BLINK_COOLDOWN := 6.0  ## at least this long between two teleports

var _state := "move"  # move | cast_trail | cast_raise | vanish | appear
var _t := 0.0
var _trail_cd := 2.0
var _raise_cd := 3.0
var _close_t := 0.0
var _blink_cd := 0.0
var _hurt_since := 0.0
var _mad := false
var _risen: Array[Enemy] = []
# the frozen trail racing along the floor
var _trail_on := false
var _trail_pos := Vector2.ZERO
var _trail_dir := Vector2.RIGHT
var _trail_left := 0.0
var _trail_step := 0.0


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
		world.say("THE LICH'S BREATH FREEZES THE TOMB", Color(0.6, 0.85, 1.0))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if _trail_on:
		_tick_trail(delta)
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_trail_cd -= delta * Game.boss_cd_rate()
	_raise_cd -= delta * Game.boss_cd_rate()
	_blink_cd -= delta * Game.boss_cd_rate()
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
			if _blink_cd <= 0.0 and (_close_t > 1.5 or _hurt_since >= 30.0):
				_blink_cd = BLINK_COOLDOWN
				_state = "vanish"
				_t = 0.4
				_hurt_since = 0.0
				_close_t = 0.0
				world.sfx_at("zip", global_position, 0.0, -0.4)
			elif ready_to_attack() and _raise_cd <= 0.0 and _risen_alive() < _max_risen():
				_state = "cast_raise"
				_t = 0.8
			elif ready_to_attack() and _trail_cd <= 0.0 and not _trail_on and can_see_target() and d < TRAIL_REACH:
				_state = "cast_trail"
				_t = 0.6
				world.fx_ring(global_position, 22.0, _t, Color(0.6, 0.9, 1.0), true, self)
		"cast_trail":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				_start_trail(to_p)
				_state = "move"
				attack_done()
				_trail_cd = 2.4 if _mad else 3.4
		"cast_raise":
			sprite.frame = 4
			if _t <= 0.0:
				_raise()
				_state = "move"
				attack_done()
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


func _frost() -> String:
	return "deep_frost" if _mad else "frost"


func _start_trail(to_p: Vector2) -> void:
	_trail_on = true
	_trail_dir = to_p.normalized()
	_trail_pos = global_position + _trail_dir * 14.0
	_trail_left = minf(TRAIL_REACH, to_p.length() + 50.0)  # runs a little past you
	_trail_step = 0.0
	world.sfx_at("channel", global_position, 2.0, 0.4)


## the head of the trail moves on, leaving patches of ice; walls stop it
func _tick_trail(delta: float) -> void:
	var step := TRAIL_SPEED * delta
	var next := _trail_pos + _trail_dir * step
	var blocked := not world.has_los(_trail_pos, next)
	if not blocked:
		_trail_pos = next
		_trail_left -= step
		_trail_step -= step
		if _trail_step <= 0.0:
			_trail_step = TRAIL_STEP
			world.spawn_hazard(_trail_pos, TRAIL_RADIUS, TRAIL_LIFE, 0.0, false, _frost())
	if blocked or _trail_left <= 0.0:
		_trail_on = false
		if _mad:  # the tip bursts into a big circle of ice
			world.spawn_hazard(_trail_pos, TIP_RADIUS, TRAIL_LIFE, 0.0, false, _frost())
			world.fx_ring(_trail_pos, TIP_RADIUS, 0.3, Color(0.6, 0.9, 1.0), false, null)
			world.sfx_at("snap", _trail_pos, 2.0, -0.3)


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


func _max_risen() -> int:
	return 6 if _mad else 4


func _risen_alive() -> int:
	for i in range(_risen.size() - 1, -1, -1):
		if not is_instance_valid(_risen[i]) or _risen[i].dead:
			_risen.remove_at(i)
	return _risen.size()


## skeleton mages climb out of the floor around him
func _raise() -> void:
	_raise_cd = 9.0 if _mad else 12.0
	world.sfx_at("rattle", global_position, 2.0, -0.2)
	var n := 4 if _mad else 2
	for i in n:
		if _risen.size() >= _max_risen():
			break
		var at := global_position + Vector2.from_angle(TAU * i / n + randf()) * 28.0
		var e := world.spawn_enemy(at, "skeleton_mage") as SkeletonMage
		if e:
			e.master = self
			e.alert()
			_risen.append(e)


func on_death() -> void:
	world.shake_area(8.0)
	for i in 4:
		world.spawn_spark(global_position + Vector2(randf_range(-18, 18), randf_range(-30, 0)))
	for e in _risen:  # his mages crumble with him
		if is_instance_valid(e) and not e.dead:
			e.take_damage(1e5, Vector2.ZERO, 0.0)
