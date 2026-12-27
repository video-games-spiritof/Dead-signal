class_name Cape
extends MeshInstance3D
## Gold's torn cape: real cloth (Verlet points sewn to his shoulders) that hangs, sways, and floats behind him when
## he moves. It comes from the main character of Cloud Haven, with fewer points.

const RED := Color(.40, .10, .12)
const DEEP := Color(.17, .045, .07)
const COLS := 7  ## across the shoulders
const ROWS := 7  ## down the back
const DROP := .205  ## length of cloth between two rows
const TEAR: Array[float] = [.9, .3, 1.15, .45, 1.2, .2, 1.0]  ## the torn hem: how far each last point hangs
const FULL_SPEED := 7.0  ## tiles/s
const STEP := 1.0 / 60.0

var hero: Node3D  ## turns and moves with him, its feet on the floor
var chest: Node3D  ## what it's sewn to
var down := false  ## he's lying: only the floor holds it
var _t := randf() * 9.0
var _acc := 0.0
var _last := Vector3.INF
var _vel := Vector3.ZERO
var _pts := PackedVector3Array()
var _old := PackedVector3Array()
var _links: Array[Vector3i] = []
var _rests := PackedFloat32Array()
var _corners := PackedInt32Array()
var _dyes := PackedColorArray()
var _uv := PackedVector2Array()


func _init(of: Node3D, sewn_to: Node3D) -> void:
	hero = of
	chest = sewn_to
	top_level = true
	mesh = ArrayMesh.new()
	extra_cull_margin = 40.0
	material_override = Bake.mat("thing")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weave()
	_cut()


## once a frame, after he has been posed
func tick(delta: float) -> void:
	_t += delta
	var here := hero.global_position
	if _last == Vector3.INF or here.distance_to(_last) > 2.0:
		_last = here
		_vel = Vector3.ZERO
		_drape()
	_vel = _vel.lerp((here - _last) / maxf(delta, .001), minf(delta * 12.0, 1.0))
	_last = here
	_acc = minf(_acc + delta, .05)
	while _acc >= STEP:
		_acc -= STEP
		_step()
	_draw_cloth()


## where it is sewn: an arc from shoulder to shoulder
func _pin(c: int) -> Vector3:
	var u := 2.0 * c / (COLS - 1) - 1.0
	return chest.global_transform * Vector3(u * .23, .53 + .03 * (1.0 - u * u), -.12 - .09 * (1.0 - u * u))


func _down(c: int, r: int) -> float:
	return DROP * (TEAR[c] if r == ROWS - 1 else 1.0)


func _drape() -> void:
	_pts.resize(COLS * ROWS)
	for r in ROWS:
		for c in COLS:
			var u := 2.0 * c / (COLS - 1) - 1.0
			_pts[r * COLS + c] = _pin(c) + hero.global_basis * Vector3(u * .03 * r, -DROP * .97 * r, -.03 * r)
	_old = _pts.duplicate()
	for i in 30:
		_step()


func _step() -> void:
	var back := -hero.global_basis.z.normalized()
	var side := hero.global_basis.x.normalized()
	var pace := minf(Vector2(_vel.x, _vel.z).length() / FULL_SPEED, 1.2)
	for r in range(1, ROWS):
		var f := float(r) / (ROWS - 1)
		for c in COLS:
			var i := r * COLS + c
			var p := _pts[i]
			var v := (p - _old[i]) * .965
			var wave := sin(_t * (3.2 + pace * 4.0) - r * .85 + c * .55) + .5 * sin(_t * 5.3 + c * 1.3 - r * .4)
			var force := Vector3(0, -8.0, 0)
			force += back * (.5 + .4 * sin(_t * .8) + wave * .5 + pace * 1.3) * f
			force.y += (2.6 + 1.8 * wave) * f * pace  # the air lifts it and makes it ripple
			force += side * (sin(_t * 1.1 + r * .5) * .6 + (2.0 * c / (COLS - 1) - 1.0) * (.8 + 2.4 * pace)) * f
			_old[i] = p
			_pts[i] = p + v + force * STEP * STEP
	var pins := PackedVector3Array()
	for c in COLS:
		pins.append(_pin(c))
	var at := hero.global_transform
	var inv := at.affine_inverse()
	for it in 4:
		for c in COLS:
			_pts[c] = pins[c]
		for k in _links.size():
			var ab := _links[k]
			var d := _pts[ab.y] - _pts[ab.x]
			var l := d.length()
			var rest := _rests[k]
			if l < .0001 or (ab.z == 2 and l >= rest):
				continue
			d *= (l - rest) / l
			if ab.z == 0:  # hangs from a pin
				_pts[ab.y] -= d
			else:
				d *= .5 if ab.z == 1 else .35
				_pts[ab.x] += d
				_pts[ab.y] -= d
		if it % 2 == 1:  # behind him, and on the floor at most
			for i in range(COLS, COLS * ROWS):
				var q := inv * _pts[i]
				var most := INF if down else (-.22 if absf(q.x) < .26 else -.22 + (absf(q.x) - .26) * 1.1)
				if q.z > most or q.y < .04:
					_pts[i] = at * Vector3(q.x, maxf(q.y, .04), minf(q.z, most))


## the threads, in the order they are pulled: between which points, how (0 hanging from a pin, 1 linked, 2 only
## pushed apart when too close) and how long
func _weave() -> void:
	for r in ROWS:
		var wide := lerpf(.080, .165, float(r) / (ROWS - 1))
		for c in COLS:
			var i := r * COLS + c
			var whole := r > 0 and r < ROWS - 1  # the last row is torn: its points hang free of each other
			if c + 1 < COLS and whole:
				_thread(i, i + 1, 1, wide)
			if r + 1 < ROWS:
				_thread(i, i + COLS, 0 if r == 0 else 1, _down(c, r + 1))
			if c + 2 < COLS and whole:
				_thread(i, i + 2, 2, wide * 1.86)
			if r > 0 and r + 2 < ROWS:
				_thread(i, i + COLS * 2, 2, (_down(c, r + 1) + _down(c, r + 2)) * .86)


func _thread(a: int, b: int, kind: int, rest: float) -> void:
	_links.append(Vector3i(a, b, kind))
	_rests.append(rest)


## its triangles, both sides: always the same corners and colours, only the points move
func _cut() -> void:
	for r in ROWS - 1:
		for c in COLS - 1:
			var a := r * COLS + c
			var b := a + 1
			var d := a + COLS
			var e := d + 1
			var tris := [[a, b, d], [b, e, d]] if (r + c) % 2 == 0 else [[a, e, d], [a, b, e]]
			for k in 2:
				var col := RED.lerp(DEEP, clampf(.75 * r / (ROWS - 1) + .14 * ((r + c + k) % 3 - 1), 0.0, 1.0))
				for v: int in tris[k] + [tris[k][0], tris[k][2], tris[k][1]]:
					_corners.append(v)
					_dyes.append(col)
	_uv.resize(_corners.size())


func _draw_cloth() -> void:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	vs.resize(_corners.size())
	ns.resize(_corners.size())
	for i in range(0, _corners.size(), 3):
		var a := _pts[_corners[i]]
		var b := _pts[_corners[i + 1]]
		var c := _pts[_corners[i + 2]]
		var n := (c - a).cross(b - a).normalized()
		vs[i] = a
		vs[i + 1] = b
		vs[i + 2] = c
		ns[i] = n
		ns[i + 1] = n
		ns[i + 2] = n
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = _dyes
	arr[Mesh.ARRAY_TEX_UV] = _uv
	var m := mesh as ArrayMesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	global_transform = Transform3D.IDENTITY
