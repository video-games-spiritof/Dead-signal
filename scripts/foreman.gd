class_name Foreman
extends Enemy
## The Foreman, boss of the Junkyard: a hulking cargo-loader mech that never leaves its room.
## - Sweep: its rotary gun sprays an arc of bolts across you.
## - Drones: it launches 2 turret drones (up to 3 alive).
## - Stomp: when you're close, a ground stomp (watch the red ring).
## Below 50% health it overheats: faster sweeps and wider arcs.

const STOMP_RANGE := 52.0

var _state := "move"  # move | sweep | stomp
var _t := 0.0
var _sweep_cd := 2.0
var _drone_cd := 4.0
var _stomp_cd := 0.0
var _sweep_from := 0.0
var _sweep_arc := 0.0
var _sweep_dir := 1.0
var _shot_t := 0.0
var _drones: Array[Enemy] = []
var _hot := false


func _init() -> void:
	max_hp = 300.0
	speed = 18.0
	hurt_radius = 20.0
	body_radius = 15.0
	xp_value = 12
	sense_range = 220.0
	medpack_chance = 0.0
	heavy = true
	is_boss = true
	mech = true
	frames = 6
	sprite_offset = Vector2(0, -26)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/foreman.png")


func on_alert() -> void:
	world.sfx_at("servo", global_position, 4.0, 0.0)
	world.sfx_at("slam", global_position, 0.0, 0.0)
	world.shake_area(5.0)
	world.on_boss_awake(self, "THE FOREMAN")


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, knockback * 0.15)
	if not _hot and not dead and hp < max_hp * 0.5:
		_hot = true
		speed = 24.0
		world.sfx_at("servo", global_position, 4.0, 0.0)
		world.say("THE FOREMAN OVERHEATS", Color(1.0, 0.6, 0.25))


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	_t -= delta
	_sweep_cd -= delta * Game.boss_cd_rate()
	_drone_cd -= delta * Game.boss_cd_rate()
	_stomp_cd -= delta * Game.boss_cd_rate()
	match _state:
		"move":
			if d > 34.0:
				desired = chase_dir(target_pos(), delta) * speed
			anim_t += delta * 4.0
			sprite.frame = int(anim_t) % 4
			if ready_to_attack() and d < STOMP_RANGE and _stomp_cd <= 0.0:
				_state = "stomp"
				_t = 0.7
				world.fx_ring(global_position, STOMP_RANGE, _t, Color(1.0, 0.2, 0.1), false, self)
				world.sfx_at("servo", global_position, 0.0, 0.0)
			elif ready_to_attack() and _drone_cd <= 0.0 and _drones_alive() < 3:
				_launch_drones()
				attack_done()
			elif ready_to_attack() and _sweep_cd <= 0.0 and can_see_target():
				_state = "sweep"
				_t = 1.1 if _hot else 1.5
				_sweep_arc = deg_to_rad(130.0 if _hot else 100.0)
				_sweep_dir = 1.0 if randf() < 0.5 else -1.0
				_sweep_from = to_p.angle() - _sweep_arc / 2.0 * _sweep_dir
				_shot_t = 0.0
				world.sfx_at("servo", global_position, 0.0, 0.3)
		"sweep":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			var total := 1.1 if _hot else 1.5
			var k := 1.0 - clampf(_t / total, 0.0, 1.0)
			var a := _sweep_from + _sweep_arc * k * _sweep_dir
			_shot_t -= delta
			if _shot_t <= 0.0:
				_shot_t = 0.07
				var dir := Vector2.from_angle(a)
				world.spawn_bullet(global_position + dir * 22.0, dir, 200.0, 1.0, 1.4, 1, 0.0, "laser", 18.0)
				world.sfx_at("laser", global_position, -6.0, 0.2)
			if _t <= 0.0:
				_state = "move"
				attack_done()
				_sweep_cd = 2.4 if _hot else 3.6
		"stomp":
			sprite.frame = 5
			if _t <= 0.0:
				world.sfx_at("slam", global_position, 3.0, 0.0)
				world.shake_area(8.0)
				world.spawn_spark(global_position)
				if d < STOMP_RANGE:
					hit_target(2.0, to_p.normalized())
				_state = "move"
				attack_done()
				_stomp_cd = 2.6


func _drones_alive() -> int:
	for i in range(_drones.size() - 1, -1, -1):
		if not is_instance_valid(_drones[i]) or _drones[i].dead:
			_drones.remove_at(i)
	return _drones.size()


func _launch_drones() -> void:
	_drone_cd = 8.0 if _hot else 10.0
	world.sfx_at("zip", global_position, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		var e := world.spawn_enemy(global_position + Vector2(18.0 * s, -10.0), "drone")
		if e:
			e.alert()
			_drones.append(e)


func on_death() -> void:
	world.shake_area(10.0)
	for i in 3:
		world.spawn_wreck(global_position + Vector2(randf_range(-20, 20), randf_range(-14, 10)))
