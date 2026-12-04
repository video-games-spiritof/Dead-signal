class_name Player
extends CharacterBody2D
## Twin-stick hero. Left stick moves, right stick (or mouse) aims, RT uses the current tool.
## Stats and tools come from the chosen character (Game.CHARACTERS):
##   red   ENGINEER  pistol, shotgun, grapple, grenade · LT focus aim · X reload
##   green BRUISER   chainsaw, stim, shock burst, aspiration · LT sprint · X shove
##   white OCCULTIST bat shrine, snare trap, fountain, mirror · LT focus · X repel
## Every tool has its own cooldown.

const GUN_HEIGHT := 11.0
const FOCUS_MULT := 0.58
const SPRINT_MULT := 1.45
const STAMINA_MAX := 2.5
const SHOVE_CD := 1.2
const REPEL_CD := 5.0
const PULL_TIMEOUT := 0.9
const GRENADE_TAP := 0.2  ## shorter press = quick throw; hold longer to aim the landing spot
const GRENADE_MAX_RANGE := 220.0

var world: World
var char_id := "red"
var max_hp := 10
var hp := 10.0
var speed := 82.0
var dead := false
var aim := Vector2.DOWN
var weapon := 0
var ammo: Array[int] = []
var tool_cd: Array[float] = []
var tool_cd_total: Array[float] = []
var reloading := 0.0
var reload_total := 1.0
var iframes := 0.0
var hurt_flash := 0.0
var focus := false
var sprinting := false
var stamina := STAMINA_MAX
var ability_cd := 0.0
var ability_cd_total := 1.0
var stim_t := 0.0  ## bruiser stim: x2 speed, x2 attack speed, regen
var pulling := false  ## being reeled in by the grapple
var building := false  ## occultist channelling a build
var build_progress := 0.0
var knock := Vector2.ZERO

var _data: Dictionary
var _last_attack := 0
var _stamina_delay := 0.0
var _regen_t := 0.0
var _dash_t := 0.0
var _dash_vel := Vector2.ZERO
var _hook: GrappleHook
var _pull_t := 0.0
var _build_tool := -1
var _build_pos := Vector2.ZERO
var _build_ring: Ring
var _build_hum := 0.0
var _g_hold := 0.0
var _g_reticle: Ring
var _saw_t := 0.0  ## > 0 while the chainsaw is running
var _saw_phase := 0.0
var _saw_tick := 0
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
	char_id = Game.character
	_data = Game.char_data()
	max_hp = int(_data["hp"])
	hp = float(max_hp)
	speed = float(_data["speed"])

	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | 4
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = load(str(_data["texture"]))
	_sprite.hframes = 4
	_sprite.vframes = 3
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)

	_gun_pivot = Node2D.new()
	_gun_pivot.position = Vector2(0, -GUN_HEIGHT)
	_gun_pivot.visible = char_id != "white"  # the occultist works bare-handed
	add_child(_gun_pivot)
	_gun = Sprite2D.new()
	_gun.texture = preload("res://assets/sprites/weapons.png")
	_gun.region_enabled = true
	_gun.offset = Vector2(4, 0)  # grip sits on the pivot = the hand
	_gun_pivot.add_child(_gun)

	var radial: Texture2D = preload("res://assets/sprites/light_radial.png")
	_cone = PointLight2D.new()
	_cone.texture = preload("res://assets/sprites/light_cone.png")
	_cone.texture_scale = 1.8
	_cone.energy = 1.25
	_cone.color = Color(1.0, 0.95, 0.85)
	_cone.shadow_enabled = true
	_cone.shadow_filter = Light2D.SHADOW_FILTER_NONE  # cheap on old GPUs
	_cone.position = Vector2(0, -6)
	add_child(_cone)
	_aura = PointLight2D.new()
	_aura.texture = radial
	_aura.texture_scale = 0.45
	_aura.energy = 0.75
	_aura.color = Color(0.75, 0.85, 1.0)
	_aura.shadow_enabled = false  # perf: only the flashlight casts shadows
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

	for w in Game.tools():
		ammo.append(int(w.get("mag", 0)))
		tool_cd.append(0.0)
		tool_cd_total.append(1.0)
	select_weapon(0)


## carried between areas by the subway (each area has its own Player node)
func export_state() -> Dictionary:
	return {"hp": hp, "ammo": ammo.duplicate(), "weapon": weapon, "stamina": stamina}


func import_state(s: Dictionary) -> void:
	hp = float(s.get("hp", hp))
	var a: Array = s.get("ammo", [])
	for i in mini(a.size(), ammo.size()):
		ammo[i] = int(a[i])
	stamina = float(s.get("stamina", stamina))
	reloading = 0.0
	_end_pull()
	_cancel_build()
	_dash_t = 0.0
	knock = Vector2.ZERO
	select_weapon(int(s.get("weapon", 0)))


# ------------------------------------------------------------------ tools
func current() -> Dictionary:
	return Game.tools()[weapon]


func uses_ammo() -> bool:
	return current().has("mag")


## 0 = just used, 1 = ready (for the HUD)
func readiness() -> float:
	return 1.0 - tool_cd[weapon] / maxf(tool_cd_total[weapon], 0.01)


func select_weapon(i: int) -> void:
	_cancel_build()
	_cancel_grenade()
	weapon = clampi(i, 0, Game.level - 1)
	reloading = 0.0
	if not current().get("utility", false):
		_last_attack = weapon
	tool_cd[weapon] = maxf(tool_cd[weapon], 0.12)
	_gun.region_rect = Rect2(int(current()["icon"]) * 20, 0, 20, 10)


func _cycle(dir: int) -> void:
	if Game.level <= 1:
		return
	select_weapon(wrapi(weapon + dir, 0, Game.level))
	Sfx.play("empty", -6.0, 0.0)


func start_reload() -> void:
	var w := current()
	if not w.has("mag") or reloading > 0.0 or ammo[weapon] >= int(w["mag"]):
		return
	reload_total = float(w["reload"])
	reloading = reload_total
	Sfx.play("reload", -2.0, 0.0)


## where the weapon is held, in world space (visual height included)
func hand_global() -> Vector2:
	return global_position + _gun_pivot.position


func muzzle_ground() -> Vector2:
	return global_position + aim * 12.0


func _set_cd(seconds: float) -> void:
	tool_cd[weapon] = seconds
	tool_cd_total[weapon] = seconds


func _unhandled_input(event: InputEvent) -> void:
	if dead or world.state != "play":
		return
	if event.is_action_pressed("next_weapon"):
		_cycle(1)
	elif event.is_action_pressed("prev_weapon"):
		_cycle(-1)
	elif event.is_action_pressed("reload"):
		_use_ability()
	elif event.is_action_pressed("locator"):
		world.show_locator()


## Reload / Ability button: reload (red), shove (green), repel pulse (white)
func _use_ability() -> void:
	match str(_data["ability"]):
		"reload":
			start_reload()
		"shove":
			if ability_cd > 0.0:
				return
			ability_cd = SHOVE_CD
			ability_cd_total = SHOVE_CD
			world.melee(global_position, aim, 38.0, 80.0, 1.0, 320.0, 0.8)
			_slash_fx(38.0, 80.0, Color(0.6, 1.0, 0.5))
			knock += aim * 60.0
			Sfx.play("thud", -2.0)
			world.add_shake(2.5)
		"repel":
			if ability_cd > 0.0:
				return
			ability_cd = REPEL_CD
			ability_cd_total = REPEL_CD
			world.melee(global_position, aim, 46.0, 360.0, 0.5, 280.0, 0.6)
			_ring_fx(46.0, 0.25, Color(0.8, 0.55, 1.0))
			Sfx.play("summon", 0.0, 0.0)


# ------------------------------------------------------------------ frame
func _physics_process(delta: float) -> void:
	if dead:
		_laser.visible = false
		return
	iframes = maxf(0.0, iframes - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	ability_cd = maxf(0.0, ability_cd - delta)
	for i in tool_cd.size():
		tool_cd[i] = maxf(0.0, tool_cd[i] - delta)
	_tick_stim(delta)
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

	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down") if playing else Vector2.ZERO

	# --- grapple pull overrides everything
	if pulling:
		_tick_pull(delta)
		_animate(delta, Vector2.ZERO)
		return

	# --- shock-burst dash
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = _dash_vel
		move_and_slide()
		_animate(delta, Vector2.ZERO)
		return

	# --- move (LT = focus aim, or sprint for the bruiser)
	var lt := playing and Input.is_action_pressed("focus")
	var can_sprint := str(_data["lt"]) == "sprint"
	focus = lt and not can_sprint
	sprinting = lt and can_sprint and stamina > 0.0 and move.length() > 0.1
	if sprinting:
		stamina = maxf(0.0, stamina - delta)
		_stamina_delay = 0.6
	else:
		_stamina_delay -= delta
		if _stamina_delay <= 0.0:
			stamina = minf(STAMINA_MAX, stamina + delta)
	if stick.length() <= 0.3 and not Game.using_mouse and move.length() > 0.2:
		aim = aim.slerp(move.normalized(), minf(1.0, delta * 10.0)).normalized()
	var mult := SPRINT_MULT if sprinting else (FOCUS_MULT if focus else 1.0)
	if stim_t > 0.0:
		mult *= 2.0
	if building:
		mult = 0.0
	velocity = move * speed * mult + knock
	knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
	move_and_slide()

	# --- use tool
	var firing := playing and Input.is_action_pressed("fire")
	if building:
		_tick_build(delta, firing, move)
	elif str(current()["kind"]) == "grenade":
		_tick_grenade(delta, firing, stick)
	elif firing:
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
	if tool_cd[weapon] > 0.0 or reloading > 0.0:
		return
	var w := current()
	var kind := str(w["kind"])
	var interval := float(w["interval"])
	if stim_t > 0.0 and not w.get("utility", false):
		interval *= 0.5  # stim: double attack speed
	match kind:
		"gun", "grenade":
			_set_cd(interval)
			if not _fire_gun(w):
				return
		"hook":
			_set_cd(interval)
			_fire_hook(w)
		"chainsaw":
			_set_cd(interval)
			world.melee(global_position, aim, float(w["range"]), float(w["arc"]), float(w["dmg"]),
				float(w["knock"]), float(w["stun"]))
			_saw_t = 0.15
			_saw_tick += 1
			if _saw_tick % 2 == 0:  # sparks follow the sweeping blade
				var s := Slash.new()
				s.reach = float(w["range"])
				s.arc = deg_to_rad(28.0)
				s.color = Color(1.0, 0.6, 0.3)
				s.global_position = global_position + Vector2(0, -8)
				s.rotation = aim.angle() + _saw_offset()
				world.glow.add_child(s)
			world.add_shake(float(w["shake"]))
			world.make_noise(global_position, float(w["noise"]))
			return
		"stim":
			_set_cd(interval)
			stim_t = float(w["duration"])
			_regen_t = float(w["regen_every"])
			Game.say("STIM — SPEED AND ATTACKS x2", Color(0.5, 1.0, 0.5))
			select_weapon(_last_attack)
		"burst":
			_set_cd(interval)
			world.melee(global_position, aim, float(w["radius"]), 360.0, float(w["dmg"]),
				float(w["knock"]), float(w["stun"]))
			_ring_fx(float(w["radius"]), 0.2, Color(1.0, 0.85, 0.4))
			_dash_t = float(w["dash_time"])
			_dash_vel = -aim * float(w["dash"])  # dash away from where you look
			iframes = maxf(iframes, _dash_t + 0.05)
		"vacuum":
			_set_cd(interval)
			var pulled := world.vacuum(global_position, float(w["radius"]), float(w["stun"]))
			var r := Ring.new()  # shrinking ring = things get sucked in
			r.radius = float(w["radius"])
			r.duration = 0.35
			r.color = Color(0.6, 0.85, 1.0)
			r.target = self
			r.inward = true
			world.glow.add_child(r)
			if pulled == 0:
				Game.say("NOTHING TO PULL", Color(0.6, 0.7, 0.8))
			select_weapon(_last_attack)
		"place":
			if not world.can_place(w):
				_set_cd(0.6)
				return
			_set_cd(interval)
			world.place_structure(w, _place_pos())
		"build":
			if not world.can_place(w):
				_set_cd(0.6)
				return
			_start_build()
			return
	Sfx.play(str(w["sfx"]), -3.0)
	world.add_shake(float(w.get("shake", 0.0)))
	world.make_noise(global_position, float(w.get("noise", 0.0)))


func _tick_stim(delta: float) -> void:
	if stim_t <= 0.0:
		return
	stim_t -= delta
	_regen_t -= delta
	if _regen_t <= 0.0:
		_regen_t = float(Game.GREEN_TOOLS[1]["regen_every"])
		if hp < max_hp:
			hp = minf(max_hp, hp + 1.0)
	if stim_t <= 0.0:
		Game.say("STIM WORE OFF", Color(0.6, 0.7, 0.6))


# ------------------------------------------------------------------ guns
## returns false when the shot didn't happen (empty magazine)
func _fire_gun(w: Dictionary) -> bool:
	if ammo[weapon] <= 0:
		start_reload()
		return false
	ammo[weapon] -= 1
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
	if ammo[weapon] <= 0:
		start_reload()  # auto-reload; Reload (R / X) also reloads early
	return true


# ------------------------------------------------------------------ grenade
## Tap: throw at the default range. Hold: a reticle appears, aim it (mouse position, or
## right-stick direction with the tilt setting the distance), release to throw there.
func _tick_grenade(delta: float, firing: bool, stick: Vector2) -> void:
	var w := current()
	if tool_cd[weapon] > 0.0 or reloading > 0.0:
		_cancel_grenade()
		return
	if ammo[weapon] <= 0:
		start_reload()
		return
	if firing:
		_g_hold += delta
		if _g_hold >= GRENADE_TAP:
			_show_reticle(_grenade_target(stick), float(w["radius"]))
		return
	if _g_hold <= 0.0:
		return
	var target := muzzle_ground() + aim * float(w["range"])
	if _g_hold >= GRENADE_TAP:
		target = _grenade_target(stick)
	_cancel_grenade()
	_set_cd(float(w["interval"]))
	ammo[weapon] -= 1
	var origin := muzzle_ground() if world.has_los(global_position, muzzle_ground()) else global_position
	world.spawn_grenade_at(origin, target, w)
	Sfx.play(str(w["sfx"]), -3.0)
	world.make_noise(global_position, float(w["noise"]))
	if ammo[weapon] <= 0:
		start_reload()


func _grenade_target(stick: Vector2) -> Vector2:
	var v: Vector2
	if Game.using_mouse:
		v = (get_global_mouse_position() - global_position).limit_length(GRENADE_MAX_RANGE)
	else:
		var tilt := clampf((stick.length() - 0.3) / 0.7, 0.0, 1.0)
		v = aim * lerpf(40.0, GRENADE_MAX_RANGE, tilt)
	return world.ray_end(global_position, global_position + v)


func _show_reticle(pos: Vector2, radius: float) -> void:
	if not is_instance_valid(_g_reticle):
		_g_reticle = Ring.new()
		_g_reticle.manual = true
		_g_reticle.color = Color(1.0, 0.6, 0.2)
		world.glow.add_child(_g_reticle)
	_g_reticle.radius = radius
	_g_reticle.progress = 1.0
	_g_reticle.global_position = pos
	_g_reticle.queue_redraw()


func _cancel_grenade() -> void:
	_g_hold = 0.0
	if is_instance_valid(_g_reticle):
		_g_reticle.queue_free()
	_g_reticle = null


# ------------------------------------------------------------------ grapple
func _fire_hook(w: Dictionary) -> void:
	if is_instance_valid(_hook):
		_hook.queue_free()
	_hook = GrappleHook.new()
	_hook.world = world
	_hook.player = self
	_hook.ground = muzzle_ground() if world.has_los(global_position, muzzle_ground()) else global_position
	_hook.dir = aim
	_hook.speed = float(w["speed"])
	_hook.max_range = float(w["range"])
	_hook.dmg = float(w["dmg"])
	_hook.stun = float(w["stun"])
	_hook.pull_speed = float(w["pull"])
	world.glow.add_child(_hook)


## called by the hook when it bites into a wall, object or monster
func start_pull(hook: GrappleHook) -> void:
	_cancel_build()
	_hook = hook
	pulling = true
	_pull_t = 0.0


func _tick_pull(delta: float) -> void:
	_pull_t += delta
	if not is_instance_valid(_hook):
		_end_pull()
		return
	var to := _hook.ground - global_position
	var stop := 12.0
	if is_instance_valid(_hook.target_enemy):
		stop += _hook.target_enemy.body_radius + 4.0
	if to.length() <= stop or _pull_t > PULL_TIMEOUT:
		_end_pull()
		return
	var before := global_position
	velocity = to.normalized() * _hook.pull_speed
	move_and_slide()
	if _pull_t > 0.1 and global_position.distance_to(before) < 0.5:
		_end_pull()  # blocked by something


func _end_pull() -> void:
	pulling = false
	knock = Vector2.ZERO
	if is_instance_valid(_hook):
		_hook.queue_free()
	_hook = null


# ------------------------------------------------------------------ builds (occultist)
func _place_pos() -> Vector2:
	return world.ray_end(global_position, global_position + aim * 28.0) - aim * 4.0


func _start_build() -> void:
	building = true
	build_progress = 0.0
	_build_tool = weapon
	_build_pos = _place_pos()
	_build_hum = 0.0
	_build_ring = Ring.new()
	_build_ring.radius = 10.0
	_build_ring.color = Color(0.8, 0.55, 1.0)
	_build_ring.manual = true
	_build_ring.global_position = _build_pos + Vector2(0, -6)
	world.glow.add_child(_build_ring)


## channelling: hold the attack button and stand still for build_time seconds
func _tick_build(delta: float, firing: bool, move: Vector2) -> void:
	var w := current()
	if not firing or move.length() > 0.2 or _build_tool != weapon:
		_cancel_build()
		return
	build_progress += delta / float(w["build_time"])
	_build_hum -= delta
	if _build_hum <= 0.0:
		_build_hum = 0.5
		Sfx.play("channel", -6.0, 0.0)
	_build_ring.visible = true
	_build_ring.progress = build_progress
	_build_ring.queue_redraw()
	world.hud.prompt = "CHANNELLING %s…" % str(w["name"])
	if build_progress >= 1.0:
		var pos := _build_pos
		_cancel_build()
		_set_cd(float(w["interval"]))
		world.place_structure(w, pos)
		Sfx.play(str(w["sfx"]), -2.0)


func _cancel_build() -> void:
	building = false
	build_progress = 0.0
	if is_instance_valid(_build_ring):
		_build_ring.queue_free()
	_build_ring = null


# ------------------------------------------------------------------ fx
## current chainsaw sweep angle around the aim direction (±35°)
func _saw_offset() -> float:
	return sin(_saw_phase) * deg_to_rad(35.0) if _saw_t > 0.0 else 0.0


func _slash_fx(reach: float, arc_deg: float, color: Color) -> void:
	var s := Slash.new()
	s.reach = reach
	s.arc = deg_to_rad(arc_deg)
	s.color = color
	s.global_position = global_position + Vector2(0, -8)
	s.rotation = aim.angle()
	world.glow.add_child(s)


func _ring_fx(radius: float, duration: float, color: Color) -> void:
	var r := Ring.new()
	r.radius = radius
	r.duration = duration
	r.color = color
	r.target = self
	world.glow.add_child(r)


# ------------------------------------------------------------------ health
func hurt(amount: float, from_dir: Vector2) -> void:
	if dead or iframes > 0.0 or world.state != "play":
		return
	_cancel_build()
	hp -= amount
	iframes = 0.8
	hurt_flash = 0.35
	knock += from_dir * 140.0
	Sfx.play("hurt", 0.0)
	world.add_shake(5.0)
	world.spawn_blood(global_position, from_dir, 6)
	if hp <= 0.0:
		hp = 0.0
		_die()


## med packs restore 40% of max health
func heal_amount() -> int:
	return maxi(1, int(ceil(max_hp * 0.4)))


func heal(amount: int) -> void:
	hp = minf(max_hp, hp + amount)


func _die() -> void:
	dead = true
	_cancel_grenade()
	Sfx.set_loop("chainsaw", false)
	_cancel_build()
	_end_pull()
	velocity = Vector2.ZERO
	_sprite.rotation = PI / 2.0
	_sprite.offset = Vector2(0, -6)
	_gun_pivot.visible = false
	_cone.energy = 0.3
	world.spawn_gibs(global_position, 6)
	world.on_player_dead()


# ------------------------------------------------------------------ visuals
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
	var moving := move.length() > 0.1 and not building
	if moving:
		var rate := 7.0 if focus else (16.0 if sprinting or stim_t > 0.0 else 10.0)
		_anim_t += delta * rate
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 3.0 / rate
			Sfx.play("step", -10.0, 0.2)
	else:
		_anim_t = 0.0
	_sprite.frame = row * 4 + (int(_anim_t) % 4 if moving else 0)
	_sprite.flip_h = flip
	# blink while invulnerable, green tint while stimmed
	_sprite.visible = iframes <= 0.0 or int(iframes * 20.0) % 2 == 0
	_sprite.modulate = Color(0.8, 1.4, 0.8) if stim_t > 0.0 else Color.WHITE

	# chainsaw: the blade sweeps left-right in front while it runs (engine loop while held)
	Sfx.set_loop("chainsaw", _saw_t > 0.0 and not dead, -4.0)
	if _saw_t > 0.0:
		_saw_t -= delta
		_saw_phase += delta * 9.0
	else:
		_saw_phase = 0.0
	# the pivot is the hand: side view = front hand, front/back view = hand on the aim side
	var side := 1.0 if aim.x >= 0.0 else -1.0
	match row:
		2:
			_gun_pivot.position = Vector2(5.0 * side, -10.0)
		0:
			_gun_pivot.position = Vector2(8.0 * side, -9.0)
		_:
			_gun_pivot.position = Vector2(8.0 * side, -10.0)
	_gun_pivot.rotation = a + _saw_offset()
	_gun.flip_v = aim.x < 0.0
	# held item behind the body when aiming up
	var gun_index := 0 if row == 1 else get_child_count() - 1
	if _gun_pivot.get_index() != gun_index:
		move_child(_gun_pivot, gun_index)

	_cone.rotation = a
	var hpf := hp / max_hp
	_rig.color = Color(1.0, 0.2, 0.15).lerp(Color(1.0, 0.85, 0.2), clampf(hpf * 2.0, 0, 1)) if hpf < 0.5 \
		else Color(1.0, 0.85, 0.2).lerp(Color(0.3, 1.0, 0.7), (hpf - 0.5) * 2.0)

	# laser sight + muzzle flash live in the unlit glow layer (guns and grapple)
	var vis_off := Vector2(0, -GUN_HEIGHT)
	var start := hand_global() + aim * 12.0
	var kind := str(current()["kind"])
	_laser.visible = kind == "gun" or kind == "hook"
	if _laser.visible:
		var reach := 230.0 if kind == "hook" else (300.0 if focus else 180.0)
		var end := world.ray_end(global_position, global_position + aim * reach) + vis_off
		_laser.points = PackedVector2Array([start, end])
		_laser.default_color = Color(0.3, 0.8, 1.0, 0.3) if kind == "hook" \
			else Color(1.0, 0.15, 0.1, 0.55 if focus else 0.25)
	_muzzle_t -= delta
	_muzzle.visible = _muzzle_t > 0.0
	if _muzzle.visible:
		_muzzle.global_position = start
		_muzzle.rotation = a
		_muzzle.frame = clampi(2 - int(_muzzle_t / 0.025), 0, 2)
