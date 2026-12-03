class_name Player
extends CharacterBody2D
## Twin-stick engineer. Left stick moves, right stick (or mouse) aims, RT fires.

const SPEED := 82.0
const FOCUS_SPEED := 48.0
const MAX_HP := 10
const GUN_HEIGHT := 11.0

var world: World
var hp := MAX_HP
var dead := false
var aim := Vector2.DOWN
var weapon := 0
var ammo: Array[int] = []
var cooldown := 0.0
var reloading := 0.0
var reload_total := 1.0
var iframes := 0.0
var hurt_flash := 0.0
var focus := false
var knock := Vector2.ZERO
var _empty_click := 0.0

var _sprite: Sprite2D
var _gun_pivot: Node2D
var _gun: Sprite2D
var _cone: PointLight2D
var _aura: PointLight2D
var _rig: PointLight2D
var _laser: Line2D
var _muzzle: Sprite2D
var _muzzle_t := 0.0
var _anim_t := 0.0
var _step_t := 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | 4
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/player.png")
	_sprite.hframes = 4
	_sprite.vframes = 3
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)

	_gun_pivot = Node2D.new()
	_gun_pivot.position = Vector2(0, -GUN_HEIGHT)
	add_child(_gun_pivot)
	_gun = Sprite2D.new()
	_gun.texture = preload("res://assets/sprites/weapons.png")
	_gun.region_enabled = true
	_gun.offset = Vector2(6, 0)
	_gun_pivot.add_child(_gun)

	var radial: Texture2D = preload("res://assets/sprites/light_radial.png")
	_cone = PointLight2D.new()
	_cone.texture = preload("res://assets/sprites/light_cone.png")
	_cone.texture_scale = 1.8
	_cone.energy = 1.25
	_cone.color = Color(1.0, 0.95, 0.85)
	_cone.shadow_enabled = true
	_cone.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_cone.position = Vector2(0, -6)
	add_child(_cone)
	_aura = PointLight2D.new()
	_aura.texture = radial
	_aura.texture_scale = 0.55
	_aura.energy = 0.75
	_aura.color = Color(0.75, 0.85, 1.0)
	_aura.shadow_enabled = true
	_aura.position = Vector2(0, -6)
	add_child(_aura)
	_rig = PointLight2D.new()  # the RIG spine glow: colour = health
	_rig.texture = radial
	_rig.texture_scale = 0.14
	_rig.energy = 1.2
	_rig.position = Vector2(0, -10)
	add_child(_rig)

	_laser = Line2D.new()
	_laser.width = 1.0
	_laser.default_color = Color(1.0, 0.15, 0.1, 0.35)
	_laser.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	world.glow.add_child(_laser)
	_muzzle = Sprite2D.new()
	_muzzle.texture = preload("res://assets/sprites/muzzle.png")
	_muzzle.hframes = 3
	_muzzle.offset = Vector2(6, 0)
	_muzzle.visible = false
	world.glow.add_child(_muzzle)

	for w in Game.WEAPONS:
		ammo.append(int(w["mag"]))
	select_weapon(0)


func _exit_tree() -> void:
	if is_instance_valid(_laser):
		_laser.queue_free()
	if is_instance_valid(_muzzle):
		_muzzle.queue_free()


func current() -> Dictionary:
	return Game.WEAPONS[weapon]


func select_weapon(i: int) -> void:
	weapon = clampi(i, 0, Game.level - 1)
	reloading = 0.0
	cooldown = 0.15
	_gun.region_rect = Rect2(weapon * 20, 0, 20, 10)


func _cycle(dir: int) -> void:
	if Game.level <= 1:
		return
	select_weapon(wrapi(weapon + dir, 0, Game.level))
	Sfx.play("empty", -6.0, 0.0)


func start_reload() -> void:
	var w := current()
	if reloading > 0.0 or ammo[weapon] >= int(w["mag"]):
		return
	reload_total = float(w["reload"])
	reloading = reload_total
	Sfx.play("reload", -2.0, 0.0)


func muzzle_ground() -> Vector2:
	return global_position + aim * 12.0


func _unhandled_input(event: InputEvent) -> void:
	if dead or world.state != "play":
		return
	if event.is_action_pressed("next_weapon"):
		_cycle(1)
	elif event.is_action_pressed("prev_weapon"):
		_cycle(-1)
	elif event.is_action_pressed("reload"):
		start_reload()
	elif event.is_action_pressed("locator"):
		world.show_locator()


func _physics_process(delta: float) -> void:
	if dead:
		_laser.visible = false
		return
	iframes = maxf(0.0, iframes - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	cooldown = maxf(0.0, cooldown - delta)
	_empty_click = maxf(0.0, _empty_click - delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			ammo[weapon] = int(current()["mag"])

	var playing := world.state == "play"
	# --- aim
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.3:
		aim = _assist(stick.normalized())
		Game.using_mouse = false
	elif Game.using_mouse:
		var to_mouse := get_global_mouse_position() - (global_position + Vector2(0, -GUN_HEIGHT))
		if to_mouse.length() > 4.0:
			aim = to_mouse.normalized()
	focus = Input.is_action_pressed("focus")

	# --- move
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down") if playing else Vector2.ZERO
	if stick.length() <= 0.3 and not Game.using_mouse and move.length() > 0.2:
		aim = aim.slerp(move.normalized(), minf(1.0, delta * 10.0)).normalized()
	velocity = move * (FOCUS_SPEED if focus else SPEED) + knock
	knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
	move_and_slide()

	# --- fire
	if playing and Input.is_action_pressed("fire"):
		_try_fire()

	_animate(delta, move)


## light aim assist for the controller: snap toward an enemy within ~8 degrees
func _assist(dir: Vector2) -> Vector2:
	var best := dir
	var best_a := deg_to_rad(8.0)
	for e: Enemy in world.enemies:
		if e.dead:
			continue
		var to := e.global_position - global_position
		if to.length() > 260.0:
			continue
		var a := absf(dir.angle_to(to))
		if a < best_a and world.has_los(global_position, e.global_position):
			best_a = a
			best = to.normalized()
	return best


func _try_fire() -> void:
	if cooldown > 0.0 or reloading > 0.0:
		return
	var w := current()
	if ammo[weapon] <= 0:
		if _auto_reloads(w):
			start_reload()
		elif _empty_click <= 0.0:
			_empty_click = 0.3
			Sfx.play("empty", -2.0, 0.0)
		return
	ammo[weapon] -= 1
	cooldown = float(w["interval"])
	var origin := muzzle_ground()
	if not world.has_los(global_position, origin):
		origin = global_position
	if w["kind"] == "grenade":
		world.spawn_grenade(origin, aim, w)
	else:
		var spread := float(w["spread"]) * (0.5 if focus else 1.0)
		for i in int(w["pellets"]):
			var ang := aim.angle() + deg_to_rad(randf_range(-spread, spread))
			var spd := float(w["speed"]) * randf_range(0.9, 1.1)
			world.spawn_bullet(origin, Vector2.from_angle(ang), spd, float(w["dmg"]), float(w["life"]),
				0, float(w["knock"]))
		_muzzle_t = 0.07
		knock -= aim * float(w["shake"]) * 8.0
	Sfx.play(str(w["sfx"]), -3.0)
	world.add_shake(float(w["shake"]))
	world.make_noise(global_position, float(w["noise"]))
	if ammo[weapon] <= 0 and _auto_reloads(w):
		start_reload()


## Guns reload manually (Reload button) unless auto-reload is on in Options.
## Grenades always re-arm on their own.
func _auto_reloads(w: Dictionary) -> bool:
	return Game.auto_reload or w["kind"] == "grenade"


func is_empty() -> bool:
	return ammo[weapon] <= 0 and reloading <= 0.0


func hurt(amount: int, from_dir: Vector2) -> void:
	if dead or iframes > 0.0 or world.state != "play":
		return
	hp -= amount
	iframes = 0.8
	hurt_flash = 0.35
	knock += from_dir * 140.0
	Sfx.play("hurt", 0.0)
	world.add_shake(5.0)
	world.spawn_blood(global_position, from_dir, 6)
	if hp <= 0:
		hp = 0
		_die()


func heal(amount: int) -> void:
	hp = mini(MAX_HP, hp + amount)


func _die() -> void:
	dead = true
	velocity = Vector2.ZERO
	_sprite.rotation = PI / 2.0
	_sprite.offset = Vector2(0, -6)
	_gun_pivot.visible = false
	_cone.energy = 0.3
	world.spawn_gibs(global_position, 6)
	world.on_player_dead()


func _animate(delta: float, move: Vector2) -> void:
	var a := aim.angle()
	var row := 2  # side
	var flip := false
	if a > PI * 0.25 and a < PI * 0.75:
		row = 0  # down
	elif a < -PI * 0.25 and a > -PI * 0.75:
		row = 1  # up
	elif absf(a) >= PI * 0.75:
		flip = true
	var moving := move.length() > 0.1
	if moving:
		_anim_t += delta * (7.0 if focus else 10.0)
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.42 if focus else 0.3
			Sfx.play("step", -10.0, 0.2)
	else:
		_anim_t = 0.0
	_sprite.frame = row * 4 + (int(_anim_t) % 4 if moving else 0)
	_sprite.flip_h = flip
	# blink while invulnerable
	_sprite.visible = iframes <= 0.0 or int(iframes * 20.0) % 2 == 0

	_gun_pivot.rotation = a
	_gun.flip_v = aim.x < 0.0
	# gun behind the body when aiming up
	var gun_index := 0 if row == 1 else get_child_count() - 1
	if _gun_pivot.get_index() != gun_index:
		move_child(_gun_pivot, gun_index)

	_cone.rotation = a
	var hpf := float(hp) / MAX_HP
	_rig.color = Color(1.0, 0.2, 0.15).lerp(Color(1.0, 0.85, 0.2), clampf(hpf * 2.0, 0, 1)) if hpf < 0.5 \
		else Color(1.0, 0.85, 0.2).lerp(Color(0.3, 1.0, 0.7), (hpf - 0.5) * 2.0)

	# laser sight + muzzle flash live in the unlit glow layer
	var vis_off := Vector2(0, -GUN_HEIGHT)
	var start := global_position + vis_off + aim * 14.0
	var end := world.ray_end(global_position, global_position + aim * (300.0 if focus else 180.0)) + vis_off
	_laser.visible = current()["kind"] == "gun"
	_laser.points = PackedVector2Array([start, end])
	_laser.default_color = Color(1.0, 0.15, 0.1, 0.55 if focus else 0.25)
	_muzzle_t -= delta
	_muzzle.visible = _muzzle_t > 0.0
	if _muzzle.visible:
		_muzzle.global_position = start
		_muzzle.rotation = a
		_muzzle.frame = clampi(2 - int(_muzzle_t / 0.025), 0, 2)
