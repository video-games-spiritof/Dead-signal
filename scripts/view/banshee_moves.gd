class_name BansheeMoves
extends RefCounted
## How the Banshee moves, for the eye only: every joint is a spring that chases the pose of the moment, so she
## overshoots, trails and settles instead of switching poses. Her robe and her hair follow two little chains of
## points that hang, swing and stream behind her; the shader (Bake.VEIL) bends the meshes along them, and bends
## her elbows, wrists, fingers and jaw. It only uses what Actor has (place, facing, pose): nothing more is sent.

const ROBE := 1.0  ## how long the robe hangs below her hips, before her size
const HAIR := .66  ## and her hair, below her eyes
const STEP := 1.0 / 60.0
const LOOKS := {"flash": "veil_flash", "gilded": "veil_gilded"}
const PIECES := ["body", "head", "arm_l", "arm_r"]


## points hung under a joint. `at` is where each one is, in the world
class Chain:
	var at: Array[Vector3] = []
	var was: Array[Vector3] = []
	var link := .3
	var heavy := 9.0  ## how fast it falls back
	var loose := .935  ## how long it keeps swinging (1: for ever)
	var reach: Array[float] = [.50, .78, 1.0]  ## how far from straight down each link can go (radians)

	func hang(top: Vector3) -> void:
		at.clear()
		for i in 4:
			at.append(top + Vector3.DOWN * link * i)
		was = at.duplicate()

	func step(top: Vector3, wind: Vector3) -> void:
		at[0] = top
		for i in range(1, 4):
			var v := (at[i] - was[i]) * loose
			was[i] = at[i]
			at[i] += v.limit_length(.5) + (Vector3.DOWN * heavy + wind * (i / 3.0)) * STEP * STEP
		for k in 3:
			for i in range(1, 4):
				var d := (at[i] - at[i - 1]).normalized()
				if d.y > -cos(reach[i - 1]):  # cloth and hair stream behind, they don't fly over her
					var flat := Vector3(d.x, 0, d.z).normalized()
					d = flat * sin(reach[i - 1]) + Vector3.DOWN * cos(reach[i - 1])
				at[i] = at[i - 1] + d * link


var on: Actor
var robe := Chain.new()
var hair := Chain.new()
var _mats: Array[ShaderMaterial] = []
var _meta: Dictionary = {}
var _x: Dictionary = {}  ## joint -> where its spring is
var _v: Dictionary = {}  ## joint -> how fast it goes
var _t := randf() * 20.0
var _acc := 0.0
var _f := 0
var _in := 0.0  ## time since this pose began
var _tic := 3.0  ## until her head's next jerk
var _tic_to := Vector3.ZERO


func _init(a: Actor) -> void:
	on = a
	robe.link = ROBE * a.body.scale.x / 3.0
	hair.link = HAIR * a.body.scale.x / 3.0
	hair.heavy = 13.0
	hair.loose = .92
	hair.reach = [.42, .68, .92]
	for k: String in ["elbow_l", "elbow_r", "wrist_l", "wrist_r", "knuckle_l", "knuckle_r", "mouth", "mouth_w", "jaw"]:
		_meta[k] = a.body.get_meta(k)
	for m: MeshInstance3D in a.meshes:
		m.extra_cull_margin = 2.0
	dress("", Color.WHITE)


## her materials: one per piece, as each bends its own way
func dress(look: String, tint: Color) -> void:
	_mats.clear()
	for i in PIECES.size():
		var m := on.parts[PIECES[i]] as MeshInstance3D
		var mat := Bake.veil(LOOKS.get(look, "veil"), i)
		mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		if i == 1:
			for k in ["mouth", "mouth_w", "jaw"]:
				mat.set_shader_parameter(k, _meta[k])
		elif i > 1:
			for k in ["elbow", "wrist", "knuckle"]:
				mat.set_shader_parameter(k, _meta[k + ("_l" if i == 2 else "_r")])
			mat.set_shader_parameter("side_", 1.0 if i == 2 else -1.0)
		for s in m.mesh.get_surface_count():
			if (m.mesh as ArrayMesh).surface_get_name(s) == "beast":
				m.set_surface_override_material(s, mat)
		_mats.append(mat)


## a joint goes to `to`: `hard` is how fast, `soft` how little it overshoots (1: not at all)
func _spring(joint: String, to: Variant, hard: float, soft: float, delta: float) -> Variant:
	if not _x.has(joint):
		_x[joint] = to
		_v[joint] = to * 0.0
	var h := minf(delta, .05) / 3.0
	for i in 3:
		_v[joint] += ((to - _x[joint]) * hard * hard - _v[joint] * 2.0 * soft * hard) * h
		_x[joint] += _v[joint] * h
	return _x[joint]


func tick(delta: float, f: int) -> void:
	_t += delta
	_in += delta
	if f < 4 and _f < 4:
		_f = f
	elif f != _f:
		_f = f
		_in = 0.0
	var yaw := on.body.rotation.y
	var go := Vector2(on.vel.dot(Vector2(cos(yaw), -sin(yaw))), on.vel.dot(Vector2(sin(yaw), cos(yaw))))  # to her left, ahead (tiles/s)
	_pose(delta, f, go)
	_hang(delta)
	_bend()


## where every joint wants to be
func _pose(delta: float, f: int, go: Vector2) -> void:
	var sway := sin(_t * 1.1)
	var slow := sin(_t * .63 + 1.0)
	# floating: she leans where she goes, her arms trail, her fingers stir
	var top := Vector3(clampf(go.y * .05, -.16, .22) + .02 * sway, .05 * slow, clampf(-go.x * .05, -.2, .2) + .03 * slow)
	var head := Vector3(.05 + .04 * slow, .10 * sin(_t * .41), .07 * sin(_t * .52 + 2.0))
	var al := Vector3(clampf(go.y * .06, -.2, .3) + .05 * sway, 0, .05 + .03 * slow - clampf(go.x * .05, -.25, .25))
	var ar := Vector3(clampf(go.y * .06, -.2, .3) - .05 * slow, 0, -.05 - .03 * sway - clampf(go.x * .05, -.25, .25))
	var bend := Vector2(.20 + .07 * slow, .24 - .07 * sway)  # elbows: left, right
	var wrist := Vector2(.02 + .08 * sway, -.05 + .08 * slow)
	var curl := Vector2(-.06 + .12 * sin(_t * .9), -.03 + .12 * sin(_t * .77 + 2.0))
	var open := .06 + .04 * sway
	var hard := 6.0
	var soft := .75
	var shake := 0.0
	match f:
		4:  # the scream: she gathers herself, then throws everything open
			if _in < .13:
				top = Vector3(.26, 0, 0)
				head = Vector3(.45, 0, 0)
				al = Vector3(-.75, 0, -.12)
				ar = Vector3(-.75, 0, .12)
				bend = Vector2(1.7, 1.7)
				curl = Vector2(1.0, 1.0)
				hard = 24.0
			else:
				top = Vector3(-.17, 0, 0)
				head = Vector3(-.42, 0, 0)
				al = Vector3(-.35, 0, 2.35)
				ar = Vector3(-.35, 0, -2.35)
				bend = Vector2(.42, .42)
				wrist = Vector2(-.45, -.45)
				curl = Vector2(-.18, -.18)
				open = .62
				hard = 15.0
				soft = .5
				shake = .035
		7:  # winding up: the hand comes up between her and you, the shoulder goes back
			top += Vector3(-.05, -.32, 0)
			head += Vector3(.10, .28, .12)
			ar = Vector3(-.95, -.1, -.22)
			al = Vector3(.12, 0, .22)
			bend = Vector2(.45, 1.35)
			wrist.y = -.55
			curl.y = .85
			open = .15
			hard = 11.0
		5:  # thrown: the arm shoots out, fingers spread
			top += Vector3(.14, .30, 0)
			head += Vector3(-.08, -.24, 0)
			ar = Vector3(-1.5, .10, 0)
			al = Vector3(.35, 0, .28)
			bend = Vector2(.5, .06)
			wrist.y = -.75
			curl.y = -.16
			open = .3
			hard = 26.0
			soft = .55
		6:  # dashing: thrown sideways, everything trails but her eyes
			var way := signf(go.x)
			top = Vector3(.10, 0, -.36 * way)
			head = Vector3(.05, 0, .30 * way)
			al = Vector3(.25, 0, -.75 * way if way < 0 else -.10)
			ar = Vector3(.25, 0, -.75 * way if way > 0 else .10)
			bend = Vector2(.55, .55)
			wrist = Vector2(.35, .35)
			curl = Vector2(.1, .1)
			hard = 22.0
	# now and then, her head jerks to one side, holds, and drifts back
	_tic -= delta
	if _tic < -.45:
		_tic = randf_range(2.2, 6.0)
	elif _tic < 0.0 and f < 4:
		if _tic + delta >= 0.0:
			_tic_to = Vector3(randf_range(-.1, .2), randf_range(-.35, .35), randf_range(.28, .48) * (1.0 if randf() < .5 else -1.0))
		head = _tic_to
	if shake > 0.0:
		head += Vector3(sin(_t * 71.0), sin(_t * 83.0), sin(_t * 67.0)) * shake
		wrist += Vector2(sin(_t * 77.0), sin(_t * 89.0)) * shake * 3.0
	(on.parts["top"] as Node3D).rotation = _spring("top", top, hard * .8, maxf(soft, .7), delta)
	(on.parts["top"] as Node3D).position.y = on._home("top") + sin(_t * 1.9) * .06 + sin(_t * .83) * .04
	(on.parts["head"] as Node3D).rotation = _spring("head", head, 38.0 if _tic < 0.0 and f < 4 else hard, .62 if f < 4 else soft, delta)
	(on.parts["arm_l"] as Node3D).rotation = _spring("arm_l", al, hard, soft, delta)
	(on.parts["arm_r"] as Node3D).rotation = _spring("arm_r", ar, hard, soft, delta)
	_spring("bend", bend, hard * .85, soft, delta)  # the further from the shoulder, the later
	_spring("wrist", wrist, hard * .7, soft * .85, delta)
	_spring("curl", curl, hard * .65, soft, delta)
	_spring("open", open, maxf(hard, 12.0), .8, delta)


## the robe hangs from her hips, the hair from her head
func _hang(delta: float) -> void:
	var hips := (on.parts["body"] as Node3D).global_position
	var brow := (on.parts["head"] as Node3D).global_transform * Vector3(0, .10, 0)
	if robe.at.is_empty() or robe.at[0].distance_to(hips) > 3.0:  # just here
		robe.hang(hips)
		hair.hang(brow)
	_acc = minf(_acc + delta, .1)
	var n := int(_acc / STEP)
	_acc -= n * STEP
	var from := robe.at[0]
	var from_b := hair.at[0]
	for i in n:  # her own draught: slow gusts, never the same
		var k := float(i + 1) / n
		var air := Vector3(sin(_t * 1.3) + .6 * sin(_t * 2.9), 0, cos(_t * 1.07) + .6 * sin(_t * 2.3 + 1.0))
		robe.step(from.lerp(hips, k), air * 1.1)
		hair.step(from_b.lerp(brow, k), air * .8)


## how far each point of a chain is from where the mesh was modelled, as this piece sees it
func _off(c: Chain, piece: Node3D, top: Vector3, length: float) -> Array[Vector3]:
	var inv := piece.global_transform.affine_inverse()
	var out: Array[Vector3] = []
	for i in range(1, 4):
		out.append(inv * c.at[i] - (top + Vector3.DOWN * length * i / 3.0))
	return out


func _bend() -> void:
	for q in [[0, robe, "body", Vector3.ZERO, ROBE], [1, hair, "head", Vector3(0, .10, 0), HAIR]]:
		var c := q[1] as Chain
		var off := _off(c, on.parts[q[2]], q[3], q[4])
		var m := _mats[q[0]]
		m.set_shader_parameter("drag_a", off[0])
		m.set_shader_parameter("drag_b", off[1])
		m.set_shader_parameter("drag_c", off[2])
		m.set_shader_parameter("wind", clampf((c.at[3] - c.was[3]).length() / STEP * .22, 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("clock", fmod(_t, 628.0))
	_mats[1].set_shader_parameter("open", maxf(0.0, _x["open"]))
	for i in 2:
		_mats[2 + i].set_shader_parameter("bends", Vector3(maxf(0.0, (_x["bend"] as Vector2)[i]), (_x["wrist"] as Vector2)[i], (_x["curl"] as Vector2)[i]))
