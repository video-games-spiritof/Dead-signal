class_name Fx3D
extends Node3D
## Everything that isn't a body: blood, chunks, sparks, smoke, shots, and the "ink" (rings, warnings,
## beams... redrawn every frame in one mesh from the effects World keeps in `glow`). Positions given to
## the functions are the game's own (px on the floor plan).

const BITS := 260
const LICKS := 420
const PUFFS := 160
const S := 1.0 / 16.0

var view: View3D
var world: World
var _stains: MultiMeshInstance3D
var _bits: MultiMeshInstance3D
var _embers: MultiMeshInstance3D
var _licks: MultiMeshInstance3D
var _puffs: MultiMeshInstance3D
var _stain_i := 0
var _bit: Array = []
var _ember: Array = []
var _puff: Array = []  ## smoke left by explosions
var _parts: Array = []
var _flash: OmniLight3D
var _flash_t := 0.0
var _flash_len := 0.1
var _flash_e := 0.0
var _boom: MeshInstance3D
var _boom_t := 0.0
var _ink: ArrayMesh
var _iv := PackedVector3Array()
var _ic := PackedColorArray()
var _nodes: Dictionary = {}  ## effect -> its mesh
var _lick_n := 0
var _puff_n := 0
static var _meshes: Dictionary = {}
static var _inkmat: StandardMaterial3D
static var _smokemat: StandardMaterial3D


static func flat(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x * S, y, p.y * S)


func _ready() -> void:
	var hex := CylinderMesh.new()
	hex.top_radius = 1.0
	hex.bottom_radius = 1.0
	hex.height = .01
	hex.radial_segments = 6
	hex.rings = 0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 4
	cone.rings = 0
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 7
	ball.rings = 4
	if _inkmat == null:
		_inkmat = StandardMaterial3D.new()
		_inkmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_inkmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_inkmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_inkmat.vertex_color_use_as_albedo = true
		_inkmat.vertex_color_is_srgb = true
		_smokemat = _inkmat.duplicate()
		_smokemat.cull_mode = BaseMaterial3D.CULL_BACK
	_stains = _multi(hex, World.MAX_STAINS, Bake.mat("ground"))
	_bits = _multi(BoxMesh.new(), BITS, Bake.mat("thing"))
	_embers = _multi(BoxMesh.new(), BITS, Bake.mat("glow"))
	_licks = _multi(cone, LICKS, Bake.mat("glow"))
	_puffs = _multi(ball, PUFFS, _smokemat)
	_links = _multi(_link(), LINKS, Bake.mat("thing"))
	for i in LINKS:
		_links.multimesh.set_instance_color(i, Color.WHITE)
	_links.multimesh.visible_instance_count = 0
	_flash = OmniLight3D.new()
	_flash.omni_range = 7.0
	_flash.light_energy = 0.0  # always there: switching lights on and off makes the driver think
	add_child(_flash)
	_boom = _mesh_node("boom")
	_boom.visible = false
	_ink = ArrayMesh.new()
	var ink := MeshInstance3D.new()
	ink.mesh = _ink
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(160, 12, 120))
	add_child(ink)
	for q in world.stains:
		stain(q[0], q[1], q[2])


func _multi(m: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -9, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(160, 12, 120))
	add_child(node)
	return node


# ------------------------------------------------------------------ called by World
func stain(p: Vector2, green: bool = false, size: float = 1.0) -> void:
	for k in 2:
		var at := p * S + Vector2(randfn(0, .12), randfn(0, .12)) * size
		if view.is_solid(at):
			continue
		var r := randf_range(.08, .3) * size
		var c := Color(.30, .42, .08) if green else Color(.34, .02, .02)
		_stains.multimesh.set_instance_transform(_stain_i, Transform3D(Basis(Vector3.UP, randf()) * Basis.from_scale(Vector3(r, 1, r * .8)),
			Vector3(at.x, .014 + (_stain_i % 20) * .0006, at.y)))
		_stains.multimesh.set_instance_color(_stain_i, c.darkened(randf() * .25))
		_stain_i = (_stain_i + 1) % _stains_max()


## how many stains stay on the floor; the ones over it go away when the setting is lowered
func _stains_max() -> int:
	var n := int(World.MAX_STAINS * float(Graphics.now("mess")))
	_stains.multimesh.visible_instance_count = n
	return n


func blood(p: Vector2, dir: Vector2, n: int, green: bool) -> void:
	burst(flat(p, .8), dir, n, Color(.42, .56, .12) if green else Color(.50, .03, .03), 4.5)


func gibs(p: Vector2, n: int, green: bool) -> void:
	burst(flat(p, .7), Vector2.ZERO, n * 3, Color(.42, .56, .12) if green else Color(.45, .03, .03), 5.5, .13)


func sparks(p: Vector2) -> void:
	burst(flat(p, .85), Vector2.ZERO, 6, Color(1, .8, .4), 4.0, .06, true)


func explosion(p: Vector2, scorch: bool = true) -> void:
	var at := flat(p, .5)
	flash(flat(p, 1.0), Color(1, .6, .25), 14.0, .35)
	burst(at, Vector2.ZERO, 26, Color(1, .55, .15), 8.0, .15, true)
	burst(at, Vector2.ZERO, 14, Color(.16, .16, .18), 5.0, .18)
	for i in 7:
		var d := Vector2.from_angle(randf() * TAU) * randf_range(.1, .9)
		_puff.append({"p": at + Vector3(d.x, randf() * .5, d.y), "r": randf_range(.35, .7), "t": 0.0, "c": Color(.12, .11, .11)})
	_boom.position = at
	_boom_t = .16
	_boom.visible = true
	for i in 3 if scorch else 0:
		stain_scorch(p)


func stain_scorch(p: Vector2) -> void:
	var at := p * S + Vector2(randfn(0, .2), randfn(0, .2))
	if view.is_solid(at):
		return
	_stains.multimesh.set_instance_transform(_stain_i, Transform3D(Basis(Vector3.UP, randf()) * Basis.from_scale(Vector3(.6, 1, .5)), Vector3(at.x, .012 + (_stain_i % 20) * .0006, at.y)))
	_stains.multimesh.set_instance_color(_stain_i, Color(.03, .03, .03))
	_stain_i = (_stain_i + 1) % _stains_max()


## chunks thrown from a point; embers glow
func burst(at: Vector3, dir: Vector2, n: int, c: Color, speed: float = 4.0, size: float = .09, glows: bool = false) -> void:
	var list := _ember if glows else _bit
	for i in maxi(1, ceili(n * float(Graphics.now("mess")))):
		if list.size() >= BITS:
			list.pop_front()
		var d := dir.rotated(randfn(0, .6)) if dir != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
		var v := d * randf_range(.3, 1.0) * speed
		list.append({"p": at, "v": Vector3(v.x, randf_range(1.0, 4.5), v.y), "c": c.darkened(randf() * .3), "s": size * randf_range(.5, 1.4),
			"t": randf_range(.25, .6) if glows else randf_range(.7, 1.2), "r": randf() * TAU})


func flash(at: Vector3, c: Color, e: float, time: float = .07) -> void:
	_flash.position = at
	_flash.light_color = c
	_flash_e = e
	_flash_t = time
	_flash_len = time


## takes a dead body apart: every part flies off, lies there a moment, then sinks away
func scatter(body: Node3D, dir: Vector2, force: float) -> void:
	for m in body.find_children("*", "MeshInstance3D", true, false):
		var n := m as MeshInstance3D
		if not n.is_visible_in_tree() or n.name == "halo":  # light doesn't fall to the floor
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = n.mesh
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copy)
		copy.global_transform = n.global_transform
		var d := (dir + Vector2.from_angle(randf() * TAU) * .7) * force * randf_range(.5, 1.0)
		_parts.append({"n": copy, "v": Vector3(d.x, randf_range(2.0, 4.0), d.y), "w": Vector3(randfn(0, 5), randfn(0, 3), randfn(0, 5)), "t": 0.0})
	while _parts.size() > int(60 * float(Graphics.now("mess"))):
		(_parts.pop_front()["n"] as Node).queue_free()


## loading: shows one of each effect
func warm(p: Vector2) -> void:
	blood(p, Vector2.ZERO, 6, false)
	sparks(p)
	explosion(p, false)
	_puff.append({"p": flat(p, 1.0), "r": .5, "t": 0.0, "c": Color(.2, .2, .2)})
	disc(p, 1.0, Color(1, 0, 0, .3))
	lick(flat(p, 0.0), .3, Color(1, .5, .1))


func clear() -> void:
	_bit.clear()
	_ember.clear()
	_puff.clear()
	_flash_t = 0.0


# ------------------------------------------------------------------ ink: flat shapes, one mesh for all
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	_iv.append(a)
	_iv.append(b)
	_iv.append(c)
	_ic.append(col)
	_ic.append(col)
	_ic.append(col)


func disc(p: Vector2, r: float, col: Color, y: float = .04) -> void:
	var o := flat(p, y)
	r *= S
	for i in 24:
		var a := TAU * i / 24
		var b := TAU * (i + 1) / 24
		tri(o, o + Vector3(cos(a) * r, 0, sin(a) * r), o + Vector3(cos(b) * r, 0, sin(b) * r), col)


## a ring (or part of one), `w` px thick
func arc(p: Vector2, r: float, a0: float, a1: float, w: float, col: Color, y: float = .05) -> void:
	var o := flat(p, y)
	var n := maxi(3, ceili(absf(a1 - a0) / TAU * 32.0))
	var r0 := maxf(0.0, r - w) * S
	var r1 := r * S
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, float(i + 1) / n)
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		tri(o + da * r0, o + da * r1, o + db * r1, col)
		tri(o + da * r0, o + db * r1, o + db * r0, col)


## the same standing up, facing the camera
func dial(at: Vector3, r: float, part: float, w: float, col: Color) -> void:
	var up := view.cam.basis.y
	var right := view.cam.basis.x
	var n := maxi(2, ceili(part * 28.0))
	for i in n:
		var a := -PI / 2 + TAU * part * i / n
		var b := -PI / 2 + TAU * part * (i + 1) / n
		var da := right * cos(a) - up * sin(a)
		var db := right * cos(b) - up * sin(b)
		tri(at + da * (r - w), at + da * r, at + db * r, col)
		tri(at + da * (r - w), at + db * r, at + db * (r - w), col)


func line(a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var side := (b - a).cross(view.cam.basis.z).normalized() * w / 2.0
	tri(a - side, a + side, b + side, col)
	tri(a - side, b + side, b - side, col)


## a curved wall of light
func fence(p: Vector2, r: float, a0: float, a1: float, h: float, col: Color) -> void:
	var o := flat(p)
	var low := Color(col, col.a * .1)
	for i in 8:
		var a := lerpf(a0, a1, i / 8.0)
		var b := lerpf(a0, a1, (i + 1) / 8.0)
		var k := sin(PI * (i + .5) / 8.0)
		var da := o + Vector3(cos(a), 0, sin(a)) * r * S
		var db := o + Vector3(cos(b), 0, sin(b)) * r * S
		var up := Vector3(0, h * (.35 + .65 * k), 0)
		_iv.append_array([da, da + up, db + up, da, db + up, db])
		_ic.append_array([col, low, low, col, low, col])


func lick(at: Vector3, h: float, c: Color) -> void:
	if _lick_n >= LICKS:
		return
	_licks.multimesh.set_instance_transform(_lick_n, Transform3D(Basis.from_scale(Vector3(.05 + h * .12, h, .05 + h * .12)), at + Vector3(0, h / 2, 0)))
	_licks.multimesh.set_instance_color(_lick_n, c)
	_lick_n += 1


func puff(at: Vector3, r: float, c: Color) -> void:
	if _puff_n >= PUFFS:
		return
	_puffs.multimesh.set_instance_transform(_puff_n, Transform3D(Basis.from_scale(Vector3(r, r * .8, r)), at))
	_puffs.multimesh.set_instance_color(_puff_n, c)
	_puff_n += 1


# ------------------------------------------------------------------ every frame
func tick(delta: float) -> void:
	_stains_max()
	_iv.clear()
	_ic.clear()
	_lick_n = 0
	_puff_n = 0
	_link_n = 0
	_cuff_n = 0
	_flash_t -= delta
	_flash.light_energy = _flash_e * clampf(_flash_t / _flash_len, 0, 1)
	_boom_t -= delta
	if _boom.visible:
		_boom.scale = Vector3.ONE * lerpf(2.2, .5, clampf(_boom_t / .16, 0, 1))
		_boom.visible = _boom_t > 0.0
	_chunks(_bit, _bits, delta)
	_chunks(_ember, _embers, delta)
	_fly_parts(delta)
	for i in range(_puff.size() - 1, -1, -1):
		var q: Dictionary = _puff[i]
		q["t"] += delta
		var k: float = q["t"] / 1.3
		if k >= 1.0:
			_puff.remove_at(i)
			continue
		puff((q["p"] as Vector3) + Vector3(0, k * .9, 0), float(q["r"]) * (.6 + k * .7), Color(q["c"], .6 * (1.0 - k)))
	for n in _nodes.keys():
		if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
			(_nodes[n] as Node).queue_free()
			_nodes.erase(n)
	for n in world.glow.get_children():
		if not n.is_queued_for_deletion():
			_effect(n)


## closes this frame's drawings (view.tick() calls it once everybody has drawn)
func flush() -> void:
	_licks.multimesh.visible_instance_count = _lick_n
	_puffs.multimesh.visible_instance_count = _puff_n
	_links.multimesh.visible_instance_count = _link_n
	for i in range(_cuff_n, _cuffs.size()):
		_cuffs[i].visible = false
	_ink.clear_surfaces()
	if _iv.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _iv
	a[Mesh.ARRAY_COLOR] = _ic
	_ink.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_ink.surface_set_material(0, _inkmat)


func _chunks(list: Array, node: MultiMeshInstance3D, delta: float) -> void:
	var mm := node.multimesh
	var shown := 0
	for i in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[i]
		b["t"] -= delta
		if b["t"] <= 0.0:
			list.remove_at(i)
			continue
		var p: Vector3 = b["p"]
		var v: Vector3 = b["v"]
		v.y -= 14.0 * delta
		var next := p + v * delta
		if view.is_solid(Vector2(next.x, next.z)):
			v = Vector3(0, v.y, 0)
			next = Vector3(p.x, p.y + v.y * delta, p.z)
		if next.y < .04:
			next.y = .04
			v = Vector3.ZERO
		b["p"] = next
		b["v"] = v
		mm.set_instance_transform(shown, Transform3D(Basis(Vector3(1, .6, .3).normalized(), float(b["r"]) + float(b["t"]) * 9.0)
			* Basis.from_scale(Vector3.ONE * float(b["s"])), next))
		mm.set_instance_color(shown, b["c"])
		shown += 1
	if mm.visible_instance_count != shown:
		mm.visible_instance_count = shown


func _fly_parts(delta: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		var n := q["n"] as MeshInstance3D
		q["t"] += delta
		var v: Vector3 = q["v"]
		if v != Vector3.ZERO:
			v.y -= 14.0 * delta
			var next := n.position + v * delta
			if view.is_solid(Vector2(next.x, next.z)):
				v.x = 0
				v.z = 0
				next = Vector3(n.position.x, next.y, n.position.z)
			n.position = next
			n.rotation += (q["w"] as Vector3) * delta
			if n.position.y < .12 and v.y < 0.0:
				n.position.y = .12
				v = Vector3.ZERO
			q["v"] = v
		if q["t"] > 5.0:
			n.position.y -= delta * .3
		if q["t"] > 7.0:
			n.queue_free()
			_parts.remove_at(i)


# ------------------------------------------------------------------ the effects World keeps in `glow`
func _effect(n: Node) -> void:
	if n is Ring:
		_ring(n)
	elif n is Bullet:
		var b := n as Bullet
		var m := _mesh_of(n, b.look)
		m.position = flat(b.ground, b.height * S + .02)
		m.rotation.y = atan2(b.vel.x, b.vel.y)
	elif n is Hazard:
		_hazard(n)
	elif n is Slash:
		var s := n as Slash
		var k := s._t / Slash.LIFE
		var sweep := s.arc * minf(1.0, k * 2.5)
		var a := s.global_rotation - s.arc / 2.0
		arc(s.global_position, s.reach, a, a + sweep, 5.0, Color(s.color, (1.0 - k) * .85), .75)
		arc(s.global_position, s.reach * .72, a, a + sweep, 4.0, Color(s.color, (1.0 - k) * .3), .7)
	elif n is Beam:
		var b := n as Beam
		var k := 1.0 - b._t / b.duration
		var last := flat(b.a, 1.1)
		var side := (b.b - b.a).orthogonal().normalized()
		for i in range(1, 9):
			var f := i / 8.0
			var at := flat(b.a.lerp(b.b, f) + side * sin(f * PI) * sin(b._t * 30.0 + f * 9.0) * 3.0, lerpf(1.1, .8, f))
			line(last, at, .16, Color(b.color, .3 * k))
			line(last, at, .05, Color(b.color.lightened(.4), .9 * k))
			last = at
	elif n is Grenade:
		var g := n as Grenade
		var m := _mesh_of(n, "grenade")
		m.position = flat(g.position, g.lift * S)
		if not g._landed:
			m.rotation.x += .35
		if g.blink:
			dial(m.position, .22, 1.0, .05, Color(1, .3, .2, .9))
	elif n is AcidGlob:
		var g := n as AcidGlob
		var k := clampf(g._t / g.flight, 0, 1)
		arc(g.to, AcidGlob.POOL_RADIUS * (.4 + .6 * k), 0, TAU, 1.6, Color(.65, 1, .25, .25 + .45 * k))
		_mesh_of(n, "glob").position = flat(g.global_position, .5 + sin(k * PI) * 2.1)
	elif n is GrappleHook:
		var h := n as GrappleHook
		var m := _mesh_of(n, "hook")
		m.position = flat(h.ground, .7)
		m.rotation.y = atan2(h.dir.x, h.dir.y)
		if is_instance_valid(h.player):
			rope(h.player, h.ground)
	elif n is PurpleNet:
		_silk(n)
	elif n is ThrownCleaver:
		var c := n as ThrownCleaver
		var m := _mesh_of(n, "cleaver")
		m.position = flat(c.global_position, .12 if c.landed else .9)
		if c.landed:
			m.rotation = Vector3(0, .6, PI / 2)
			arc(c.global_position, 14.0 + 2.0 * sin(c._t * 6.0), 0, TAU, 1.8, Color(1, .8, .4, .7))
		else:
			m.rotation = Vector3(-c._t * 18.0, atan2(c.to.x - c.global_position.x, c.to.y - c.global_position.y), 0)
	elif n is CleaveWave:
		var w := n as CleaveWave
		var fade := 1.0 - w._r / w.reach
		for lane in w._lanes:
			if w._r <= float(lane[1]):
				var a := (lane[0] as Vector2).angle()
				var h := deg_to_rad(CleaveWave.HALF)
				var c := Color(.8, .9, 1) if w.saw <= 0.0 else (Color(.8, .45, 1) if w.violet else Color(1, .62, .3))
				fence(w.global_position, w._r, a - h, a + h, .9 if w.saw <= 0.0 else .5, Color(c, .35 + .6 * fade))
				arc(w.global_position, w._r, a - h, a + h, 12.0 if w.saw <= 0.0 else 6.0, Color(c, .1 + .3 * fade))
	elif n is Bolts:
		var b := n as Bolts
		if is_instance_valid(b.player):
			var fade := clampf((b.life - b._t) / .4, 0, 1)
			for i in Bolts.COUNT:
				var last := flat(b.player.global_position + b._offset(i), .8)
				puff(last, .17, Color(.55, .85, 1, fade))
				puff(last, .09, Color(1, 1, 1, fade))
				for k in 3:
					var q := Vector2.from_angle(b._t * Bolts.SPIN + TAU * i / Bolts.COUNT - .2 * (k + 1)) * Bolts.ORBIT
					var at := flat(b.player.global_position + q, .8) + Vector3(randf_range(-.12, .12), randf_range(-.15, .15), randf_range(-.12, .12))
					line(last, at, .05, Color(.55, .85, 1, .8 * fade))
					last = at
	elif n is HealWaves:
		var h := n as HealWaves
		arc(h.global_position, h.radius, 0, TAU, 1.0, Color(.4, 1, .6, .2))
		for i in HealWaves.WAVES:
			var k := fmod(h._t / HealWaves.PERIOD + float(i) / HealWaves.WAVES, 1.0)
			arc(h.global_position, maxf(2.0, h.radius * k), 0, TAU, 1.6, Color(.4, 1, .6, (1.0 - k) * .4))
	elif n is LocatorPath:
		_locator(n)
	elif n is Player.Crosshair:
		var p: Vector2 = (n as Node2D).global_position
		var c := Color(1, .15, .1)
		arc(p, 8.0, 0, TAU, 1.4, c)
		for i in 4:
			var d := Vector2.from_angle(PI / 2 * i)
			line(flat(p + d * 4.0, .06), flat(p + d * 12.0, .06), .08, c)
		disc(p, 1.2, c, .06)


func _ring(r: Ring) -> void:
	if not r.visible:
		return
	var p := r.global_position
	var c := r.color
	if r.manual:
		if r.lift > 0.0:
			var at := flat(p, r.lift * S + .35)
			dial(at, r.radius * S * .75, 1.0, .1, Color(c, .22))
			dial(at, r.radius * S * .75, clampf(r.progress, 0, 1), .1, c)
		else:
			arc(p, r.radius, 0, TAU, 2.0, Color(c, .25))
			arc(p, r.radius, -PI / 2, -PI / 2 + TAU * r.progress, 2.0, c)
	elif r.inward:
		arc(p, maxf(2.0, r.radius * (1.0 - r.progress)), 0, TAU, 2.4, Color(c, 1.0 - r.progress * .7))
	else:
		disc(p, r.radius * r.progress, Color(c, .16))
		arc(p, r.radius, 0, TAU, 1.8, Color(c, .5 + .5 * r.progress))


func _hazard(h: Hazard) -> void:
	var p := h.global_position
	if not view.near(p, 18.0):
		return
	var c: Color = Hazard.COLORS.get(h.kind, Color.WHITE)
	var t := h._t
	var fade := clampf((h.life - t) / .6, 0, 1) * clampf(t / .15, 0, 1)
	var rad := h.radius
	match h.kind:
		"smoke":
			for i in 9:
				var a := i * 2.399 + h._seed + t * .4
				var q := Vector2.from_angle(a) * rad * .6 * sqrt((i + .5) / 9.0)
				puff(flat(p + q, .6 + .25 * sin(t + i)), rad * S * (.36 + .07 * sin(t * 2.0 + i)), Color(c, .34 * fade))
		"death_smoke":
			var k := clampf(t / maxf(.1, h.life - .3), 0, 1)
			for i in 14:
				var a := i * 2.399 + t * (1.5 + .1 * i)
				var rr := rad * (.35 + .6 * fmod(i * .37 + t * .4, 1.0))
				puff(flat(p + Vector2.from_angle(a) * rr, .3 + 1.6 * fmod(i * .29 + t * .5, 1.0)), .22 + .25 * k, Color(c, (.35 + .45 * k) * fade))
		"frost", "deep_frost":
			disc(p, rad, Color(c, .32 * fade))
			arc(p, rad, 0, TAU, 1.2, Color(c.lightened(.3), .6 * fade))
			var m := clampi(int(rad * rad / 70.0), 3, 36)
			for i in m:  # little crystals standing in it
				lick(flat(p + Vector2.from_angle(i * 2.399 + h._seed) * rad * .95 * sqrt((i + .5) / m)), (.14 + .12 * absf(sin(i * 7.7))) * fade, c.lightened(.2) * .5)
		_:
			var flick := .75 + .25 * sin((t + h._seed) * 17.0)
			disc(p, rad, Color(c, .2 * fade * flick))
			var fire := h.kind in ["fire", "flames", "hellfire"]
			var n := clampi(int(rad * rad / (26.0 if fire else 45.0)), 6, 60)
			for i in n:
				var q := Vector2.from_angle(i * 2.399 + h._seed) * rad * .95 * sqrt((i + .5) / n)
				var wave := absf(sin((t * 6.0 + i) * 1.3))
				if fire:
					lick(flat(p + q), (.2 + .45 * wave) * fade, c.lerp(Color(1, .8, .3), wave * .5) * .55)
				else:  # bubbles
					puff(flat(p + q, .05 + .1 * wave), (.04 + .06 * wave) * fade, Color(c.lightened(.15), .8 * fade))
			arc(p, rad, 0, TAU, 1.4, Color(c, .55 * fade))


func _locator(l: LocatorPath) -> void:
	var fade := 1.0 - clampf(l._t - LocatorPath.LIFE + 1.0, 0, 1)
	var n := l.points.size()
	var head := l._t * 40.0
	for i in range(1, n):
		if not view.near(l.points[i], 20.0):
			continue
		var pulse := clampf(1.0 - absf(i - fmod(head, n + 8.0)) / 6.0, 0, 1)
		var c := Color(.35, .9, 1, (.35 + .65 * pulse) * fade)
		line(flat(l.points[i - 1], .06), flat(l.points[i], .06), .07, Color(c, c.a * .5))
		if i % 2 == 0:
			disc(l.points[i], 1.8 + pulse, c, .07)
	if n > 0:
		arc(l.points[n - 1], 9.0 + sin(l._t * 6.0) * 2.0, 0, TAU, 1.6, Color(.35, .9, 1, fade))


## Gold's chain, out of his reel: real links, one flat, the next on edge, and the cuff of the weapon at the end.
## `size`: the tool's scale, `slack`: how much it hangs
const LINK := .155  ## from one to the next
const LINKS := 360
var _links: MultiMeshInstance3D
var _link_n := 0
var _cuffs: Array[MeshInstance3D] = []
var _cuff_n := 0


func chain(a: Vector3, b: Vector3, size: float, slack: float) -> void:
	if a.distance_to(b) < .05:
		return
	var way := (b - a).normalized()
	var turn := Basis.looking_at(-way, Vector3.UP)
	if _cuff_n >= _cuffs.size():
		var m := MeshInstance3D.new()
		m.mesh = Models.part_of("tool_shackle", "lead")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_cuffs.append(m)
	var cuff := _cuffs[_cuff_n]
	_cuff_n += 1
	cuff.visible = true
	cuff.transform = Transform3D(turn.scaled(Vector3.ONE * size), b - way * .90 * size - turn.y * .085 * size)
	var end := b - way * .31 * size
	var far := a.distance_to(end)
	if (end - a).dot(way) < LINK:
		return
	var n := ceili(far / LINK)
	var sag := minf(.30, far * slack)
	for i in n:
		if _link_n >= LINKS:
			return
		var p := a.lerp(end, float(i) / n) - Vector3(0, sin(float(i) / n * PI) * sag, 0)
		var q := a.lerp(end, float(i + 1) / n) - Vector3(0, sin(float(i + 1) / n * PI) * sag, 0)
		var lie := Basis.looking_at(p - q, Vector3.UP) * Basis(Vector3.BACK, PI / 2 * (i % 2))
		_links.multimesh.set_instance_transform(_link_n, Transform3D(lie, (p + q) / 2.0))
		_link_n += 1


static func _link() -> ArrayMesh:
	var b := Bake.new()
	b.stuff = Bake.STEEL
	var c := Color(.60, .58, .55)
	for i in 8:
		var at := func(k: int) -> Vector3:
			var a := TAU * (k + .5) / 8
			return Vector3(cos(a) * .052, 0, sin(a) * .052 + signf(sin(a)) * .048)
		b.limb(at.call(i), at.call(i + 1), .0175, .0175, c, 5)
	return b.mesh()


## the grapple's rope, from the tool's tip
func rope(p: Player, to: Vector2) -> void:
	line(view.tip_of(p), flat(to, .7), .05, Color(.75, .70, .55))


## A net of silk in flight: a web that opens as it leaves the hand, its middle pulled ahead and its rim fluttering behind,
## with a few loose threads trailing. Drawn thread by thread, so nothing in it is stiff
const SPOKES := 13
const TURNS := 6
func _silk(n: PurpleNet) -> void:
	var t := n._travel / maxf(n.speed, 1.0)
	var open := 1.0 - pow(1.0 - clampf(t / .28, 0, 1), 3.0)
	var ahead := Vector3(n.dir.x, 0, n.dir.y)
	var across := Vector3(-n.dir.y, 0, n.dir.x)
	var mid := flat(n.global_position, lerpf(1.35, .85, clampf(t / .35, 0, 1)))
	var own := float(n.get_instance_id() % 997)  # no two alike
	var c := Color(.93, .92, .88) * n.modulate
	var webs: Array[PackedVector3Array] = []
	for i in SPOKES:
		var h := fposmod(sin(own + i * 12.9898) * 43758.5, 1.0)
		var a := TAU * (i + .35 * h) / SPOKES + t * 2.2
		var out := across * cos(a) + Vector3.UP * sin(a) * .85
		var long := .60 * (.85 + .3 * h) * (.12 + .88 * open)
		var thread := PackedVector3Array()
		for k in TURNS + 1:
			var q := float(k) / TURNS
			var flap := sin(t * 17.0 + i * 2.1 - q * 4.0) * .10 * q * q
			thread.append(mid + out * long * q * (1.0 - .16 * q * q) + ahead * (.20 - (.42 + .45 * (1.0 - open)) * q * q + flap) + Vector3.DOWN * .07 * q * q)
		webs.append(thread)
	for i in SPOKES:
		var here := webs[i]
		var next := webs[(i + 1) % SPOKES]
		for k in TURNS:
			line(here[k], here[k + 1], .020 - .0015 * k, Color(c, .95))
		for k in range(1, TURNS + 1):
			if fposmod(sin(own + i * 3.7 + k * 7.3) * 1531.7, 1.0) < .10:
				continue  # a thread that gave way
			var a := here[k]
			var b := next[k]
			var sag := (a + b) / 2.0 + (mid - (a + b) / 2.0) * .16 - ahead * .03  # it hangs between two spokes
			line(a, sag, .013, Color(c, .75))
			line(sag, b, .013, Color(c, .75))
		if i % 2 == 0:  # what trails behind
			var last := here[TURNS]
			for k in 5:
				var q := (k + 1) / 5.0
				var to := here[TURNS] - ahead * q * (.35 + .25 * fposmod(own * .37 + i * .61, 1.0)) * open + Vector3(0, sin(t * 21.0 + i - q * 5.0) * .07, 0) + across * cos(t * 16.0 + i * 1.7 - q * 4.0) * .06 * q
				line(last, to, .011 * (1.1 - q), Color(c, .7 * (1.0 - q * .8)))
				last = to


# ------------------------------------------------------------------ small solid things that fly
func _mesh_of(n: Node, id: String) -> MeshInstance3D:
	var m: MeshInstance3D = _nodes.get(n)
	if m == null:
		m = _mesh_node(id)
		_nodes[n] = m
	elif m.get_meta("id") != id:
		m.mesh = mesh(id)
		m.set_meta("id", id)
	return m


func _mesh_node(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh(id)
	m.set_meta("id", id)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


static func mesh(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var b := Bake.new()
	match id:
		"bile":
			b.ball(.24, Color(.62, .92, .22), Vector3.ZERO, Vector3.ONE, 7, true)
			b.ball(.1, Color(.9, 1, .6), Vector3(.1, .14, .1), Vector3.ONE, 5, true)
		"glob":
			b.ball(.22, Color(.60, .95, .20), Vector3.ZERO, Vector3.ONE, 7, true)
			b.ball(.09, Color(.9, 1, .7), Vector3(-.08, .14, .1), Vector3.ONE, 5, true)
		"laser":
			b.box(Vector3(.06, .06, .5), Color(1, .25, .18), Vector3.ZERO, Vector3.ZERO, true)
		"dart":
			b.limb(Vector3(0, 0, -.2), Vector3(0, 0, .22), .03, .01, Color(.8, .85, .85), 5, true)
			b.cyl(.07, .02, .12, Color(.3, .9, .6), Vector3(0, 0, -.22), Vector3(90, 0, 0), 5, true)
		"bone_arrow", "gold_arrow":
			var c := Color(.92, .88, .75) if id == "bone_arrow" else Color(1, .78, .28)
			b.limb(Vector3(0, 0, -.35), Vector3(0, 0, .3), .022, .022, c, 4, true)
			b.cyl(0, .07, .18, c.lightened(.3), Vector3(0, 0, .38), Vector3(90, 0, 0), 4, true)
			b.box(Vector3(.14, .01, .14), c.darkened(.2), Vector3(0, 0, -.34), Vector3.ZERO, true)
		"grenade":
			b.ball(.14, Color(.30, .36, .20), Vector3.ZERO, Vector3(1, 1.2, 1), 6)
			b.box(Vector3(.06, .06, .06), Color(1, .2, .1), Vector3(0, .18, 0), Vector3.ZERO, true)
		"hook":
			b.limb(Vector3(0, 0, -.2), Vector3(0, 0, .1), .04, .04, Models.STEEL, 5)
			for a in 3:
				var d := Vector3(cos(TAU * a / 3), sin(TAU * a / 3), 0)
				b.limb(Vector3(0, 0, .1), d * .2 + Vector3(0, 0, .24), .03, .025, Models.STEEL.lightened(.2), 4)
				b.limb(d * .2 + Vector3(0, 0, .24), d * .16 + Vector3(0, 0, .02), .025, .005, Models.STEEL.lightened(.2), 4)
		"cleaver":
			Models.cleaver(b, Vector3(0, .5, 0))
		"boom":
			b.ball(.8, Color(1, .75, .35), Vector3.ZERO, Vector3.ONE, 8, true)
		_:
			b.box(Vector3(.05, .05, .5), Color(1, .86, .45), Vector3.ZERO, Vector3.ZERO, true)
	_meshes[id] = b.mesh()
	return _meshes[id]
