class_name Boss
extends Enemy
## Meat-bag guardian, boss of the Dormitory. Sleeps in its room until you walk in.
## Attacks: bile volley from its belly maw (4 per glob) after a 3 s charge, every 8 s, and a belly
## slam when you're close (8), every 10 s. Like every boss, it waits 4 s between two attacks.
## Below 40% HP it enrages: faster, wider volleys whose globs turn toward you after 1.5 s.

const SLAM_RANGE := 58.0
const BILE_DAMAGE := 4.0
const SLAM_DAMAGE := 8.0
const HOMING_AFTER := 1.5  ## enraged: the bile turns toward you after this long in the air
const VOLLEY_CHARGE := 3.0  ## the maw swells this long before the volley
const VOLLEY_COOLDOWN := 8.0
const SLAM_COOLDOWN := 10.0

var arena := Rect2()
var awake := false
var enraged := false
var _state := "move"  # move | volley | slam
var _t := 0.0
var _volley_cd := 2.0
var _slam_cd := 0.0


func _init() -> void:
	max_hp = 240.0
	speed = 24.0
	hurt_radius = 22.0
	body_radius = 17.0
	xp_value = 12
	green_blood = true
	heavy = true
	is_boss = true
	sprite_offset = Vector2(0, -29)


func alert() -> void:
	pass  # only wakes when the player enters its room


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if not awake and amount < 1000.0:
		_wake()
	super.take_damage(amount, dir, knockback)
	if not enraged and hp < max_hp * 0.4 and not dead:
		enraged = true
		speed = 34.0
		world.sfx_at("roar", global_position, 0.0, 0.05)
		world.say("THE GUARDIAN IS ENRAGED", Color(1.0, 0.5, 0.3))


func _leave_walk(delta: float) -> void:
	_walk(delta, 6.0 if enraged else 4.0)


func _wake() -> void:
	awake = true
	aggro = true
	world.sfx("roar", 2.0, 0.05)
	world.shake_area(6.0)
	world.on_boss_awake(self, "MEAT-BAG GUARDIAN")
	world.say("THE GUARDIAN WAKES", Color(1.0, 0.4, 0.3))


func _physics_process(delta: float) -> void:
	if dead:
		return
	if puppet:
		_puppet_tick(delta)
		seen = world.player != null and global_position.distance_to(world.player.global_position) < 230.0
		return
	flash = maxf(0.0, flash - delta)
	stun = maxf(0.0, stun - delta)
	exposed = maxf(0.0, exposed - delta)
	tick_status(delta)
	if dead:
		return
	attack_pause = maxf(0.0, attack_pause - delta * Game.boss_cd_rate())
	sprite.modulate = status_tint()
	target_player = world.nearest_player(global_position)
	var p := target_player
	if p == null:
		return
	if not awake:
		sprite.frame = 0
		for q in world.alive_players():  # anyone walking into the arena wakes it
			if world.state == "play" and arena.grow(12).has_point(q.global_position):
				_wake()
				break
		return
	seen = world.player != null and global_position.distance_to(world.player.global_position) < 230.0
	if world.active_boss != self:
		world.on_boss_awake(self, "MEAT-BAG GUARDIAN")
	desired = Vector2.ZERO
	if world.state == "play" and stun <= 0.0:
		world.hostile_mult = dmg_mult  # the stats menu's damage
		if not _leave_spot(delta, global_position.distance_to(p.global_position), world.has_los(global_position, p.global_position)):
			_think(delta, p.global_position - global_position)
		world.hostile_mult = 1.0
	desired *= speed_mult * pace()
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	global_position = global_position.clamp(arena.position, arena.end)


func _think(delta: float, to_p: Vector2) -> void:
	var d := to_p.length()
	_t -= delta
	_slam_cd -= delta * Game.boss_cd_rate()
	_volley_cd -= delta * Game.boss_cd_rate()
	anim_t += delta * (6.0 if enraged else 4.0)
	match _state:
		"move":
			sprite.frame = int(anim_t) % 4
			if d > 30.0:
				var at := target_player.global_position
				desired = _wide_dir(at, delta, world.has_los(global_position, at)) * speed
			if not ready_to_attack():
				pass
			elif d < SLAM_RANGE and _slam_cd <= 0.0:
				_state = "slam"
				_t = 0.6 if enraged else 0.8
				world.fx_ring(global_position, SLAM_RANGE, _t, Color(1.0, 0.2, 0.1), false, self)
			elif _volley_cd <= 0.0 and world.has_los(global_position, target_player.global_position):
				_state = "volley"
				_t = VOLLEY_CHARGE
				world.fx_ring(global_position, 30.0, _t, Color(0.6, 1.0, 0.3), true, self)
				world.sfx_at("spit", global_position, -4.0, -0.4)
		"volley":
			sprite.frame = 4
			if _t <= 0.0:
				world.sfx_at("spit", global_position, 2.0)
				_fire_volley(to_p)
				_state = "move"
				_volley_cd = VOLLEY_COOLDOWN * (0.75 if enraged else 1.0)
				attack_done()
		"slam":
			sprite.frame = 5 if int(_t * 12.0) % 2 == 0 else 1
			if _t <= 0.0:
				world.sfx_at("slam", global_position, 2.0)
				world.shake_area(8.0)
				world.spawn_blood(global_position, Vector2.ZERO, 14, true)
				if d < SLAM_RANGE:
					target_player.hurt(SLAM_DAMAGE, to_p.normalized())
				_state = "move"
				_slam_cd = SLAM_COOLDOWN * (0.75 if enraged else 1.0)
				attack_done()


func _fire_volley(to_p: Vector2) -> void:
	var n := 8 if enraged else 5  # sparse enough to slip between the globs
	var arc := deg_to_rad(95.0 if enraged else 60.0)
	var base := to_p.angle()
	for i in n:
		var a := base - arc / 2.0 + arc * float(i) / float(n - 1)
		world.spawn_bullet(global_position + Vector2.from_angle(a) * 14.0, Vector2.from_angle(a),
			125.0 + randf_range(-10.0, 10.0), BILE_DAMAGE, 3.0, 1, 0.0, "bile", 20.0,
			HOMING_AFTER if enraged else 0.0)


func on_death() -> void:
	world.sfx("roar", 0.0, 0.3)
	world.shake_area(10.0)
	world.spawn_gibs(global_position, 16, true)
	for i in 6:
		world.spawn_blood_decal(global_position + Vector2(randf_range(-28, 28), randf_range(-18, 18)), true)
