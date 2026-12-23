class_name PurpleBoss
extends Rider
## Purple, fully upgraded: the vault's last fight, once all four mask pieces are saved. He uses
## the kit he'll give you:
## - Charged saber: a purple ring while he charges, then a long dash and a slash (4); a smoke cloud
##   where he lands.
## - Clones: two clones of himself (weaker, 120 HP, quick saber cuts); they vanish when he dies.
## - Vanish: fades out, slips toward you unseen for a moment, and reappears with a cut.
## - Net: thrown in a line; whoever it catches is dazed and gets 4 mechanical spiders on them.
##   Shooting the net in flight tears it apart.
## Enraged (below 50%): faster, two dashes in a row, clones come back sooner.
## Beating him unlocks Purple as a playable character (Game.unlock_purple).

const DASH_SPEED := 420.0
const DASH_REACH := 220.0
const SLASH_REACH := 42.0
const VIOLET := Color(0.8, 0.45, 1.0)

var is_clone := false
var _state := "move"  # move | charge | dash | recover | fade | stalk | net
var _t := 0.0
var _dash_cd := 2.5
var _clone_cd := 1.0
var _fade_cd := 8.0
var _net_cd := 4.0
var _dashes_left := 0
var _dir := Vector2.RIGHT


func _init() -> void:
	super._init()
	max_hp = 2000.0
	speed = 62.0
	display_name = "PURPLE"
	frames = 4
	sprite_offset = Vector2(0, -14)
	hurt_radius = 16.0
	body_radius = 9.0


## a clone of the boss: weaker, no clones / nets / vanish of its own
func make_clone() -> void:
	is_clone = true
	is_boss = false
	heavy = false
	max_hp = 120.0
	xp_value = 0
	display_name = "PURPLE II"


func _texture() -> Texture2D:
	return preload("res://assets/sprites/player_purple.png")


func _ready() -> void:
	super._ready()
	sprite.vframes = 3
	sprite.scale = Vector2(1.0, 1.0) if is_clone else Vector2(1.5, 1.5)
	if is_clone:
		base_tint = Color(0.85, 0.75, 1.0, 0.8)


func alert() -> void:
	if is_clone:
		aggro = true
		return
	super.alert()


func on_alert() -> void:
	world.sfx_at("roar", global_position, 0.0, 0.6)
	world.sfx_at("zip", global_position, 2.0, 0.0)
	world.shake_area(6.0)
	world.on_boss_awake(self, display_name)


func on_enraged() -> void:
	if is_clone:
		return
	speed = 74.0
	world.say("PURPLE STOPS HOLDING BACK", VIOLET)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_dash_cd -= delta * Game.boss_cd_rate()
	_clone_cd -= delta * Game.boss_cd_rate()
	_fade_cd -= delta * Game.boss_cd_rate()
	_net_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			anim_t += delta * 9.0
			sprite.frame = 8 + int(anim_t) % 4  # walking, side view
			sprite.flip_h = to_p.x < 0.0
			if d > 50.0:
				desired = chase_dir(target_pos(), delta) * speed
			if is_clone:
				if d < SLASH_REACH and _dash_cd <= 0.0:
					_state = "charge"
					_t = 0.4
					_dir = to_p.normalized()
				return
			if not ready_to_attack():
				pass
			elif _clone_cd <= 0.0 and minions_alive() < 2:
				_clone_cd = 9.0 if mad else 15.0
				call_minions("purple_clone", 2, 2)
				attack_done()
				world.sfx_at("portal", global_position, 2.0, 0.0)
			elif _fade_cd <= 0.0:
				_state = "fade"
				_t = 0.5
				world.sfx_at("zip", global_position, 0.0, 0.4)
			elif _dash_cd <= 0.0 and d < DASH_REACH:
				_dashes_left = 2 if mad else 1
				_start_charge(to_p)
			elif _net_cd <= 0.0 and d > 70.0 and can_see_target():
				_state = "net"
				_t = 0.4
		"charge":
			sprite.frame = 8
			sprite.flip_h = _dir.x < 0.0
			_dir = _dir.slerp(to_p.normalized(), minf(1.0, delta * 3.0))
			if _t <= 0.0:
				if is_clone:  # clones just cut in front of them
					hit_arc(_dir, SLASH_REACH, 120.0, 2.0)
					world.fx_slash(global_position + Vector2(0, -8), _dir.angle(), SLASH_REACH,
						deg_to_rad(120.0), VIOLET)
					world.sfx_at("swing", global_position, -2.0, 0.2)
					_state = "recover"
					_t = 0.5
					_dash_cd = 1.5
					return
				_state = "dash"
				_t = minf(d + 20.0, DASH_REACH) / DASH_SPEED
				world.sfx_at("drag", global_position, 0.0, 0.3)
		"dash":
			sprite.frame = 9
			desired = _dir * DASH_SPEED
			if _t <= 0.0 or get_slide_collision_count() > 0:
				_slash()
				_dashes_left -= 1
				_state = "recover"
				_t = 0.3 if _dashes_left > 0 else 0.7
		"recover":
			sprite.frame = 8
			if _t <= 0.0:
				if _dashes_left > 0:
					_start_charge(to_p)
				else:
					_state = "move"
					attack_done()
					if not is_clone:
						_dash_cd = 2.2 if mad else 3.2
		"fade":  # vanishing
			sprite.self_modulate.a = maxf(0.08, _t / 0.5)
			if _t <= 0.0:
				_state = "stalk"
				_t = 2.2
				disguised = true  # aim assist and builds lose him
		"stalk":  # unseen, slipping toward you; reappears with a cut
			sprite.self_modulate.a = 0.08
			anim_t += delta * 9.0
			sprite.frame = 8 + int(anim_t) % 4
			desired = chase_dir(target_pos(), delta) * speed * 1.3
			if _t <= 0.0 or d < SLASH_REACH - 6.0:
				_reappear(to_p)
		"net":
			sprite.frame = 8
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				world.throw_hostile_net(global_position + to_p.normalized() * 12.0, to_p.normalized())
				world.sfx_at("throw", global_position, 0.0, 0.0)
				_state = "move"
				attack_done()
				_net_cd = 4.5 if mad else 6.0


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, knockback)
	if _state == "stalk" or _state == "fade":
		_reappear(dir)  # found him


func _start_charge(to_p: Vector2) -> void:
	_state = "charge"
	_t = 0.7 if _dashes_left > 1 or not mad else 0.45
	_dir = to_p.normalized()
	world.fx_ring(global_position, 20.0, _t, VIOLET, true, self)


func _slash() -> void:
	hit_arc(_dir, SLASH_REACH, 120.0, 4.0)
	world.fx_slash(global_position + Vector2(0, -10), _dir.angle(), SLASH_REACH, deg_to_rad(120.0), VIOLET)
	world.sfx_at("swing", global_position, 2.0, -0.2)
	world.shake_area(3.0)
	world.spawn_hazard(global_position, 36.0, 3.0, 0.0, false, "smoke")


func _reappear(to_p: Vector2) -> void:
	disguised = false
	sprite.self_modulate.a = 1.0
	_dir = to_p.normalized() if to_p.length() > 0.1 else Vector2.RIGHT
	_slash()
	_state = "recover"
	_t = 0.6
	_fade_cd = 7.0 if mad else 10.0


func on_death() -> void:
	if is_clone:
		world.spawn_spark(global_position + Vector2(0, -10))
		return
	world.shake_area(12.0)
	for i in 6:
		world.spawn_spark(global_position + Vector2(randf_range(-20, 20), randf_range(-36, 0)))
	for e in _minions:  # his clones go with him
		if is_instance_valid(e) and not e.dead:
			e.take_damage(1e5, Vector2.ZERO, 0.0)
	if puppet or world.state != "play":
		return
	if not Game.purple_unlocked or not Game.purple_won:
		Game.purple_won = true
		Game.unlock_purple()
		Net.mark_global_dirty()
		Net.global_say("PURPLE IS BEATEN — NOW A PLAYABLE CHARACTER", VIOLET)
	else:
		Net.global_say("PURPLE FALLS AGAIN", VIOLET)
