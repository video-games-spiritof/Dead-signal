class_name Actor
extends Node3D
## A monster (or one of White's creations) on screen: follows its node, turns, walks, and takes the pose
## its Pose shows (Models.POSES). It only uses what the network sends (place, pose, tint), so friends
## see the same as the host.

const TALL := ["boss", "ravener", "foreman", "queen", "conquest", "war", "famine", "pale_rider", "prisoner", "lich", "doctor", "banshee", "death"]
const TALL_LAYER := 2

var view: View3D
var node: Node2D
var kind := ""
var model := ""
var move := "walk"
var aims := false
var body: Node3D
var parts: Dictionary = {}
var meshes: Array = []
var _skin: Welded  ## all of them in one (null: drawn one by one)
var shown := true
var leap := 0.0  ## coming out of a vent: 1 = in the wall, 0 = on the floor
var vel := Vector2.ZERO  ## tiles a second, smoothed
var _last := Vector2.ZERO
var _yaw := 0.0
var _ph := randf() * TAU
var _t := randf() * 10.0
var _see_t := 0.0
var _look := ""
var _tint := Color.WHITE
var _posed: Array = []  ## [part, its rest angles, its present pose angles, part name]
var _poses: Dictionary = {}
var _own: BansheeMoves  ## the Banshee has motions of her own
var _shroud: Shroud  ## the Death's robe swings
var _horse: Horse  ## a rider's horse, on its own bones
var _faced := 0.0  ## where it looked at the last picture
var _maul: Maul  ## dogs and wolves: how they bite


func setup(v: View3D, n: Node2D, k: String) -> void:
	view = v
	node = n
	kind = k
	model = Models.model_of(k)
	var info: Dictionary = Models.KINDS.get(model, {"move": "still"})
	move = info["move"]
	aims = info.get("aim", false)
	body = _make()
	add_child(body)
	for p in body.find_children("*", "", true, false):
		parts[String(p.name)] = p
	meshes = body.find_children("*", "MeshInstance3D", true, false)
	if model in TALL:
		for m: MeshInstance3D in meshes:
			m.layers = 1 | TALL_LAYER
	_poses = Models.POSES.get(model, {})
	var names := {}
	for f in _poses:
		for q in _poses[f]:
			names[q] = true
	for q in names:
		if parts.has(q):
			_posed.append([parts[q], (_poses.get("rest", {}) as Dictionary).get(q, Vector3.ZERO), Vector3.ZERO, q])
	if model not in TALL and meshes.size() > 2:
		_skin = Welded.new()
		_skin.setup(body, meshes)
		_weld(true)
	if model in ["dog", "mutant", "wolf", "rogue_wolf", "ravener"]:
		_maul = Maul.new(self)
	if model == "banshee":
		_own = BansheeMoves.new(self)
	elif model == "death":
		_shroud = Shroud.new(self)
	elif parts.has("bones"):
		_horse = Horse.new(self)
	_last = n.global_position
	position = Fx3D.flat(_last)
	_yaw = randf() * TAU if model != "mimic" else 0.0


func _make() -> Node3D:
	match kind:
		"turret":
			return Models.turret(false)
		"mine":
			return Models.mine(false)
		"mirror":
			return Models.mirror()
	return Models.make(kind)


func pose() -> Pose:
	return node.get("sprite") if node is Enemy else node.get("pose")


func tick(delta: float) -> void:
	_t += delta
	var at := node.global_position
	var step := at - _last
	_last = at
	if step.length() > 48.0:  # a teleport
		position = Fx3D.flat(at)
		step = Vector2.ZERO
	vel = vel.lerp(step / 16.0 / maxf(delta, .001), minf(1.0, delta * 12.0))
	var y := position.y
	position = position.lerp(Fx3D.flat(at), 1.0 - exp(-delta * 40.0))
	position.y = y
	_see_t -= delta
	if _see_t <= 0.0:
		_see_t = randf_range(.1, .16)
		shown = view.shows(at, 1.2 if model in TALL else .6)
	visible = shown
	if not shown:
		return
	var p := pose()
	var f := p.frame if p else 0
	_turn(delta, f)
	_dress(p)
	_animate(delta, f)
	if _shroud:
		_shroud.tick(delta)
	if _skin and _skin.visible:
		_skin.follow()


## drawn as one mesh, or part by part (a ghost: its parts hide each other the right way)
func _weld(on: bool) -> void:
	_skin.visible = on
	for m: MeshInstance3D in meshes:
		m.layers = 0 if on else 1
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _turn(delta: float, f: int) -> void:
	var speed := vel.length()
	var to := Vector2.ZERO
	var them := view.nearest_foe(self)
	if model == "mimic" and f <= 1:
		_yaw = 0.0
		body.rotation.y = 0.0
		return
	if model == "queen" and f in [11, 12]:  # eating
		them = Vector2.INF
		for e in view.world.enemies:
			if e is Spitter and (them == Vector2.INF or e.global_position.distance_to(_last) < them.distance_to(_last)):
				them = e.global_position
		speed = 0.0
	elif model == "queen" and f in [6, 7]:  # she's at one of her cocoons, not at you
		them = Vector2.INF
		for c in view.world.cocoons:
			var there := c.global_position
			if them == Vector2.INF or there.distance_to(_last) < them.distance_to(_last):
				them = there
		speed = 0.0
	if (speed > 5.5 and model != "banshee") or (speed > .4 and not aims and f < 4):
		to = vel
	elif them != Vector2.INF and (aims or f >= 4) and them.distance_to(_last) < 280.0:
		to = them - _last
	elif speed > .4:
		to = vel
	if to.length() > .05:
		_yaw = lerp_angle(_yaw, atan2(to.x, to.y), 1.0 - exp(-delta * (5.0 if model in TALL else 10.0)))
	body.rotation.y = _yaw


## tint and see-through, from the pose
func _dress(p: Pose) -> void:
	var c := p.modulate if p else Color.WHITE
	var a := c.a * node.modulate.a * (p.self_modulate.a if p else 1.0)
	var look := "flash" if c.r > 2.0 else ("ghost" if a < .9 or model == "wraith" else ("gilded" if Enemy.is_tamed(c) else ("aglow" if model == "baby" else "")))
	body.visible = a > .12
	c = Color(c.r, c.g, c.b) if look not in ["flash", "gilded"] and model != "mutant" else Color.WHITE
	if look != _look or not c.is_equal_approx(_tint):
		_look = look
		_tint = c
		if _skin and _skin.visible != (look != "ghost"):
			_weld(look != "ghost")
		if _own:
			_own.dress(look, c)
			return
		Bake.dress([_skin] if _skin and _skin.visible else meshes, look, c)
		if _shroud:
			_shroud.dress(look, c)


var _rear := 0.0


func look_tamed() -> bool:
	return _look == "gilded"


func _animate(delta: float, f: int) -> void:
	if _own:
		position.y = _height()
		_own.tick(delta, f)
		return
	var speed := vel.length()
	var go := clampf(speed / 1.2, 0.0, 1.0)
	var stance: Dictionary = _poses.get(f, {})
	var quick := 1.0 - exp(-delta * 14.0)
	for q in _posed:
		q[2] = (q[2] as Vector3).lerp(stance.get(q[3], Vector3.ZERO), quick)
		(q[0] as Node3D).rotation = (q[1] as Vector3) + (q[2] as Vector3)
	var top := parts.get("top") as Node3D
	if top and move in ["walk", "float"] and not _is_posed("top"):  # what follows adds to it
		top.rotation = Vector3.ZERO
	position.y = _height()
	if model == "queen":
		position.y = _climb(delta, f)
	elif model == "death" and f == Reaper.GONE:
		body.visible = false  # in its smoke
	if leap <= 0.0 and node is Enemy and (_rear > .01 or look_tamed()):  # Gold's: those with no blow of their own rear up, then drop on it
		_rear = lerpf(_rear, 1.0 if f >= 4 and look_tamed() and move == "run" else 0.0, 1.0 - exp(-delta * 16.0))
		body.rotation.x = -.55 * _rear
		position.y += .22 * _rear
	match move:
		"walk":
			_ph += delta * (3.0 + speed * 2.4) * go
			var s := sin(_ph) * .6 * go
			_add("leg_l", s)
			_add("leg_r", -s)
			_add("arm_l", -s * .35)
			_add("arm_r", s * (-.35 if model == "skeleton" else .25))  # an archer's hands stay on his bow
			_add("shin_l", maxf(0.0, -cos(_ph)) * .9 * go)  # the knee bends as the leg comes forward
			_add("shin_r", maxf(0.0, cos(_ph)) * .9 * go)
			if top:
				top.rotation.z += sin(_ph) * .06 * go
		"run":
			_ph += delta * (5.0 + speed * 1.9) * go
			var fast := speed > 6.5
			var amp := (.85 if fast else .5) * go
			if leap > 0.0:
				amp = 1.1
				_ph = 1.2
			for leg in [["leg_fl", 0.0], ["leg_fr", .7 if fast else PI], ["leg_bl", PI], ["leg_br", PI + .7 if fast else 0.0], ["leg_ml", PI / 2], ["leg_mr", -PI / 2], ["leg_nl", -PI / 2], ["leg_nr", PI / 2]]:
				_set_x(leg[0], sin(_ph + float(leg[1])) * amp)
			if top and model != "mimic":
				top.position.y = _home("top") + absf(sin(_ph)) * .06 * go
			_set_x("jaw", .5 if speed > 8.0 or leap > 0.0 else .12 + .08 * sin(_t * 5.0))
			if model == "ravener":
				_set_x("jaw", [.15, .75, .1, .1][mini(f, 7) - 4] if f >= 4 else .3 + .12 * sin(_t * 6.0))
				if f == 4:  # low on its legs, ready to spring
					top.position.y = _home("top") - .16
				elif f == 5:
					_ph = 1.2
			if parts.has("tail"):
				(parts["tail"] as Node3D).rotation.y = sin(_t * 6.0) * .3
		"float":
			if top:
				top.position.y = _home("top") + sin(_t * 2.4) * .07
				top.rotation.x += clampf(speed * .05, 0, .3)
				top.rotation.z += sin(_t * 1.7) * .04
		"ride" when _horse != null:
			var turn := wrapf(_yaw - _faced, -PI, PI) / maxf(delta, .001)
			_faced = _yaw
			_horse.tick(delta, speed, clampf(turn, -6.0, 6.0), clampf(-(parts["horse"] as Node3D).rotation.x / .5, 0, 1))
		"ride":
			_ph += delta * (4.0 + speed * 1.3) * go
			var gallop := speed > 5.0
			var amp := (.8 if gallop else .45) * go
			var rear := clampf(-(parts["horse"] as Node3D).rotation.x / .5, 0, 1)
			_set_x("leg_fl", lerpf(sin(_ph) * amp, -1.3 + .25 * sin(_t * 9.0), rear))
			_set_x("leg_fr", lerpf(sin(_ph + (.6 if gallop else PI)) * amp, -1.0 + .25 * sin(_t * 9.0 + 2.0), rear))
			_set_x("leg_bl", sin(_ph + PI) * amp)
			_set_x("leg_br", sin(_ph + (PI + .6 if gallop else 0.0)) * amp)
			(parts["horse"] as Node3D).position.y = _home("horse") + absf(sin(_ph)) * .1 * go
			(parts["tail"] as Node3D).rotation = Vector3(-.4 * go, 0, sin(_t * 2.5) * .15)
	if _maul:
		if node is Wolf:
			var wf := node as Wolf
			_maul.flesh = not (is_instance_valid(wf.foe) and wf.foe.mech)
		if model != "ravener":
			_maul.tick(delta, f)
		elif f == 7 or _maul.busy():  # his crouch and his pounce are his own
			_maul.tick(delta, Maul.BITE if f == 7 else 0)
	_special(delta, f, go, top)


## out of a vent, or War's leap
func _height() -> float:
	if leap > 0.0:
		leap = maxf(0.0, leap - get_process_delta_time() / .5)
		var k := 1.0 - leap
		body.rotation.x = lerpf(-.35, .3, k) if leap > 0.0 else 0.0
		return lerpf(.5, 0.0, k * k) + sin(k * PI) * .35
	if model in ["war", "ravener"] and node is Enemy:
		return maxf(0.0, (node as Enemy).sprite_offset.y - pose().offset.y) / 16.0
	if move == "float":  # off the ground, however low they bob and lean
		return .85 if model == "banshee" else .22
	return 0.0


var _up := 0.0
var _over := 0.0


## the Brood Queen goes up to the ceiling (8), waits there, out of sight (9; 13: she has chosen where), and comes down on you (10). What she'll
## crush shows on the floor, for everyone
func _climb(delta: float, f: int) -> float:
	match f:
		8:
			_up = minf(CEILING, _up + delta * (4.0 + _up * 5.0))
		9, 13:
			_up = CEILING
		_:
			_up = maxf(0.0, _up - delta * CEILING / Queen.FALL_TIME)
	_over = move_toward(_over, 1.0 if f in [9, 10, 13] else 0.0, delta * 3.0)
	if _up >= CEILING:
		body.visible = false
	if _over > 0.0 and f in [9, 10, 13]:
		var falls := f != 9  # she has chosen where
		var c := Color(1.0, .22, .12) if falls else Color(.75, 1.0, .35)
		view.fx.disc(_last, Queen.DROP_RADIUS * _over, Color(c.darkened(.75), .55))
		view.fx.arc(_last, Queen.DROP_RADIUS * _over, 0.0, TAU, 2.5, Color(c, .9))
		for i in 8:  # her legs
			var a := TAU * (i + .5) / 8
			view.fx.arc(_last, Queen.DROP_RADIUS * _over * .82, a - .10, a + .10, 13.0, Color(c, .45))
	return _up


const CEILING := 9.0

var _homes: Dictionary = {}


func _home(part: String) -> float:
	if not _homes.has(part):
		_homes[part] = (parts[part] as Node3D).position.y
	return _homes[part]


func _add(part: String, x: float) -> void:
	if parts.has(part):
		var n := parts[part] as Node3D
		n.rotation.x = x + (n.rotation.x if _is_posed(part) else 0.0)


func _set_x(part: String, x: float) -> void:
	if parts.has(part):
		(parts[part] as Node3D).rotation.x = x


func _is_posed(part: String) -> bool:
	for q in _posed:
		if q[3] == part:
			return true
	return false


func _show(part: String, on: bool) -> void:
	(parts[part] as Node3D).visible = on


## what's particular to one monster
func _special(delta: float, f: int, go: float, top: Node3D) -> void:
	match model:
		"boss":
			var maw := parts["maw"] as Node3D
			maw.scale.x = lerpf(maw.scale.x, 4.0 if f == 4 else 1.0, minf(1.0, delta * 3.0))
			var swell := 1.0 + (.09 * (maw.scale.x - 1.0) / 3.0) + sin(_t * 2.4) * .012
			top.scale = Vector3(swell, 1.0 + sin(_t * 2.4) * .02, swell)
			top.position.y = lerpf(top.position.y, _home("top") + (.8 if f == 5 else absf(sin(_ph)) * .08 * go), minf(1.0, delta * 9.0))
		"prisoner":
			_show("cleaver", f < 6)
		"doctor":  # the bell comes out, and his pick goes away meanwhile
			_show("bell", f == 6)
			_show("pick", f != 6)
			if f == 6:
				(parts["arm_r"] as Node3D).rotation.z += sin(_t * 19.0) * .30
				(parts["bell"] as Node3D).rotation.z = sin(_t * 19.0 - .9) * .55
		"robot":
			(parts["eye"] as Node3D).scale = Vector3(1, 2.2 if f >= 4 else 1.0, 1)
		"drone":
			top.position.y = _home("top") + sin(_t * 5.0) * .08
			(parts["rotor_l"] as Node3D).rotation.y = _t * 40.0
			(parts["rotor_r"] as Node3D).rotation.y = -_t * 40.0
			top.rotation.x += clampf(vel.length() * .03, 0, .35)
		"foreman":
			(parts["barrels"] as Node3D).rotation.z += delta * (22.0 if f == 4 else 1.0)
		"mimic":
			for i in 6:
				_show(["leg_fl", "leg_ml", "leg_bl", "leg_fr", "leg_mr", "leg_br"][i], f >= 2)
			_show("mouth", f >= 1)
			top.position.y = lerpf(top.position.y, .32 + absf(sin(_ph)) * .1 * go if f >= 2 else 0.0, minf(1.0, delta * 12.0))
			if f >= 2:
				(parts["lid"] as Node3D).rotation.x -= .35 + .3 * sin(_t * 12.0)
		"screamer":
			if f == 4:
				(parts["head"] as Node3D).rotation.z = sin(_t * 40.0) * .06
		"patient":
			body.position.x = randf_range(-.04, .04) if f == 4 else 0.0
		"skeleton":
			_show("drawn", f != 5)
			_show("loose", f == 5)
			_show("hips", f != 6)
			_show("top", f != 6)
			_show("pile", f == 6)
		"lich":
			_show("top", f != 5)
			(parts["halo"] as Node3D).rotation.z = sin(_t * .8) * .25
			_show("blink", f == 5)
			(parts["blink"] as Node3D).rotation.y += delta * 6.0
		"death":
			top.position.y = lerpf(_home("top"), -.15, 1.0) if f == 6 else top.position.y
		"rogue_turret":
			var a: float = node.get("gun_a")
			if (node as Enemy).puppet:
				var them := view.nearest_foe(self)
				a = (them - _last).angle() if them != Vector2.INF else a
			body.rotation.y = 0.0
			top.rotation.y = lerp_angle(top.rotation.y, PI / 2 - a, minf(1.0, delta * 10.0))
		"turret":
			var d: Vector2 = node.get("_aim")
			body.rotation.y = 0.0
			top.rotation.y = atan2(d.x, d.y)
			if float(node.get("_muzzle")) > 0.0:
				view.fx.puff(top.global_position + top.global_basis.z * .75, .12, Color(1, .85, .4, .9))
		"mine", "rogue_mine":
			body.rotation.y = 0.0
			_show("eye", f == 1)
			if kind == "mine":
				position.y = -.16 if node.get("buried") else (absf(sin(_t * 18.0)) * .1 if node.get("emerged") else 0.0)
		"mirror":
			body.rotation.y = 0.0
			(parts["glass"] as Node3D).scale = Vector3.ONE * (1.0 + .03 * sin(_t * 3.0))
