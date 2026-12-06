class_name Player
extends CharacterBody2D
## Twin-stick hero. Left stick moves, right stick (or mouse) aims, RT uses the current tool.
## Stats and tools come from the chosen character (Game.CHARACTERS):
##   red   ENGINEER  pistol (upgrade: sniper rifle), shotgun, grapple, grenade · X reload
##   green BRUISER   chainsaw, stim, shock burst, aspiration
##   white OCCULTIST bat shrine, snare trap, fountain, mirror
## Every tool has its own cooldown.
## Multiplayer: the host simulates every player from their PlayerInput (`inp`); on a client
## every player is a `puppet` driven by net_state() snapshots.

const GUN_HEIGHT := 11.0
const PULL_TIMEOUT := 0.9
const GRENADE_TAP := 0.2  ## shorter press = quick throw; hold longer to aim the landing spot
const GRENADE_MAX_RANGE := 220.0
const SNIPER_MAX_RANGE := 320.0  ## how far the sniper crosshair goes
const AIMED_BONUS := 1.5  ## sniper: damage multiplier of a shot aimed with the crosshair

var world: World
var peer_id := 1  ## network id of the person controlling this player (1 = host / solo)
var inp := PlayerInput.new()
var puppet := false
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
var stim_t := 0.0  ## bruiser stim: x2 speed, x2 attack speed, regen
var shield := 0.0  ## absorbs damage before health (upgraded stim / fountain), never above 25% max hp
var boost_t := 0.0  ## upgraded grapple / mirror: speed and attack speed x boost_mult
var boost_mult := 1.0
var pulling := false  ## being reeled in by the grapple
var building := false  ## occultist channelling a build
var build_progress := 0.0
var knock := Vector2.ZERO

var _data: Dictionary
var _tools: Array[Dictionary] = []  ## this player's tools with their upgrades applied
var _tools_ver := -1
var _relics_ver := -1
var revive_progress := 0.0  ## multiplayer: a teammate is holding Interact next to my downed body
var _revive_ring: Ring
var daze_t := 0.0  ## screamer: can't move or use tools
var slowed_t := 0.0  ## sedative darts: half speed
var _calm_t := 0.0  ## seconds since last hurt (Bridge relic: the shield comes back after a while)
var _last_attack := 0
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
var _g_cross: Crosshair  ## sniper: red crosshair while fire is held
var _saw_t := 0.0  ## > 0 while the chainsaw is running
var _saw_phase := 0.0
var _sprite: Sprite2D
var _gun_pivot: Node2D
var _gun: Sprite2D
var _cone: PointLight2D
var _aura: PointLight2D
var _rig: PointLight2D
var _laser: Line2D
var _muzzle: Sprite2D
var _muzzle_t := 0.0
var _last_move := Vector2.ZERO
var _net_pos := Vector2.ZERO
var _net_move := Vector2.ZERO
var _net_hook = null  ## puppet: grapple head position (or null)
var _net_build_pos := Vector2.ZERO
var _has_net := false
var _rope: Line2D
var _anim_t := 0.0
var _step_t := 0.0


func _ready() -> void:
	puppet = world.puppet
	_data = Game.char_data_for(char_id)
	_sync_relics()
	hp = float(max_hp)

	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0 if puppet else 2
	collision_mask = 0 if puppet else 1 | 4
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

	_rope = Line2D.new()
	_rope.width = 1.0
	_rope.default_color = Color(0.75, 0.7, 0.55)
	_rope.visible = false
	world.glow.add_child(_rope)
	_name_tag()
	for i in Game.tools_for(char_id).size():
		ammo.append(int(tool(i).get("mag", 0)))
		tool_cd.append(0.0)
		tool_cd_total.append(1.0)
	select_weapon(0)


## carried between areas by the subway (each area has its own Player node)
func export_state() -> Dictionary:
	return {"hp": hp, "ammo": ammo.duplicate(), "weapon": weapon}


func import_state(s: Dictionary) -> void:
	hp = float(s.get("hp", hp))
	var a: Array = s.get("ammo", [])
	for i in mini(a.size(), ammo.size()):
		ammo[i] = int(a[i])
	reloading = 0.0
	_end_pull()
	_cancel_build()
	_dash_t = 0.0
	knock = Vector2.ZERO
	select_weapon(int(s.get("weapon", 0)))


# ------------------------------------------------------------------ tools
func current() -> Dictionary:
	return tool(weapon)


## tool stats, upgrade included
func tool(i: int) -> Dictionary:
	if _tools_ver != Game.upgrades_version:
		_tools_ver = Game.upgrades_version
		_tools.clear()
		var ups: Array = Game.UPGRADES[char_id]
		var base := Game.tools_for(char_id)
		for k in base.size():
			_tools.append(base[k].merged(ups[k]["set"], true) if has_up(k) else base[k])
	return _tools[i]


func has_up(i: int) -> bool:
	return Game.has_upgrade(peer_id, i)


## host: an upgrade was just picked for tool i
func on_upgrade(i: int) -> void:
	var w := tool(i)
	if w.has("mag"):
		ammo[i] = int(w["mag"])
		if i == weapon:
			reloading = 0.0
	if i == weapon:
		_gun.region_rect = Rect2(int(w["icon"]) * 20, 0, 20, 10)
	world.say_to(self, "UPGRADED: %s" % str(w["name"]), Color(1.0, 0.85, 0.4))
	_sfx("levelup", 0.0, 0.0)


## max health and speed with the team's relic bonuses (re-read when the team takes one)
func _sync_relics() -> void:
	if _relics_ver == Game.relics_version:
		return
	var first := _relics_ver < 0
	_relics_ver = Game.relics_version
	var old_max := max_hp
	max_hp = int(round(float(_data["hp"]) * Game.relic_mult("hp")))
	speed = float(_data["speed"]) * Game.relic_mult("speed")
	if not first and not puppet and not dead and max_hp > old_max:
		hp += max_hp - old_max  # the extra health comes filled


## screamer's shriek: frozen in place for `t` seconds
func daze(t: float) -> void:
	if dead:
		return
	daze_t = maxf(daze_t, t)
	_cancel_build()


## sedative dart: half speed for `t` seconds
func slow_down(t: float) -> void:
	slowed_t = maxf(slowed_t, t)


## Asylum relic: health slowly comes back (bonus = HP per second)
func _tick_regen(delta: float) -> void:
	var rate := Game.relic_mult("regen") - 1.0
	if rate > 0.0 and hp < max_hp:
		hp = minf(float(max_hp), hp + rate * delta * world.heal_mult_at(global_position))


## Bridge relic: a shield of `bonus` x max health that refills after SHIELD_REGEN s without getting hurt
const SHIELD_REGEN := 8.0


func _tick_deflector(delta: float) -> void:
	var frac := Game.relic_mult("shield") - 1.0
	if frac <= 0.0:
		return
	_calm_t += delta
	if _calm_t >= SHIELD_REGEN and shield < max_hp * frac - 0.01:
		add_shield(frac)
		_sfx("heal", -8.0, 0.0)


func add_shield(fraction: float) -> void:
	shield = maxf(shield, max_hp * fraction)  # refills, never stacks


func boost(seconds: float, mult: float) -> void:
	if boost_t <= 0.0 or mult >= boost_mult:
		boost_mult = mult
	boost_t = maxf(boost_t, seconds)


## attack speed: stim x2, boosts, the Garage relic
func _atk_mult() -> float:
	return (2.0 if stim_t > 0.0 else 1.0) * (boost_mult if boost_t > 0.0 else 1.0) * Game.relic_mult("atk")


## the person at this machine controls this player
func is_local() -> bool:
	return peer_id == Net.my_id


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
	_sfx("empty", -6.0, 0.0)


func start_reload() -> void:
	var w := current()
	if not w.has("mag") or reloading > 0.0 or ammo[weapon] >= int(w["mag"]):
		return
	reload_total = float(w["reload"])
	reloading = reload_total
	_sfx("reload", -2.0, 0.0)


## where the weapon is held, in world space (visual height included)
func hand_global() -> Vector2:
	return global_position + _gun_pivot.position


func muzzle_ground() -> Vector2:
	return global_position + aim * 12.0


func _set_cd(seconds: float) -> void:
	tool_cd[weapon] = seconds
	tool_cd_total[weapon] = seconds


## one-shot buttons (local presses, or received from a remote player)
func _handle_presses() -> void:
	for a in inp.take_presses():
		if dead or world.state != "play":
			continue
		match a:
			"next_weapon":
				_cycle(1)
			"prev_weapon":
				_cycle(-1)
			"reload":
				_use_ability()


## Reload button: only the gunner reloads early (everything else is the 4 tools)
func _use_ability() -> void:
	if str(_data["ability"]) == "reload":
		start_reload()


# ------------------------------------------------------------------ frame
## revive progress ring over a downed body (every machine)
func _process(_delta: float) -> void:
	if dead and revive_progress > 0.0:
		if not is_instance_valid(_revive_ring):
			_revive_ring = Ring.new()
			_revive_ring.radius = 12.0
			_revive_ring.color = Color(0.5, 1.0, 0.6)
			_revive_ring.manual = true
			world.glow.add_child(_revive_ring)
		_revive_ring.global_position = global_position + Vector2(0, -26)
		_revive_ring.progress = revive_progress
		_revive_ring.queue_redraw()
	elif is_instance_valid(_revive_ring):
		_revive_ring.queue_free()
		_revive_ring = null


func _physics_process(delta: float) -> void:
	_sync_relics()
	if puppet:
		_puppet_tick(delta)
		return
	if dead:
		_laser.visible = false
		return
	if is_local():
		inp.read_local(self)
	_handle_presses()
	iframes = maxf(0.0, iframes - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	for i in tool_cd.size():
		tool_cd[i] = maxf(0.0, tool_cd[i] - delta)
	_tick_stim(delta)
	_tick_deflector(delta)
	_tick_regen(delta)
	daze_t = maxf(0.0, daze_t - delta)
	slowed_t = maxf(0.0, slowed_t - delta)
	boost_t = maxf(0.0, boost_t - delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			ammo[weapon] = int(current()["mag"])

	var playing := world.state == "play"
	# --- aim
	var stick := inp.stick
	if stick.length() > 0.3:
		aim = _assist(stick.normalized())
	elif inp.using_mouse:
		var to_mouse := inp.mouse_world - (global_position + Vector2(0, -GUN_HEIGHT))
		if to_mouse.length() > 4.0:
			aim = to_mouse.normalized()

	var move := inp.move if playing and daze_t <= 0.0 else Vector2.ZERO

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

	# --- move
	if stick.length() <= 0.3 and not inp.using_mouse and move.length() > 0.2:
		aim = aim.slerp(move.normalized(), minf(1.0, delta * 10.0)).normalized()
	var mult := 1.0
	if stim_t > 0.0:
		mult *= 2.0
	if boost_t > 0.0:
		mult *= boost_mult
	if slowed_t > 0.0:
		mult *= 0.5
	if building:
		mult = 0.0
	_last_move = move
	velocity = move * speed * mult + knock
	knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
	move_and_slide()

	# --- use tool
	var firing := playing and inp.fire and daze_t <= 0.0
	if building:
		_tick_build(delta, firing, move)
	elif str(current()["kind"]) == "grenade":
		_tick_grenade(delta, firing, stick)
	elif current().get("sniper", false):
		_tick_sniper(delta, firing, stick)
	elif firing:
		_try_fire()

	_animate(delta, move)


## light aim assist for the controller: snap toward an enemy within ~8 degrees
func _assist(dir: Vector2) -> Vector2:
	var best := dir
	var best_a := deg_to_rad(8.0)
	for e: Enemy in world.enemies:
		if e.dead or e.disguised:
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
	if not w.get("utility", false):
		interval /= _atk_mult()  # stim / boosts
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
			if world.melee_kills > 0 and w.has("heal_on_kill") and hp < max_hp:  # upgraded chainsaw
				heal(int(w["heal_on_kill"]) * world.melee_kills)
				world.spawn_spark(global_position + Vector2(0, -16))
			_saw_t = 0.15
			# sparks follow the sweeping blade (every hit: 7 a second)
			world.fx_slash(global_position + Vector2(0, -8), aim.angle() + _saw_offset(),
				float(w["range"]), deg_to_rad(28.0), Color(1.0, 0.6, 0.3))
			_shake(float(w["shake"]))
			world.make_noise(global_position, float(w["noise"]))
			return
		"stim":
			_set_cd(interval)
			stim_t = float(w["duration"])
			_regen_t = float(w["regen_every"])
			world.say_to(self, "STIM — SPEED AND ATTACKS x2", Color(0.5, 1.0, 0.5))
			if w.has("invuln"):
				iframes = maxf(iframes, float(w["invuln"]))
				add_shield(float(w["shield"]))
			select_weapon(_last_attack)
		"burst":
			_set_cd(interval)
			world.melee(global_position, aim, float(w["radius"]), 360.0, float(w["dmg"]),
				float(w["knock"]), float(w["stun"]))
			_ring_fx(float(w["radius"]), 0.2, Color(1.0, 0.85, 0.4))
			_dash_t = float(w["dash_time"])
			_dash_vel = -aim * float(w["dash"])  # dash away from where you look
			iframes = maxf(iframes, _dash_t + 0.05)
			if w.has("bolts"):
				world.spawn_bolts(self, float(w["bolts"]))
		"vacuum":
			_set_cd(interval)
			var pulled := world.vacuum(global_position, float(w["radius"]), float(w["stun"]))
			world.fx_ring(global_position, float(w["radius"]), 0.35, Color(0.6, 0.85, 1.0), true, self)
			if w.has("flames"):
				world.spawn_hazard(global_position, float(w["radius"]), float(w["flames"]), 1.5, false, "flames")
			if pulled == 0:
				world.say_to(self, "NOTHING TO PULL", Color(0.6, 0.7, 0.8))
			select_weapon(_last_attack)
		"summon":
			_set_cd(interval)
			world.summon_wolves(self, w)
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
	_sfx(str(w["sfx"]), -3.0)
	_shake(float(w.get("shake", 0.0)))
	world.make_noise(global_position, float(w.get("noise", 0.0)))


func _tick_stim(delta: float) -> void:
	if stim_t <= 0.0:
		return
	stim_t -= delta
	_regen_t -= delta
	if _regen_t <= 0.0:
		_regen_t = float(Game.GREEN_TOOLS[1]["regen_every"])
		if hp < max_hp:
			hp = minf(max_hp, hp + world.heal_mult_at(global_position))
	if stim_t <= 0.0:
		world.say_to(self, "STIM WORE OFF", Color(0.6, 0.7, 0.6))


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
		var spread := float(w["spread"])
		for i in int(w["pellets"]):
			var ang := aim.angle() + deg_to_rad(randf_range(-spread, spread))
			var spd := float(w["speed"]) * randf_range(0.9, 1.1)
			world.spawn_bullet(origin, Vector2.from_angle(ang), spd, float(w["dmg"]), float(w["life"]),
				0, float(w["knock"]))
		if w.get("fire_trail", false):  # fire down the middle of the blast cone
			for k in [18.0, 36.0, 54.0]:
				var at := world.ray_end(origin, origin + aim * k)
				if at.distance_to(origin) < k - 4.0:
					break  # hit a wall
				world.spawn_hazard(at, 11.0, 3.0, 2.0, false, "fire")
		_muzzle_t = 0.07
		world.emit(["muzzle", peer_id])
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
		if _g_hold >= GRENADE_TAP and is_local():
			_show_reticle(_grenade_target(stick), float(w["radius"]))
		return
	if _g_hold <= 0.0:
		return
	var target := muzzle_ground() + aim * float(w["range"])
	if _g_hold >= GRENADE_TAP:
		target = _grenade_target(stick)
	_cancel_grenade()
	_set_cd(float(w["interval"]) / _atk_mult())
	ammo[weapon] -= 1
	var origin := muzzle_ground() if world.has_los(global_position, muzzle_ground()) else global_position
	world.spawn_grenade_at(origin, target, w)
	_sfx(str(w["sfx"]), -3.0)
	world.make_noise(global_position, float(w["noise"]))
	if ammo[weapon] <= 0:
		start_reload()


func _grenade_target(stick: Vector2) -> Vector2:
	var v: Vector2
	if inp.using_mouse:
		v = (inp.mouse_world - global_position).limit_length(GRENADE_MAX_RANGE)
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
	if is_instance_valid(_g_cross):
		_g_cross.queue_free()
	_g_cross = null


# ------------------------------------------------------------------ sniper rifle (pistol upgrade)
## Tap: a normal shot where you aim. Hold: a red crosshair appears; move it (mouse position, or
## right-stick direction with the tilt setting the distance), release to fire at it with perfect
## accuracy and +50% damage. Shares the grenade's hold timer (only one is ever equipped).
func _tick_sniper(delta: float, firing: bool, stick: Vector2) -> void:
	var w := current()
	if tool_cd[weapon] > 0.0 or reloading > 0.0:
		_cancel_grenade()
		return
	if ammo[weapon] <= 0:
		start_reload()
		return
	if firing:
		_g_hold += delta
		if _g_hold >= GRENADE_TAP and is_local():
			_show_crosshair(_sniper_target(stick))
		return
	if _g_hold <= 0.0:
		return
	var aimed := _g_hold >= GRENADE_TAP
	var target := _sniper_target(stick)
	_cancel_grenade()
	if not aimed:
		_try_fire()  # quick shot along the aim, with the rifle's small spread
		return
	_set_cd(float(w["interval"]) / _atk_mult())
	ammo[weapon] -= 1
	var origin := muzzle_ground()
	if not world.has_los(global_position, origin):
		origin = global_position
	var dir := (target - origin).normalized() if target.distance_to(origin) > 2.0 else aim
	world.spawn_bullet(origin, dir, float(w["speed"]), float(w["dmg"]) * AIMED_BONUS, float(w["life"]),
		0, float(w["knock"]))
	_muzzle_t = 0.07
	world.emit(["muzzle", peer_id])
	knock -= dir * float(w["shake"]) * 8.0
	_sfx(str(w["sfx"]), -3.0)
	_shake(float(w["shake"]))
	world.make_noise(global_position, float(w["noise"]))
	if ammo[weapon] <= 0:
		start_reload()


func _sniper_target(stick: Vector2) -> Vector2:
	var v: Vector2
	if inp.using_mouse:
		v = (inp.mouse_world - global_position).limit_length(SNIPER_MAX_RANGE)
	else:
		var tilt := clampf((stick.length() - 0.3) / 0.7, 0.0, 1.0)
		v = aim * lerpf(60.0, SNIPER_MAX_RANGE, tilt)
	return world.ray_end(global_position, global_position + v)


func _show_crosshair(pos: Vector2) -> void:
	if not is_instance_valid(_g_cross):
		_g_cross = Crosshair.new()
		world.glow.add_child(_g_cross)
	_g_cross.global_position = pos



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
	if has_up(2):
		boost(float(tool(2)["haste"]) + 0.3, 2.0)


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
		_sfx("channel", -6.0, 0.0)
	_build_ring.visible = true
	_build_ring.progress = build_progress
	_build_ring.queue_redraw()
	if self == world.player:
		world.hud.prompt = "CHANNELLING %s…" % str(w["name"])
	if build_progress >= 1.0:
		var pos := _build_pos
		_cancel_build()
		_set_cd(float(w["interval"]))
		world.place_structure(w, pos)
		_sfx(str(w["sfx"]), -2.0)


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
	world.fx_slash(global_position + Vector2(0, -8), aim.angle(), reach, deg_to_rad(arc_deg), color)


func _ring_fx(radius: float, duration: float, color: Color) -> void:
	world.fx_ring(global_position, radius, duration, color, false, self)


# ------------------------------------------------------------------ health
func hurt(amount: float, from_dir: Vector2) -> void:
	if dead or iframes > 0.0 or world.state != "play":
		return
	_cancel_build()
	_calm_t = 0.0
	amount *= maxf(0.2, 2.0 - Game.relic_mult("armor"))  # relic "armor" bonus (none in the game right now)
	if shield > 0.0:
		var absorbed := minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if amount <= 0.0:
			iframes = 0.5
			hurt_flash = 0.12
			_sfx("clank", -2.0)
			return
	hp -= amount
	iframes = 0.8
	hurt_flash = 0.35
	knock += from_dir * 140.0
	_sfx("hurt", 0.0)
	_shake(5.0)
	world.spawn_blood(global_position, from_dir, 6)
	if hp <= 0.0:
		hp = 0.0
		_die()


## med packs restore 40% of max health
func heal_amount() -> int:
	return maxi(1, int(ceil(max_hp * 0.4)))


func heal(amount: int) -> void:
	hp = minf(max_hp, hp + amount * world.heal_mult_at(global_position))  # Famine halves it


func _die() -> void:
	dead = true
	_die_visual()
	if not Net.online:
		world.spawn_gibs(global_position, 6)  # online you're only down: the gibs come if nobody revives you
	world.on_player_dead(self)


## host: a teammate got me back up
func revive(hp_frac: float) -> void:
	hp = maxf(1.0, max_hp * hp_frac)
	shield = 0.0
	iframes = 1.5
	revive_progress = 0.0
	_revive_visual()
	_sfx("heal", 0.0, 0.0)


func _revive_visual() -> void:
	dead = false
	_sprite.rotation = 0.0
	_sprite.offset = Vector2(0, -14)
	_gun_pivot.visible = true
	_cone.energy = 1.25


## host: nobody revived me in time
func bleed_out() -> void:
	revive_progress = 0.0
	world.spawn_gibs(global_position, 6)
	world.spawn_blood(global_position, Vector2.ZERO, 12, false)


func _die_visual() -> void:
	dead = true
	_cancel_grenade()
	if self == world.player:
		Sfx.set_loop("chainsaw", false)
	_cancel_build()
	_end_pull()
	velocity = Vector2.ZERO
	_sprite.rotation = PI / 2.0
	_sprite.offset = Vector2(0, -6)
	_gun_pivot.visible = false
	_cone.energy = 0.3


## visuals living in the shared glow layer go with the player
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in [_laser, _muzzle, _rope, _build_ring, _g_reticle, _g_cross, _revive_ring]:
			if is_instance_valid(n):
				n.queue_free()


# ------------------------------------------------------------------ network
## a player's own sound (full volume for that player, positional for the others)
func _sfx(sound: String, vol: float = 0.0, pitch: float = 0.08) -> void:
	world.sfx_from(self, sound, vol, pitch)


## screen shake for whoever is this player
func _shake(amount: float) -> void:
	if self == world.player:
		world.add_shake(amount)
	world.emit(["shake_p", peer_id, amount])


func flash_muzzle() -> void:
	_muzzle_t = 0.07


## names above teammates' heads (multiplayer only)
func _name_tag() -> void:
	if not Net.online or is_local():
		return
	var tag := Label.new()
	tag.text = Net.name_of(peer_id)
	tag.add_theme_font_size_override("font_size", 8)
	tag.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 3)
	tag.position = Vector2(-30, -42)
	tag.size = Vector2(60, 10)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tag)


## host -> clients: everything needed to draw this player and fill its owner's HUD
func net_state() -> Dictionary:
	var hook_pos = null
	if pulling and is_instance_valid(_hook):
		hook_pos = _hook.ground
	return {"id": peer_id, "c": char_id, "x": position.x, "y": position.y, "a": aim, "mv": _last_move,
		"w": weapon, "hp": hp, "dd": dead, "st": stim_t, "if": iframes,
		"sw": _saw_t, "bd": building, "bp": build_progress, "bx": _build_pos, "am": ammo,
		"rl": reloading, "rlt": reload_total, "cd": tool_cd, "cdt": tool_cd_total,
		"hk": hook_pos, "hf": hurt_flash,
		"sh": shield, "bt": boost_t, "rv": revive_progress}


func apply_net_state(d: Dictionary) -> void:
	_net_pos = Vector2(float(d["x"]), float(d["y"]))
	if not _has_net or position.distance_to(_net_pos) > 64.0:
		position = _net_pos  # first snapshot, or a teleport (mirror, subway)
	_has_net = true
	aim = d["a"]
	_net_move = d["mv"]
	if int(d["w"]) != weapon and int(d["w"]) < Game.level:
		weapon = int(d["w"])
		_gun.region_rect = Rect2(int(current()["icon"]) * 20, 0, 20, 10)
	hp = float(d["hp"])
	stim_t = float(d["st"])
	iframes = float(d["if"])
	_saw_t = float(d["sw"])
	building = bool(d["bd"])
	build_progress = float(d["bp"])
	_net_build_pos = d["bx"]
	var am: Array = d["am"]
	for i in mini(am.size(), ammo.size()):
		ammo[i] = int(am[i])
	reloading = float(d["rl"])
	reload_total = float(d["rlt"])
	var cd: Array = d["cd"]
	var cdt: Array = d["cdt"]
	for i in mini(cd.size(), tool_cd.size()):
		tool_cd[i] = float(cd[i])
		tool_cd_total[i] = float(cdt[i])
	hurt_flash = float(d["hf"])
	shield = float(d["sh"])
	boost_t = float(d["bt"])
	_net_hook = d["hk"]
	revive_progress = float(d.get("rv", 0.0))
	if bool(d["dd"]) and not dead:
		_die_visual()
	elif not bool(d["dd"]) and dead:
		_revive_visual()


## client: follow the host's copy smoothly and redraw from the synced state
func _puppet_tick(delta: float) -> void:
	position = position.lerp(_net_pos, minf(1.0, delta * 15.0))
	if dead:
		_laser.visible = false
		_rope.visible = false
		return
	_rope.visible = _net_hook != null
	if _rope.visible:
		_rope.points = PackedVector2Array([hand_global() + aim * 10.0, (_net_hook as Vector2) + Vector2(0, -11)])
	# channelling ring for the occultist
	if building:
		if not is_instance_valid(_build_ring):
			_build_ring = Ring.new()
			_build_ring.radius = 10.0
			_build_ring.color = Color(0.8, 0.55, 1.0)
			_build_ring.manual = true
			world.glow.add_child(_build_ring)
		_build_ring.global_position = _net_build_pos + Vector2(0, -6)
		_build_ring.progress = build_progress
		_build_ring.queue_redraw()
	elif is_instance_valid(_build_ring):
		_build_ring.queue_free()
	# my own grenade reticle / sniper crosshair is drawn locally (my input never leaves this machine for that)
	var sniper: bool = current().get("sniper", false)
	if is_local() and (str(current()["kind"]) == "grenade" or sniper):
		if inp.fire and tool_cd[weapon] <= 0.0 and reloading <= 0.0:
			_g_hold += delta
			if _g_hold >= GRENADE_TAP:
				if sniper:
					_show_crosshair(_sniper_target(inp.stick))
				else:
					_show_reticle(_grenade_target(inp.stick), float(current()["radius"]))
		else:
			_cancel_grenade()
	_animate(delta, _net_move)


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
		var rate := 16.0 if stim_t > 0.0 or boost_t > 0.0 else 10.0
		_anim_t += delta * rate
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 3.0 / rate
			if world.is_displayed():  # footsteps are made locally on every machine
				if self == world.player:
					Sfx.play("step", -10.0, 0.2)
				else:
					Sfx.play_at("step", global_position, -10.0, 0.2)
	else:
		_anim_t = 0.0
	_sprite.frame = row * 4 + (int(_anim_t) % 4 if moving else 0)
	_sprite.flip_h = flip
	# blink while invulnerable, green tint while stimmed
	_sprite.visible = iframes <= 0.0 or int(iframes * 20.0) % 2 == 0
	_sprite.modulate = Color(0.8, 1.4, 0.8) if stim_t > 0.0 \
		else (Color(1.35, 1.2, 0.7) if boost_t > 0.0 else Color.WHITE)

	# chainsaw: the blade sweeps left-right in front while it runs (engine loop while held)
	if self == world.player and world.is_displayed():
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
		var reach := 230.0 if kind == "hook" else 180.0
		var end := world.ray_end(global_position, global_position + aim * reach) + vis_off
		_laser.points = PackedVector2Array([start, end])
		_laser.default_color = Color(0.3, 0.8, 1.0, 0.3) if kind == "hook" \
			else Color(1.0, 0.15, 0.1, 0.25)
	_muzzle_t -= delta
	_muzzle.visible = _muzzle_t > 0.0
	if _muzzle.visible:
		_muzzle.global_position = start
		_muzzle.rotation = a
		_muzzle.frame = clampi(2 - int(_muzzle_t / 0.025), 0, 2)


## the sniper's red crosshair (drawn unlit, so it shows in the dark)
class Crosshair:
	extends Node2D

	func _draw() -> void:
		var c := Color(1.0, 0.15, 0.1)
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 24, c, 1.0)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(d * 4.0, d * 11.0, c, 1.0)
		draw_circle(Vector2.ZERO, 0.8, c)
