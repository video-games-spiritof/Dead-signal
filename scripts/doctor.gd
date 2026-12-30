class_name Doctor
extends Enemy
## The Head Doctor, boss of the Asylum. He never leaves his operating theatre.
## - Syringes: a fan of 3 (5 when enraged); one that hits slows you by half for 2 s, and hurts you for 1 a second
##   for 3 s (2 a second when enraged).
## - Lobotomy: up close he raises his orbitoclast (red ring) and lunges for 2.5.
## - The bell: he takes it out and rings it. 2 of the asylum's inmates (4 when enraged) come running from out of
##   sight, and the shutters let them in.
## Below 50% health he gets faster and throws more darts.

const LUNGE_SPEED := 200.0
const VENOM := 1.0  ## health a second, for World.VENOM_TIME
const VENOM_MAD := 2.0
const RING_TIME := 1.2  ## he stands there ringing

var _state := "move"  # move | dart | windup | lunge | recover | ring
var _t := 0.0
var _dart_cd := 2.0
var _lunge_cd := 1.0
var _call_cd := 4.0
var _dir := Vector2.RIGHT
var _hit := false
var _mad := false
var _patients: Array[Enemy] = []


func _init() -> void:
	max_hp = 310.0
	speed = 26.0
	hurt_radius = 18.0
	body_radius = 12.0
	xp_value = 12
	sense_range = 220.0
	heavy = true
	is_boss = true
	sprite_offset = Vector2(0, -22)


func on_alert() -> void:
	world.sfx_at("wail", global_position, 0.0, 0.0)
	world.shake_area(4.0)
	world.on_boss_awake(self, "THE HEAD DOCTOR")


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, knockback)
	if not _mad and not dead and hp < max_hp * 0.5:
		_mad = true
		speed = 34.0
		world.say("THE HEAD DOCTOR LOSES HIS PATIENCE", Color(0.6, 1.0, 0.75))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_dart_cd -= delta * Game.boss_cd_rate()
	_lunge_cd -= delta * Game.boss_cd_rate()
	_call_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			if d > 30.0:
				desired = chase_dir(target_pos(), delta) * speed
			anim_t += delta * 5.0
			sprite.frame = int(anim_t) % 4
			if ready_to_attack() and _call_cd <= 0.0 and _count_alive(_patients) <= 2:
				_state = "ring"
				_t = RING_TIME
				world.sfx_at("bell", global_position, 4.0, 0.0)
			elif ready_to_attack() and d < 60.0 and _lunge_cd <= 0.0:
				_state = "windup"
				_t = 0.5
				_dir = to_p.normalized()
				world.fx_ring(global_position, 34.0, _t, Color(1.0, 0.2, 0.1), false, self)
			elif ready_to_attack() and _dart_cd <= 0.0 and can_see_target():
				_state = "dart"
				_t = 0.4
		"dart":
			sprite.frame = 4
			if _t <= 0.0:
				var n := 5 if _mad else 3
				var spread := deg_to_rad(12.0)
				for i in n:
					var dir := to_p.normalized().rotated((i - (n - 1) / 2.0) * spread)
					world.spawn_bullet(global_position + dir * 16.0, dir, 210.0, VENOM_MAD if _mad else VENOM, 1.3, 1, 0.0, "dart", 16.0)
				world.sfx_at("bow", global_position, -2.0, 0.3)
				_state = "move"
				attack_done()
				_dart_cd = 1.6 if _mad else 2.4
		"ring":
			sprite.frame = 6
			if _t <= 0.0:
				_state = "move"
				_call_patients()
				attack_done()
		"windup":
			sprite.frame = 5
			_dir = _dir.slerp(to_p.normalized(), minf(1.0, delta * 3.0))
			if _t <= 0.0:
				_state = "lunge"
				_t = 0.35
				_hit = false
				world.sfx_at("swing", global_position, 0.0, 0.2)
		"lunge":
			sprite.frame = 5
			desired = _dir * LUNGE_SPEED
			if not _hit and d < hurt_radius + 10.0:
				_hit = true
				hit_target(2.5, _dir)
				world.shake_area(4.0)
			if _t <= 0.0:
				_state = "recover"
				_t = 0.6
		"recover":
			sprite.frame = 0
			if _t <= 0.0:
				_state = "move"
				attack_done()
				_lunge_cd = 2.0 if _mad else 3.0


func _call_patients() -> void:
	_call_cd = 7.0 if _mad else 10.0
	var n := 4 if _mad else 2
	var screamer := randi() % n  # one of them at most
	for i in n:
		var e := world.call_in("screamer" if i == screamer and randf() < 0.5 else "patient", global_position, i)
		if e:
			_patients.append(e)


func on_death() -> void:
	world.shake_area(8.0)
	world.spawn_gibs(global_position, 12, false)
