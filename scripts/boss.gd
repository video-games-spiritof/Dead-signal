class_name Boss
extends Enemy
## Meat-bag guardian. Sleeps in its terminal room until you walk in.
## Attacks: bile volley from its belly maw, and a belly slam when you're close.
## Below 40% HP it enrages (faster, wider volleys). Killing it unlocks the terminal.

const SLAM_RANGE := 58.0

var arena := Rect2()
var terminal: Terminal
var awake := false
var enraged := false
var _state := "move"  # move | volley | slam
var _t := 0.0
var _volley_cd := 2.0
var _slam_cd := 0.0
var _ring: Ring


func _init() -> void:
	max_hp = 150.0
	speed = 24.0
	hurt_radius = 22.0
	body_radius = 17.0
	xp_value = 12
	medpack_chance = 0.0
	green_blood = true
	frames = 6
	sprite_offset = Vector2(0, -29)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/boss.png")


func alert() -> void:
	pass  # only wakes when the player enters its room


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if not awake and amount < 1000.0:
		_wake()
	super.take_damage(amount, dir, knockback * 0.15)
	if not enraged and hp < max_hp * 0.4 and not dead:
		enraged = true
		speed = 34.0
		Sfx.play_at("roar", global_position, 0.0, 0.05)
		Game.say("THE GUARDIAN IS ENRAGED", Color(1.0, 0.5, 0.3))


## bosses shrug off most crowd control
func stun_for(t: float) -> void:
	stun = maxf(stun, t * 0.3)


func _wake() -> void:
	awake = true
	aggro = true
	Sfx.play("roar", 2.0, 0.05)
	world.add_shake(6.0)
	world.on_boss_awake(self)
	Game.say("A GUARDIAN BLOCKS THE TERMINAL", Color(1.0, 0.4, 0.3))


func _physics_process(delta: float) -> void:
	if dead:
		return
	flash = maxf(0.0, flash - delta)
	stun = maxf(0.0, stun - delta)
	slow = maxf(0.0, slow - delta)
	sprite.modulate = status_tint()
	var p := world.player
	if not awake:
		sprite.frame = 0
		if world.state == "play" and not p.dead and arena.grow(12).has_point(p.global_position):
			_wake()
		return
	seen = global_position.distance_to(p.global_position) < 230.0  # big enough to notice
	if world.active_boss != self and arena.grow(40).has_point(p.global_position):
		world.on_boss_awake(self)
	desired = Vector2.ZERO
	if world.state == "play" and not p.dead and stun <= 0.0:
		_think(delta, p.global_position - global_position)
	if slow > 0.0:
		desired *= 0.5
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	global_position = global_position.clamp(arena.position, arena.end)


func _think(delta: float, to_p: Vector2) -> void:
	var d := to_p.length()
	_t -= delta
	_slam_cd -= delta
	_volley_cd -= delta
	anim_t += delta * (6.0 if enraged else 4.0)
	match _state:
		"move":
			sprite.frame = int(anim_t) % 4
			if d > 30.0:
				desired = to_p.normalized() * speed
			if d < SLAM_RANGE and _slam_cd <= 0.0:
				_state = "slam"
				_t = 0.6 if enraged else 0.8
				_ring = Ring.new()
				_ring.radius = SLAM_RANGE
				_ring.duration = _t
				_ring.color = Color(1.0, 0.2, 0.1)
				_ring.target = self
				world.glow.add_child(_ring)
			elif _volley_cd <= 0.0 and world.has_los(global_position, world.player.global_position):
				_state = "volley"
				_t = 0.45
				Sfx.play_at("spit", global_position, 0.0)
		"volley":
			sprite.frame = 4
			if _t <= 0.0:
				_fire_volley(to_p)
				_state = "move"
				_volley_cd = 1.7 if enraged else 2.6
		"slam":
			sprite.frame = 5 if int(_t * 12.0) % 2 == 0 else 1
			if _t <= 0.0:
				Sfx.play_at("slam", global_position, 2.0)
				world.add_shake(8.0)
				world.spawn_blood(global_position, Vector2.ZERO, 14, true)
				if d < SLAM_RANGE:
					world.player.hurt(2, to_p.normalized())
				_state = "move"
				_slam_cd = 2.4 if enraged else 3.4
				_volley_cd = maxf(_volley_cd, 0.8)


func _fire_volley(to_p: Vector2) -> void:
	var n := 11 if enraged else 7
	var arc := deg_to_rad(95.0 if enraged else 60.0)
	var base := to_p.angle()
	for i in n:
		var a := base - arc / 2.0 + arc * float(i) / float(n - 1)
		world.spawn_bullet(global_position + Vector2.from_angle(a) * 14.0, Vector2.from_angle(a),
			125.0 + randf_range(-10.0, 10.0), 1.0, 3.0, 1, 0.0, "bile", 20.0)


func on_death() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	Sfx.play("roar", 0.0, 0.3)
	world.add_shake(10.0)
	world.spawn_gibs(global_position, 16, true)
	for i in 6:
		world.spawn_blood_decal(global_position + Vector2(randf_range(-28, 28), randf_range(-18, 18)), true)
	world.spawn_medpack.call_deferred(global_position + Vector2(-14, 0))
	world.spawn_medpack.call_deferred(global_position + Vector2(14, 0))
	if terminal:
		terminal.unlock()
