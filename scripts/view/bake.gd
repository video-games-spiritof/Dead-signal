class_name Bake
extends RefCounted
## Builds low-poly meshes: many coloured shapes merged into one mesh (one draw call per material), one
## normal per face. 1 unit = 1 tile (16 px). Three materials: `ground` (floors and walls, which show
## shadows), `thing` (everything else: it shows none, or its own would cover the side being lit) and
## `glow` (unlit).

## The shader of everything in the game: flat colours, black where the player can't see (Sight).
const CODE := "
shader_type spatial;
render_mode %s;
const bool PLAIN = false;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 map;
uniform float lit = 0.0;  // the lights are on: what he can't see is dim instead of black
uniform vec3 tint = vec3(1.0);
varying vec2 at;
varying vec3 spot;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float grain(vec3 x) {  // smooth noise, 0 to 1
	if (PLAIN) { return 0.5; }
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	spot = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = mat3(MODEL_MATRIX) * NORMAL;
	at = w.xz;
	if (UV.y > 0.5) { at += normalize(n + vec3(0.0001)).xz * 0.3; }  // a wall is seen from in front of it
	if (!OUTPUT_IS_SRGB) { COLOR.rgb = pow(COLOR.rgb, vec3(2.2)); }
}
void fragment() {
	float seen = max(lit, smoothstep(0.25, 0.75, texture(sight, at / map).r));
	ALBEDO = COLOR.rgb * tint * seen;
	%s
}"

## The monsters. The colour's alpha says what a face is made of: 0 cloth, .3 bone, .6 flesh, 1 steel (tools/models/real.py)
const BEAST := "float is_steel = step(0.9, COLOR.a);
	float is_flesh = step(0.45, COLOR.a) * (1.0 - is_steel);
	float is_bone = step(0.2, COLOR.a) * (1.0 - step(0.45, COLOR.a));
	float fine = grain(spot * 62.0);
	float broad = grain(spot * 15.0);
	float vein = smoothstep(0.88, 1.0, 1.0 - abs(2.0 * grain(spot * 6.5 + 3.0) - 1.0)) * smoothstep(0.35, 0.65, grain(spot * 3.1));
	ALBEDO *= 0.66 + 0.34 * broad + 0.34 * fine;
	ALBEDO *= mix(vec3(1.0), vec3(0.55, 0.36, 0.42), vein * is_flesh * 0.65);
	ALBEDO = mix(ALBEDO, vec3(0.13, 0.055, 0.02) * seen, is_steel * smoothstep(0.62, 0.80, broad) * 0.55);
	METALLIC = 0.35 * is_steel;
	SPECULAR = (0.10 + 0.18 * is_bone + 0.30 * is_flesh + 0.45 * is_steel) * seen;
	ROUGHNESS = 0.80 - 0.25 * is_bone - (0.36 - 0.24 * fine) * is_flesh - (0.44 - 0.25 * broad) * is_steel;"
const KINDS := {
	"ground": ["diffuse_lambert, specular_disabled", "ROUGHNESS = 1.0;"],
	"thing": ["diffuse_lambert_wrap, specular_disabled, shadows_disabled", "ROUGHNESS = 0.45;  // how far the light wraps around"],
	"glow": ["unshaded", ""],
	"armour": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled",  # painted steel: stains, scratches, and it shines
		"float worn = grain(spot * 17.0) * 0.45 + grain(spot * 70.0) * 0.55;
	float scratch = smoothstep(0.80, 0.90, grain(spot * vec3(38.0, 150.0, 38.0) + 7.0)) * smoothstep(0.45, 0.6, grain(spot * 9.0));
	ALBEDO *= 0.80 + 0.36 * worn;
	ALBEDO = mix(ALBEDO, vec3(0.30, 0.30, 0.31) * seen, scratch * 0.55);
	METALLIC = 0.35 + 0.4 * scratch;
	SPECULAR = 0.6 * seen;
	ROUGHNESS = 0.34 + 0.34 * worn;"],
	"steel": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled",  # their tools: the same, better kept
		"ALBEDO *= 0.88 + 0.22 * grain(spot * 14.0); METALLIC = 0.35; SPECULAR = 0.4 * seen; ROUGHNESS = 0.42;"],
	"beast": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled", BEAST],
	"aglow": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled",  # a faint light of its own, still only where the player can see
		BEAST + "
	EMISSION = (COLOR.rgb * 0.13 + vec3(0.01, 0.045, 0.025)) * tint * seen;"],
	"flash": ["unshaded", "ALBEDO = vec3(1.7) * seen;"],  # just hurt
	"ghost_thing": ["diffuse_lambert_wrap, specular_disabled, shadows_disabled, depth_draw_always", "ROUGHNESS = 0.45; ALPHA = 0.35;"],
	"ghost_glow": ["unshaded", "ALPHA = 0.5;"],
}
const SURFACES := ["thing", "glow", "ground"]

static var _shaders: Dictionary = {}
static var _mats: Dictionary = {}  ## "kind tint" -> ShaderMaterial, kept for good: Godot forgets unused shaders
static var _cache: Dictionary = {}  ## primitive -> its triangles
static var _sight: Texture2D
static var _map := Vector2.ONE
static var _lit := 0.0
static var _plain := false

var wall := false  ## what is added is part of a wall
var top := INF  ## nothing is added above this height
var ground := false  ## what is added is floor or wall
var _v := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _n := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _c := [PackedColorArray(), PackedColorArray(), PackedColorArray()]
var _u := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]


static func _code(kind: String) -> String:
	var code: String = CODE % KINDS[kind]
	return code.replace("PLAIN = false", "PLAIN = true") if _plain else code


## Low graphics: no stains, no grain
static func set_plain(on: bool) -> void:
	if on == _plain:
		return
	_plain = on
	for kind: String in _shaders:
		(_shaders[kind] as Shader).code = _code(kind)


static func mat(kind: String, tint: Color = Color.WHITE) -> ShaderMaterial:
	tint = Color(snappedf(tint.r, .05), snappedf(tint.g, .05), snappedf(tint.b, .05))
	var key := kind + str(tint)
	if not _mats.has(key):
		if not _shaders.has(kind):
			var sh := Shader.new()
			sh.code = _code(kind)
			_shaders[kind] = sh
		var m := ShaderMaterial.new()
		m.shader = _shaders[kind]
		var c := tint * (1.5 if kind.ends_with("glow") else 1.0)
		m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("sight", _sight)
		m.set_shader_parameter("map", _map)
		m.set_shader_parameter("lit", _lit)
		_mats[key] = m
	return _mats[key]


## the map of what the player sees, for every material
static func set_sight(t: Texture2D, map: Vector2) -> void:
	_sight = t
	_map = map
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("sight", t)
		m.set_shader_parameter("map", map)


static func set_lit(k: float) -> void:
	if k == _lit:
		return
	_lit = k
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("lit", k)


## the triangles of a primitive mesh, unindexed
static func tris(key: String, make: Callable) -> PackedVector3Array:
	if not _cache.has(key):
		var a: Array = (make.call() as PrimitiveMesh).get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var out := PackedVector3Array()
		for i in a[Mesh.ARRAY_INDEX]:
			out.append(v[i])
		_cache[key] = out
	return _cache[key]


func add(t: PackedVector3Array, xf: Transform3D, col: Color, glows: bool = false) -> void:
	var s := 1 if glows else (2 if ground else 0)
	var v: PackedVector3Array = xf * t
	var uv := Vector2(0.0, 1.0) if wall else Vector2.ZERO
	if top < INF:
		for i in v.size():
			v[i].y = minf(v[i].y, top)
	var vs: PackedVector3Array = _v[s]
	var ns: PackedVector3Array = _n[s]
	var cs: PackedColorArray = _c[s]
	var us: PackedVector2Array = _u[s]
	for i in range(0, v.size(), 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1e-10:
			continue
		n = n.normalized()
		vs.append(a)
		vs.append(b)
		vs.append(c)
		for k in 3:
			ns.append(n)
			cs.append(col)
			us.append(uv)
	_v[s] = vs
	_n[s] = ns
	_c[s] = cs
	_u[s] = us


static func _xf(pos: Vector3, rot: Vector3, scl: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(scl), pos)


func box(size: Vector3, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, glows: bool = false) -> void:
	add(tris("box", func() -> Mesh: return BoxMesh.new()), _xf(pos, rot, size), col, glows)


## a flat shape with four corners, seen from the `way` side
func face(p: Array[Vector3], way: Vector3, col: Color) -> void:
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(way) < 0.0:
		p.reverse()
	add(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]), Transform3D.IDENTITY, col)


func prism(size: Vector3, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	add(tris("prism", func() -> Mesh: return PrismMesh.new()), _xf(pos, rot, size), col)


func ball(r: float, col: Color, pos: Vector3, scl: Vector3 = Vector3.ONE, seg: int = 8, glows: bool = false) -> void:
	add(tris("ball%d" % seg, func() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = seg
		s.rings = maxi(3, seg / 2)
		return s), _xf(pos, Vector3.ZERO, scl * r), col, glows)


func cyl(top: float, bottom: float, h: float, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, seg: int = 6,
		glows: bool = false) -> void:
	add(_tube(top, bottom, seg), _xf(pos, rot, Vector3(1, h, 1)), col, glows)


static func _tube(top: float, bottom: float, seg: int) -> PackedVector3Array:
	return tris("cyl%.3f/%.3f/%d" % [top, bottom, seg], func() -> Mesh:
		var s := CylinderMesh.new()
		s.top_radius = top
		s.bottom_radius = bottom
		s.height = 1.0
		s.radial_segments = seg
		s.rings = 0
		return s)


## a tapered stick from a to b
func limb(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg: int = 6, glows: bool = false) -> void:
	var up := (b - a).normalized()
	var q := Quaternion(Vector3.UP, up) if up.y > -.999 else Quaternion(Vector3.RIGHT, PI)
	add(_tube(rb, ra, seg), Transform3D(Basis(q) * Basis.from_scale(Vector3(1, a.distance_to(b), 1)), (a + b) / 2.0), col, glows)


## a flat hoop facing +Z, made of `seg` sticks
func hoop(r: float, thick: float, col: Color, pos: Vector3, scl: Vector2 = Vector2.ONE, seg: int = 10, glows: bool = false) -> void:
	for i in seg:
		var a := TAU * i / seg
		var c := TAU * (i + 1) / seg
		limb(pos + Vector3(cos(a) * r * scl.x, sin(a) * r * scl.y, 0), pos + Vector3(cos(c) * r * scl.x, sin(c) * r * scl.y, 0), thick, thick, col, 4, glows)


## a flat floor tile
func quad(x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	add(PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1),
		Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]), Transform3D.IDENTITY, col)


## how many corners stand in it so far (for dust())
func size() -> int:
	return _v[0].size()


## sand on what was added since `from`: thick on what faces up, thin on the sides, more of it near the ground
func dust(from: int, sand: Color) -> void:
	var v: PackedVector3Array = _v[0]
	var n: PackedVector3Array = _n[0]
	var c: PackedColorArray = _c[0]
	_c[0] = null  # so that it's changed in place
	for i in range(from, c.size()):
		c[i] = c[i].lerp(sand, clampf(.62 * maxf(0.0, n[i].y) + .42 - v[i].y * .3, .12, .68))
	_c[0] = c


## everything another Bake holds, moved
func merge(o: Bake, xf: Transform3D) -> void:
	for s in 3:
		_v[s].append_array(xf * (o._v[s] as PackedVector3Array))
		_n[s].append_array(Transform3D(xf.basis, Vector3.ZERO) * (o._n[s] as PackedVector3Array))
		_c[s].append_array(o._c[s])
		_u[s].append_array(o._u[s])


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in 3:
		if _v[s].is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v[s]
		a[Mesh.ARRAY_NORMAL] = _n[s]
		a[Mesh.ARRAY_COLOR] = _c[s]
		a[Mesh.ARRAY_TEX_UV] = _u[s]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mat(SURFACES[s]))
		m.surface_set_name(m.get_surface_count() - 1, SURFACES[s])
	return m


func node(parent: Node3D = null, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh()
	n.position = pos
	if parent:
		parent.add_child(n)
	return n


## one look for all the meshes of a body: "" (its own), "flash", "ghost", "aglow", with a tint
static func dress(meshes: Array, look: String, tint: Color) -> void:
	for m: MeshInstance3D in meshes:
		m.material_override = mat("flash") if look == "flash" else null
		if look == "flash" or m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var own := m.mesh.surface_get_material(i)
			var kind := "thing"
			for k in ["glow", "armour", "steel", "beast"]:
				if own == mat(k):
					kind = k
			if look == "ghost":
				m.set_surface_override_material(i, mat("ghost_glow" if kind == "glow" else "ghost_thing", tint))
			elif look == "aglow" and kind != "glow":
				m.set_surface_override_material(i, mat("aglow", tint))
			else:
				m.set_surface_override_material(i, null if tint == Color.WHITE or kind == "glow" else mat(kind, tint))
