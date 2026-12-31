class_name Patches
extends Node3D
## What burns, bubbles, rots or freezes on the floor (Hazard; smoke is in Fx3D): the ground itself (shaders/patch.gdshader)
## and what rises from it, flames, sparks and fumes (shaders/flame.gdshader), crystals of ice (shaders/ice.gdshader). Three draw calls for all of them.
## Nothing in it blinks: flames sway and embers breathe slowly (see "No fast flashing" in dev_doc.md).

enum {FIRE, POOL, GRAIN, ICE}  ## grounds, as the shader numbers them
enum {TONGUE, SPARK, FUME}
const GROUNDS := 96
const RISING := 480
const CRYSTALS := 260
const SPILL := 1.0  ## tiles of light around a patch
const S := Fx3D.S
## kind of hazard -> its ground, its colour, and for flames how yellow their heart is, for the others how thick their fumes are
const LOOKS := {
	"fire": [FIRE, Color(1.0, .40, .07), 1.0],
	"flames": [FIRE, Color(1.0, .36, .05), 1.0],
	"hellfire": [FIRE, Color(1.0, .13, .04), .45],  # it burns survivors: redder
	"acid": [POOL, Color(.52, .95, .10), .30],
	"rot": [POOL, Color(.74, .80, .16), .34],
	"goo": [POOL, Color(.22, .58, 1.0), .0],
	"grain": [GRAIN, Color(.62, .47, .22), .42],
	"frost": [ICE, Color(.50, .84, 1.0), .16],
	"deep_frost": [ICE, Color(.26, .56, 1.0), .22],  # the enraged Lich's: a deeper blue
}

static var _noise: Texture2D
var _ground: MultiMeshInstance3D
var _rising: MultiMeshInstance3D
var _ice: MultiMeshInstance3D
var _grounds := 0
var _standing := 0
var _risen := 0
var _clock := 0.0


func _ready() -> void:
	var lying := PlaneMesh.new()
	lying.size = Vector2.ONE
	var standing := QuadMesh.new()
	standing.center_offset = Vector3(0, .5, 0)
	_ground = _multi(lying, GROUNDS, _mat("patch", 0))
	_rising = _multi(standing, RISING, _mat("flame", 1))
	_ice = _multi(_crystal(), CRYSTALS, _mat("ice", 0))


static func _mat(what: String, order: int) -> ShaderMaterial:
	if _noise == null:
		_noise = _make_noise()
	var m := Bake.own(what, load("res://shaders/%s.gdshader" % what))
	m.set_shader_parameter("noise", _noise)
	m.render_priority = order
	return m


## three smooth noises that repeat, one in each colour
static func _make_noise() -> Texture2D:
	var side := 128
	var layers: Array[Image] = []
	for i in 3:
		var n := FastNoiseLite.new()
		n.seed = 11 + i
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = .035
		n.fractal_octaves = 3
		layers.append(n.get_seamless_image(side, side))
	var all := Image.create(side, side, false, Image.FORMAT_RGB8)
	for y in side:
		for x in side:
			all.set_pixel(x, y, Color(layers[0].get_pixel(x, y).r, layers[1].get_pixel(x, y).r, layers[2].get_pixel(x, y).r))
	all.generate_mipmaps()
	return ImageTexture.create_from_image(all)


func _multi(mesh: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(160, 12, 120))
	add_child(node)
	return node


func begin(delta: float) -> void:
	_grounds = 0
	_risen = 0
	_standing = 0
	_clock = fmod(_clock + delta, 3600.0)


func flush() -> void:
	_ground.multimesh.visible_instance_count = _grounds
	_rising.multimesh.visible_instance_count = _risen
	_ice.multimesh.visible_instance_count = _standing
	if _grounds + _risen > 0:
		(_ground.material_override as ShaderMaterial).set_shader_parameter("clock", _clock)
		(_rising.material_override as ShaderMaterial).set_shader_parameter("clock", _clock)
		(_ice.material_override as ShaderMaterial).set_shader_parameter("clock", _clock)


## `p`, `radius`: px. `t`: its age, `fade`: 0 to 1
func draw(kind: String, p: Vector2, radius: float, t: float, fade: float, own: float) -> void:
	var look: Array = LOOKS[kind]
	var ground: int = look[0]
	var c: Color = look[1]
	var r := radius * S
	if _grounds < GROUNDS:
		var wide := (r + SPILL) * 2.0
		_ground.multimesh.set_instance_transform(_grounds, Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), Fx3D.flat(p, .045)))
		_ground.multimesh.set_instance_color(_grounds, c)
		_ground.multimesh.set_instance_custom_data(_grounds, Color(r, fade, ground, fmod(own * .137, 1.0)))
		_grounds += 1
	var part := lerpf(.6, 1.0, float(Graphics.now("mess")))  # fewer of them on low graphics
	if ground == FIRE:
		_burn(p, radius, t, fade, own, c, look[2], part)
	else:
		if ground == ICE:
			_freeze(p, radius, t, fade, own, c, part)
		if float(look[2]) > 0.0:
			_fume(p, radius, t, fade, own, c, look[2], part)


func _burn(p: Vector2, radius: float, t: float, fade: float, own: float, c: Color, heart: float, part: float) -> void:
	var area := radius * radius
	var n := clampi(int(area / 20.0 * part), 6, 72)
	var big := clampf(sqrt(area / n) * S / .29, 1.0, 1.7)  # wide fires have bigger flames, not more
	for i in n:
		var far := sqrt((i + .5) / n)
		var h := fposmod(sin(own + i * 12.9898) * 43758.5, 1.0)
		var q := Vector2.from_angle(i * 2.399 + own) * radius * .90 * far
		var tall := (.66 + .75 * h * h) * (1.18 - .42 * far) * (1.0 + .10 * sin(t * 3.1 + i * 1.7)) * big
		_rise(Fx3D.flat(p + q, .02), Vector2((.62 + .24 * h) * big, tall * (.35 + .65 * fade)), c, Color(h, fade, TONGUE, heart))
	for i in maxi(2, n / 4):
		var h := fposmod(sin(own * 1.7 + i * 78.233) * 43758.5, 1.0)
		var beat := t * (.45 + .3 * h) + h * 5.0
		var k := fmod(beat, 1.0)
		var q := Vector2.from_angle(floorf(beat) * 2.4 + i * 1.9 + own) * radius * .8 * sqrt(h)
		var at := Fx3D.flat(p + q, .25 + 1.5 * k) + Vector3(sin(t * 2.3 + i) * .12, 0, 0)
		_rise(at, Vector2.ONE * (.035 + .035 * h), c, Color(h, fade * sin(k * PI), SPARK, 0))


## crystals shoot up, leaning outwards, the tallest around the edge; they sink back when the ice goes
func _freeze(p: Vector2, radius: float, t: float, fade: float, own: float, c: Color, part: float) -> void:
	var n := clampi(int(radius * radius / 34.0 * part), 3, 40)
	for i in n:
		if _standing >= CRYSTALS:
			return
		var h := fposmod(sin(own + i * 12.9898) * 43758.5, 1.0)
		var g := fposmod(sin(own * 2.1 + i * 78.233) * 24634.6, 1.0)
		var far := sqrt((i + .5) / n)
		var out := Vector2.from_angle(i * 2.399 + own)
		var up := clampf((t - .10 * g) / .16, 0, 1)
		up = (up + sin(up * PI) * .25) * fade  # a little too far, then back
		if up <= .01:
			continue
		var tall := (.34 + .72 * h * h) * (.55 + .60 * far) * up
		var wide := (.085 + .075 * g) * (.6 + .4 * up)
		var lean := Basis(Vector3(out.y, 0, -out.x), -(.12 + .50 * far * g))
		_ice.multimesh.set_instance_transform(_standing, Transform3D(lean * Basis(Vector3.UP, h * TAU) * Basis.from_scale(Vector3(wide, tall, wide)),
			Fx3D.flat(p + out * radius * .88 * far, .01)))
		_ice.multimesh.set_instance_color(_standing, c)
		_ice.multimesh.set_instance_custom_data(_standing, Color(h, 0, 0, 0))
		_standing += 1


## a six-sided column, a little wider at the top, ending in a point that isn't quite in the middle. 1 high, 1 in radius
static func _crystal() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tip := Vector3(.22, 1, -.12)
	for i in 6:
		var a := Vector3(cos(TAU * i / 6), 0, sin(TAU * i / 6))
		var b := Vector3(cos(TAU * (i + 1) / 6), 0, sin(TAU * (i + 1) / 6))
		var a1 := a * 1.05 + Vector3(0, .50 + .12 * (i % 2), 0)
		var b1 := b * 1.05 + Vector3(0, .50 + .12 * ((i + 1) % 2), 0)
		for v: Vector3 in [a * .8, b1, a1, a * .8, b * .8, b1, a1, b1, tip]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _fume(p: Vector2, radius: float, t: float, fade: float, own: float, c: Color, thick: float, part: float) -> void:
	var n := clampi(int(radius * radius / 95.0 * part), 2, 14)
	for i in n:
		var h := fposmod(sin(own * 1.3 + i * 39.425) * 43758.5, 1.0)
		var beat := t * (.24 + .12 * h) + h * 3.0
		var k := fmod(beat, 1.0)
		var q := Vector2.from_angle(floorf(beat) * 2.4 + i * 2.399 + own) * radius * .75 * sqrt((i + .5) / n)
		_rise(Fx3D.flat(p + q, .05 + .55 * k), Vector2.ONE * (.45 + .6 * k), c, Color(h, fade * sin(k * PI), FUME, thick))


## the Death's: a column as high as it is, thick enough to swallow it. `k`: how thick, 0 to 1
func black_smoke(p: Vector2, radius: float, t: float, k: float, own: float) -> void:
	for i in 40:
		var h := fposmod(sin(own * 1.3 + i * 39.425) * 43758.5, 1.0)
		var up := fmod(t * (.22 + .16 * h) + i * .618, 1.0)
		var q := Vector2.from_angle(i * 2.399 + t * (.5 + .5 * h)) * radius * sqrt(fmod(i * .755, 1.0)) * (.70 - .25 * up) + Vector2(0, 9)  # some of it in front
		var size := (.95 + .75 * h) * (.7 + .3 * k)
		_rise(Fx3D.flat(p + q, -.25 + 2.3 * up), Vector2(size, size), Color(.030, .022, .040), Color(h, k * smoothstep(0.0, .15, up) * smoothstep(1.0, .7, up), FUME, .95))


func _rise(at: Vector3, size: Vector2, c: Color, own: Color) -> void:
	if _risen >= RISING:
		return
	_rising.multimesh.set_instance_transform(_risen, Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1)), at))
	_rising.multimesh.set_instance_color(_risen, c)
	_rising.multimesh.set_instance_custom_data(_risen, own)
	_risen += 1
