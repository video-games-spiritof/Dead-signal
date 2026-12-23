class_name Famine
extends Rider
## Famine, the third rider: a gaunt, hooded rider on a black horse, holding a pair of scales.
## He drains you and starves you of healing.
## - Weighing: raises his scales, then a pulse rolls out (sickly ring): every player inside loses
##   1 HP and he heals 25 for each.
## - Grain clouds: lobs clouds of rotten grain on and around you; inside, you move at half speed.
## - Rot: a med pack that lies in his hall for 3 s rots away.
## - Enraged (below 50%): all healing in the hall is halved (World.heal_mult_at) and he calls
##   undead babies (up to 6).

const PULSE_RADIUS := 120.0
const DRAIN_HEAL := 25.0
const ROT_TIME := 3.0
const SICK := Color(0.75, 0.8, 0.3)

var _state := "move"  # move | weigh | sow | call
var _t := 0.0
var _weigh_cd := 3.0
var _sow_cd := 1.5
var _call_cd := 3.0
var _strafe := 1.0
var _rot: Dictionary = {}  ## medpack net id -> seconds spent in the hall


func _init() -> void:
	super._init()
	max_hp = 1400.0
	speed = 34.0
	display_name = "FAMINE, THE THIRD RIDER"


func _texture() -> Texture2D:
	return preload("res://assets/sprites/famine.png")


func on_enraged() -> void:
	speed = 42.0
	world.sfx_at("wail", global_position, 2.0, -0.4)
	world.say("FAMINE STARVES THE HALL — HEALING HALVED", SICK)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_tick_rot(delta)
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_weigh_cd -= delta * Game.boss_cd_rate()
	_sow_cd -= delta * Game.boss_cd_rate()
	_call_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			anim_t += delta * 6.0
			sprite.frame = int(anim_t) % 4
			# keeps to the middle distance, circling
			if d > 140.0 or not can_see_target():
				desired = chase_dir(target_pos(), delta) * speed
			elif d < 70.0:
				desired = -to_p.normalized() * speed
			else:
				if randf() < delta * 0.4:
					_strafe = -_strafe
				desired = to_p.normalized().orthogonal() * _strafe * speed * 0.8
			if ready_to_attack() and _weigh_cd <= 0.0 and d < PULSE_RADIUS:
				_state = "weigh"
				_t = 0.8
				world.fx_ring(global_position, PULSE_RADIUS, _t, SICK, true, self)
				world.sfx_at("channel", global_position, 2.0, -0.3)
			elif ready_to_attack() and mad and _call_cd <= 0.0 and minions_alive() < 6:
				_state = "call"
				_t = 0.6
			elif ready_to_attack() and _sow_cd <= 0.0 and can_see_target():
				_state = "sow"
				_t = 0.5
		"weigh":
			sprite.frame = 4
			if _t <= 0.0:
				var n := hit_around(global_position, PULSE_RADIUS, 1.0)
				if n > 0:
					hp = minf(max_hp, hp + DRAIN_HEAL * n)
				world.fx_ring(global_position, PULSE_RADIUS, 0.4, SICK, false, null)
				world.sfx_at("vacuum", global_position, 2.0, -0.2)
				_state = "move"
				attack_done()
				_weigh_cd = 3.0 if mad else 4.0
		"sow":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				_sow()
				_state = "move"
				attack_done()
				_sow_cd = 3.5 if mad else 5.0
		"call":
			sprite.frame = 5
			if _t <= 0.0:
				call_minions("baby", 3, 6)
				_state = "move"
				attack_done()
				_call_cd = 10.0


## a cloud of rotten grain on every player in the hall, plus one or two around them
func _sow() -> void:
	world.sfx_at("spit", global_position, 2.0, -0.4)
	for p in players_in_hall():
		var spots := [p.global_position + p.velocity * 0.5]
		for i in (2 if mad else 1):
			spots.append(p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(30.0, 50.0))
		for at in spots:
			world.spawn_hazard(in_hall(at), 24.0, 6.0, 0.0, false, "grain")


## med packs lying in his hall rot away after a few seconds
func _tick_rot(delta: float) -> void:
	for id in world.med_by_id.keys():
		var raw: Variant = world.med_by_id[id]
		if not is_instance_valid(raw) or (raw as Node2D).is_queued_for_deletion():
			_rot.erase(id)
			continue
		var m := raw as Node2D
		if not home.grow(28.0).has_point(m.global_position):
			continue
		_rot[id] = float(_rot.get(id, 0.0)) + delta
		m.modulate = Color(1, 1, 1).lerp(Color(0.45, 0.4, 0.2), _rot[id] / ROT_TIME)
		if _rot[id] >= ROT_TIME:
			_rot.erase(id)
			world.spawn_spark(m.global_position)
			m.queue_free()
