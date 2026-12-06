class_name Conquest
extends Enemy
## Conquest, the first rider of the apocalypse: a crowned archer in white and gold on a white
## horse. He waits in the Dormitory vault (asleep until the door is opened) and never leaves it.
## - Volley: draws his bow and looses a fan of 7 gold arrows (two fans when enraged).
## - Charge: rears up (red ring), then gallops in a straight line and tramples whoever he hits.
##   Enraged, he turns and charges a second time.
## - Arrow rain: marks spots on and around you (red rings); a second later arrows rain down there.
## - Enraged (below 50%): faster, everything comes more often, and he calls hell hounds (up to 4).
## Beating him gives the team a piece of the purple mask (kept if the run is won).

const ARROW_SPEED := 230.0
const CHARGE_SPEED := 300.0
const CHARGE_TIME := 1.0
const RAIN_DELAY := 1.1
const RAIN_RADIUS := 20.0
const GOLD := Color(1.0, 0.82, 0.35)

var _state := "move"  # move | draw | windup | charge | recover | call
var _t := 0.0
var _volley_cd := 2.0
var _charge_cd := 4.5
var _rain_cd := 6.0
var _call_cd := 4.0
var _volleys_left := 0
var _charges_left := 0
var _charge_dir := Vector2.RIGHT
var _charge_hit := false
var _strafe := 1.0
var _mad := false
var _rain: Array = []  ## [position, time left] of each marked spot
var _hounds: Array[Enemy] = []


func _init() -> void:
	max_hp = 1200.0
	speed = 40.0
	hurt_radius = 24.0
	body_radius = 16.0
	xp_value = 40
	sense_range = 260.0
	medpack_chance = 0.0
	heavy = true
	is_boss = true
	frames = 6
	sprite_offset = Vector2(0, -26)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/conquest.png")


## asleep behind the vault door until it's opened
func alert() -> void:
	if Game.vault_open:
		super.alert()


func on_alert() -> void:
	world.sfx_at("neigh", global_position, 4.0, 0.0)
	world.sfx_at("roar", global_position, 0.0, 0.3)
	world.shake_area(6.0)
	world.on_boss_awake(self, str(Game.RIDERS[0]["name"]))


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, 0.0)
	if not _mad and not dead and hp < max_hp * 0.5:
		_mad = true
		speed = 52.0
		world.sfx_at("neigh", global_position, 4.0, 0.2)
		world.say("CONQUEST CALLS HIS HOUNDS", GOLD)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_tick_rain(delta)
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_volley_cd -= delta
	_charge_cd -= delta
	_rain_cd -= delta
	_call_cd -= delta
	match _state:
		"move":
			anim_t += delta * 7.0
			sprite.frame = int(anim_t) % 4
			# keeps bow range: closes in, backs off, circles you in between
			if d > 150.0 or not can_see_target():
				desired = chase_dir(target_pos(), delta) * speed
			elif d < 80.0:
				desired = -to_p.normalized() * speed
			else:
				if randf() < delta * 0.4:
					_strafe = -_strafe
				desired = to_p.normalized().orthogonal() * _strafe * speed * 0.8
			if not can_see_target():
				return
			if _charge_cd <= 0.0 and d < 220.0:
				_charges_left = 2 if _mad else 1
				_start_windup(to_p)
			elif _mad and _call_cd <= 0.0 and _hounds_alive() < 4:
				_state = "call"
				_t = 0.6
				world.sfx_at("neigh", global_position, 2.0, -0.2)
			elif _rain_cd <= 0.0:
				_state = "draw"
				_t = 0.6
				_volleys_left = -1  # -1: this draw is for the rain
			elif _volley_cd <= 0.0:
				_state = "draw"
				_t = 0.5
				_volleys_left = 2 if _mad else 1
		"draw":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				if _volleys_left < 0:
					_mark_rain()
					_state = "move"
				else:
					_volley(to_p)
					_volleys_left -= 1
					if _volleys_left > 0:
						_t = 0.35  # the second fan, aimed again
					else:
						_state = "move"
						_volley_cd = 1.6 if _mad else 2.4
		"windup":
			sprite.frame = 5
			sprite.flip_h = _charge_dir.x < 0.0
			_charge_dir = _charge_dir.slerp(to_p.normalized(), minf(1.0, delta * 2.5))  # tracks you a little
			if _t <= 0.0:
				_state = "charge"
				_t = CHARGE_TIME
				_charge_hit = false
				world.sfx_at("drag", global_position, 4.0, 0.0)
		"charge":
			anim_t += delta * 16.0
			sprite.frame = int(anim_t) % 4
			sprite.flip_h = _charge_dir.x < 0.0
			desired = _charge_dir * CHARGE_SPEED
			if not _charge_hit and d < hurt_radius + 10.0:
				_charge_hit = true
				hit_target(5.0, _charge_dir)
				world.shake_area(6.0)
			if _t <= 0.0 or (_t < CHARGE_TIME - 0.1 and get_slide_collision_count() > 0):
				if get_slide_collision_count() > 0:
					world.shake_area(3.0)
				_state = "recover"
				_t = 0.4 if _charges_left > 1 else 0.9
		"recover":
			sprite.frame = 0
			if _t <= 0.0:
				_charges_left -= 1
				if _charges_left > 0:
					_start_windup(to_p)
				else:
					_state = "move"
					_charge_cd = 3.5 if _mad else 5.0
		"call":
			sprite.frame = 5
			if _t <= 0.0:
				_call()
				_state = "move"


func _start_windup(to_p: Vector2) -> void:
	_state = "windup"
	_t = 0.8 if _charges_left > 1 or not _mad else 0.6
	_charge_dir = to_p.normalized()
	world.fx_ring(global_position, 34.0, _t, Color(1.0, 0.2, 0.1), false, self)
	world.sfx_at("neigh", global_position, 2.0, 0.1)


func _volley(to_p: Vector2) -> void:
	var n := 9 if _mad else 7
	var spread := deg_to_rad(9.0)
	for i in n:
		var dir := to_p.normalized().rotated((i - (n - 1) / 2.0) * spread)
		world.spawn_bullet(global_position + dir * 20.0, dir, ARROW_SPEED, 1.5, 1.8, 1, 0.0, "gold_arrow", 26.0)
	world.sfx_at("bow", global_position, 4.0, -0.2)


## red rings on and around every living player in the vault; arrows land there a moment later
func _mark_rain() -> void:
	world.sfx_at("bow", global_position, 4.0, 0.3)
	for p in world.alive_players():
		if not home.grow(40.0).has_point(p.global_position):
			continue
		var n := 5 if _mad else 3
		for i in n:
			var at := p.global_position + p.velocity * 0.6
			if i > 0:
				at += Vector2.from_angle(TAU * i / (n - 1) + randf()) * randf_range(26.0, 44.0)
			_rain.append([at, RAIN_DELAY])
			world.fx_ring(at, RAIN_RADIUS, RAIN_DELAY, Color(1.0, 0.25, 0.15), false, null)
	_rain_cd = 5.0 if _mad else 7.0


func _tick_rain(delta: float) -> void:
	for i in range(_rain.size() - 1, -1, -1):
		_rain[i][1] -= delta
		if _rain[i][1] > 0.0:
			continue
		var at: Vector2 = _rain[i][0]
		_rain.remove_at(i)
		world.spawn_spark(at + Vector2(0, -6))
		for p in world.alive_players():
			if p.global_position.distance_to(at) < RAIN_RADIUS + 4.0:
				p.hurt(2.0, (p.global_position - at).normalized())


func _hounds_alive() -> int:
	for i in range(_hounds.size() - 1, -1, -1):
		if not is_instance_valid(_hounds[i]) or _hounds[i].dead:
			_hounds.remove_at(i)
	return _hounds.size()


func _call() -> void:
	_call_cd = 12.0
	for i in 2:
		if _hounds_alive() >= 4:
			break
		var e := world.spawn_enemy(global_position + Vector2.from_angle(TAU * i / 2.0 + randf()) * 30.0, "dog")
		if e:
			e.alert()
			_hounds.append(e)


func on_death() -> void:
	world.sfx_at("neigh", global_position, 4.0, -0.5)
	world.shake_area(12.0)
	for i in 6:
		world.spawn_spark(global_position + Vector2(randf_range(-24, 24), randf_range(-40, 0)))
	world.spawn_medpack.call_deferred(global_position + Vector2(-16, 0))
	world.spawn_medpack.call_deferred(global_position + Vector2(16, 0))
	if puppet or world.state != "play":  # not when the run is already won (every monster dies)
		return
	if Game.rider_gives_piece() and not Game.mask_this_run:
		Game.mask_this_run = true
		Net.mark_global_dirty()
		Net.global_say("A PIECE OF THE PURPLE MASK — WIN THE RUN TO KEEP IT", Color(0.75, 0.45, 1.0))
	else:
		Net.global_say("CONQUEST FALLS AGAIN", GOLD)
