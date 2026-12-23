class_name PaleRider
extends Rider
## Death, the fourth rider: the reaper himself on a pale horse. While he's awake the roaming
## Death is gone from the ship (Game.death_suspended); his scythe hurts here, it doesn't kill.
## - Scythe sweep: a wide, heavy arc (4).
## - Ghost charge: rears up, then charges straight through pillars (4 to whoever he hits).
## - Raise: calls 2 wraiths (up to 4 alive).
## - Reaping mark: marks a player; unless the team deals him MARK_DAMAGE within 5 s, the marked
##   player drops to 1 HP.
## - Enraged (below 50%): blinks around the hall like the Lich, and the lights die (World.dark):
##   only flashlights are left.

const SWEEP_REACH := 76.0
const SWEEP_ARC := 140.0
const CHARGE_SPEED := 280.0
const CHARGE_TIME := 1.0
const MARK_TIME := 5.0
const MARK_DAMAGE := 60.0
const GHOST := Color(0.6, 0.95, 0.8)

var _state := "move"  # move | windup | sweep | rear | charge | recover | raise | vanish | appear
var _t := 0.0
var _sweep_cd := 0.6
var _charge_cd := 5.0
var _raise_cd := 4.0
var _mark_cd := 8.0
var _blink_cd := 6.0
var _dir := Vector2.RIGHT
var _charge_hit := false
var _marked: Player = null
var _mark_t := 0.0
var _mark_dealt := 0.0


func _init() -> void:
	super._init()
	max_hp = 1600.0
	speed = 44.0
	display_name = "DEATH, THE FOURTH RIDER"
	bloodless = true


func _texture() -> Texture2D:
	return preload("res://assets/sprites/pale_rider.png")


func on_alert() -> void:
	super.on_alert()
	world.sfx_at("wail", global_position, 4.0, 0.0)
	if not puppet:
		Game.death_suspended = true  # the roaming Death leaves the ship: it's here


func on_enraged() -> void:
	speed = 52.0
	world.sfx_at("gasp", global_position, 4.0, 0.0)
	world.say("THE LIGHTS DIE", GHOST)
	world.set_dark(true)


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if _state == "vanish" or _state == "appear":
		return  # out of this world for a moment
	var before := hp
	super.take_damage(amount, dir, knockback)
	if _marked:
		_mark_dealt += before - hp


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_sweep_cd -= delta * Game.boss_cd_rate()
	_charge_cd -= delta * Game.boss_cd_rate()
	_raise_cd -= delta * Game.boss_cd_rate()
	_mark_cd -= delta * Game.boss_cd_rate()
	_blink_cd -= delta * Game.boss_cd_rate()
	_tick_mark(delta)
	match _state:
		"move":
			anim_t += delta * 7.0
			sprite.frame = int(anim_t) % 4
			if d > 30.0:
				desired = chase_dir(target_pos(), delta) * speed
			if ready_to_attack() and _mark_cd <= 0.0 and _marked == null:
				_mark()
				attack_done()
			if mad and _blink_cd <= 0.0 and (d < 60.0 or randf() < delta * 0.5):
				_state = "vanish"
				_t = 0.4
				world.sfx_at("zip", global_position, 0.0, -0.4)
			elif ready_to_attack() and _sweep_cd <= 0.0 and d < SWEEP_REACH - 8.0:
				_state = "windup"
				_t = 0.45
				_dir = to_p.normalized()
				world.fx_slash(global_position + Vector2(0, -6), _dir.angle(), SWEEP_REACH,
					deg_to_rad(SWEEP_ARC), Color(0.3, 1.0, 0.7, 0.5))
			elif ready_to_attack() and _charge_cd <= 0.0 and d > 80.0:
				_state = "rear"
				_t = 0.7
				_dir = to_p.normalized()
				world.fx_ring(global_position, 34.0, _t, Color(1.0, 0.2, 0.1), false, self)
				world.sfx_at("neigh", global_position, 2.0, -0.2)
			elif ready_to_attack() and _raise_cd <= 0.0 and minions_alive() < 4:
				_state = "raise"
				_t = 0.7
				world.sfx_at("wail", global_position, 0.0, 0.2)
		"windup":
			sprite.frame = 4
			sprite.flip_h = _dir.x < 0.0
			if _t <= 0.0:
				hit_arc(_dir, SWEEP_REACH, SWEEP_ARC, 4.0)
				world.fx_slash(global_position + Vector2(0, -10), _dir.angle(), SWEEP_REACH,
					deg_to_rad(SWEEP_ARC), GHOST)
				world.sfx_at("swing", global_position, 2.0, -0.4)
				_state = "sweep"
				_t = 0.4
		"sweep":
			sprite.frame = 0
			if _t <= 0.0:
				_state = "move"
				attack_done()
				_sweep_cd = 1.4 if mad else 2.0
		"rear":
			sprite.frame = 5
			sprite.flip_h = _dir.x < 0.0
			_dir = _dir.slerp(to_p.normalized(), minf(1.0, delta * 2.5))
			if _t <= 0.0:
				_state = "charge"
				_t = CHARGE_TIME
				_charge_hit = false
				collision_mask = 0  # a ghost: straight through the pillars (the hall still holds him)
				sprite.self_modulate.a = 0.6
				world.sfx_at("drag", global_position, 2.0, 0.2)
		"charge":
			anim_t += delta * 16.0
			sprite.frame = int(anim_t) % 4
			desired = _dir * CHARGE_SPEED
			if not _charge_hit and d < hurt_radius + 10.0:
				_charge_hit = true
				hit_target(4.0, _dir)
				world.shake_area(5.0)
			if _t <= 0.0 or not home.has_point(global_position + _dir * 12.0):
				_end_charge()
		"recover":
			sprite.frame = 0
			if _t <= 0.0:
				_state = "move"
				attack_done()
				_charge_cd = 4.0 if mad else 6.0
		"raise":
			sprite.frame = 4
			if _t <= 0.0:
				call_minions("wraith", 2, 4)
				_state = "move"
				attack_done()
				_raise_cd = 12.0
		"vanish":
			sprite.frame = 5
			sprite.self_modulate.a = maxf(0.0, _t / 0.4)
			if _t <= 0.0:
				global_position = _blink_spot(target_pos())
				world.fx_ring(global_position, 30.0, 0.4, GHOST, false, self)
				_state = "appear"
				_t = 0.4
		"appear":
			sprite.frame = 0
			sprite.self_modulate.a = 1.0 - maxf(0.0, _t / 0.4)
			if _t <= 0.0:
				sprite.self_modulate.a = 1.0
				_state = "move"
				_blink_cd = 6.0


func _end_charge() -> void:
	collision_mask = 1 | 2 | 4 | World.LAYER_LOW
	sprite.self_modulate.a = 1.0
	_state = "recover"
	_t = 0.8


## a reaping mark on one player in the hall
func _mark() -> void:
	var players := players_in_hall()
	_mark_cd = 15.0
	if players.is_empty():
		return
	_marked = players[randi() % players.size()]
	_mark_t = MARK_TIME
	_mark_dealt = 0.0
	world.fx_ring(_marked.global_position, 18.0, MARK_TIME, GHOST, true, _marked)
	world.sfx_at("gasp", _marked.global_position, 2.0, 0.2)
	var who := "YOU" if not Net.online else str(Net.players.get(_marked.peer_id, {}).get("name", "SOMEONE")).to_upper()
	world.say("DEATH MARKS %s — HIT HIM %d BEFORE 5 S" % [who, int(MARK_DAMAGE)], GHOST)


func _tick_mark(delta: float) -> void:
	if _marked == null:
		return
	if not is_instance_valid(_marked) or _marked.dead:
		_marked = null
		return
	_mark_t -= delta
	if _mark_dealt >= MARK_DAMAGE:
		world.say("THE MARK IS BROKEN", GHOST)
		_marked = null
	elif _mark_t <= 0.0:
		if _marked.hp > 1.0:
			_marked.hp = 1.0
			world.sfx_at("hurt", _marked.global_position, 2.0, -0.4)
			world.fx_ring(_marked.global_position, 26.0, 0.5, Color(1.0, 0.2, 0.2), false, _marked)
		_marked = null


## a floor spot in his hall, away from the player when possible
func _blink_spot(player_pos: Vector2) -> Vector2:
	var best := global_position
	for i in 12:
		var p := Vector2(randf_range(home.position.x + 16.0, home.end.x - 16.0),
			randf_range(home.position.y + 16.0, home.end.y - 16.0))
		var c := Vector2i((p / World.TILE).floor())
		if not world.is_open(c):
			continue
		best = p
		if p.distance_to(player_pos) > 90.0:
			break
	return best


func on_rider_down() -> void:
	world.set_dark(false)
	if not puppet:
		Game.death_suspended = false  # the roaming Death comes back to the ship
