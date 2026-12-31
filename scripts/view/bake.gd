class_name Bake
extends RefCounted
## Builds low-poly meshes: many coloured shapes merged into one mesh (one draw call per material), one
## normal per face (round things are smooth). 1 unit = 1 tile (16 px). Three shaders: `ground` (floors and walls, which
## show shadows), `thing` (everything else: it shows none, or its own would cover the side being lit) and `glow` (unlit).
## Every face is made of something (PAINT, WOOD...: `stuff`), painted by assets/textures/surfaces.png (tools/make_surfaces.py).

enum {PLAIN, PAINT, STEEL, WOOD, STONE, CLOTH, GLAZE, EARTH, RESIN, ASPHALT, TREAD, BLOCKS, RUBBER}

## The shader of everything in the game: flat colours, black where the player can't see (Sight).
const CODE := "
shader_type spatial;
render_mode %s;
const bool PLAIN = false;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform sampler2D shade : filter_linear, repeat_disable, hint_default_black;  // where walls and furniture stand: it's darker next to them
uniform sampler2DArray surfaces : filter_linear_mipmap, repeat_enable;
uniform vec2 map;
uniform float lit = 0.0;  // the lights are on: what he can't see is dim instead of black
uniform vec3 tint = vec3(1.0);
uniform float damp = 0.0;  // 1: water on the floors
uniform sampler2D picture : source_color, filter_linear_mipmap;  // of a print
uniform float grime = 1.0;  // how dirty the place is
varying vec2 at;
varying vec3 spot;
varying flat float stuff;
varying flat vec3 side;  // which way the face looks, before the model turns
varying flat vec2 shift;  // two pieces next to each other don't show the same stains
varying vec4 edge;  // where on its face (tiles from the middle), and half the size of that face (0: no edges)
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float grain(vec3 x) {  // smooth noise, 0 to 1
	if (PLAIN) { return 0.5; }
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
MOVE_OF
void vertex() {
	spot = VERTEX;
	MOVE
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = mat3(MODEL_MATRIX) * NORMAL;
	at = w.xz;
	stuff = UV.x;
	side = NORMAL;
	edge = CUSTOM0;
	if (edge.w < 0.0) { spot = edge.xyz; }  // a mesh on bones: where the point is at rest
	shift = edge.z > 0.0 ? fract(COLOR.rg * 91.7 + NORMAL.xy * 0.37 + edge.zw * 3.1) * 4.0 : vec2(0.0);
	if (UV.y > 0.5) { at += normalize(n + vec3(0.0001)).xz * 0.3; }  // a wall is seen from in front of it
	if (!OUTPUT_IS_SRGB) { COLOR.rgb = pow(COLOR.rgb, vec3(2.2)); }
}
void fragment() {
	float seen = max(lit, smoothstep(0.25, 0.75, texture(sight, at / map).r));
	ALBEDO = COLOR.rgb * tint * seen;
	%s
}"

## The Banshee's pieces bend (BansheeMoves says how much): the robe and the hair along a chain of points, the arms at the
## elbow, the wrist and the knuckles, the jaw. `piece`: 0 body, 1 head, 2 and 3 arms; 4 is the Death's robe (Shroud), that
## hangs from its belt: `elbow` is the height of the belt and how long the robe is
const VEIL := "
uniform int piece = 0;
uniform vec3 drag_a = vec3(0.0);  // how far from its place each third of the chain is
uniform vec3 drag_b = vec3(0.0);
uniform vec3 drag_c = vec3(0.0);
uniform float wind = 0.0;
uniform float clock = 0.0;
uniform vec3 elbow = vec3(0.0);
uniform vec3 wrist = vec3(0.0);
uniform vec3 knuckle = vec3(0.0);
uniform vec3 bends = vec3(0.0);
uniform float side_ = 1.0;
uniform vec3 mouth = vec3(0.0);
uniform vec3 jaw = vec3(0.0);
uniform float mouth_w = 0.02;
uniform float open = 0.0;
vec3 along(float t) {  // a smooth curve through the chain's points
	float a = 1.0 / 3.0;
	float b = 2.0 / 3.0;
	return drag_a * 13.5 * t * (t - b) * (t - 1.0) - drag_b * 13.5 * t * (t - a) * (t - 1.0) + drag_c * 4.5 * t * (t - a) * (t - b);
}
vec3 pitch(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }
vec3 roll(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }
void hinge(inout vec3 v, inout vec3 n, vec3 at_, float a) { v = at_ + pitch(v - at_, a); n = pitch(n, a); }
void veil(inout vec3 v, inout vec3 n, float made) {
	bool cloth = made < 0.06;
	bool hair = made > 0.06 && made < 0.2;
	if (piece == 0) {
		float t = clamp(-v.y / 1.0, 0.0, 1.05);
		vec3 o = along(t);
		if (cloth) {
			vec2 out_ = normalize(v.xz + vec2(0.0001));
			o *= 1.0 + 0.22 * max(0.0, dot(out_, normalize(o.xz + vec2(0.0001)))) * t;  // what trails is blown further
			float a = atan(v.x, v.z);
			float w = sin(v.y * 6.5 + clock * (2.6 + 5.0 * wind) + a * 2.0) + 0.5 * sin(v.y * 13.0 + clock * (4.1 + 9.0 * wind) - a * 5.0);
			v.xz += out_ * w * t * (0.012 + 0.045 * wind);
		} else {  // her legs dangle, one after the other
			v.z += sin(clock * 1.3 + (v.x > 0.0 ? 0.0 : 2.2)) * 0.035 * t * t;
		}
		v += o;
	} else if (piece == 1) {
		if (hair) {
			float t = clamp((0.10 - v.y) / 0.66, 0.0, 1.1);
			vec3 o = along(t);
			if (v.z > 0.03) { o.z *= o.z < 0.0 ? 0.12 : 1.0; } else { o.z *= o.z > 0.0 ? 0.12 : 1.0; }  // not through her face, nor her back
			o.x *= o.x * v.x < 0.0 ? 0.45 : 1.0;
			float a = floor(atan(v.x, v.z) * 7.0);  // lock by lock
			float w = clock * (1.7 + 6.0 * wind) + v.y * 7.0;
			v += o * (0.86 + 0.28 * fract(a * 0.37)) + vec3(sin(w + a * 1.9), 0.0, cos(w * 0.9 + a * 2.7)) * t * (0.007 + 0.035 * wind);
		} else {
			float x = abs(v.x - mouth.x) / mouth_w;
			float soft = mix(0.0012, 0.045, smoothstep(0.75, 1.7, x));
			float k = smoothstep(-soft, soft, mouth.y - v.y) * smoothstep(jaw.z - 0.045, jaw.z + 0.03, v.z) * smoothstep(-0.13, -0.075, v.y - mouth.y);
			hinge(v, n, jaw, open * k);
		}
	} else if (piece == 4) {
		float t = clamp((elbow.x - v.y) / elbow.y, 0.0, 1.1);
		if (cloth && t > 0.0) {
			vec2 out_ = normalize(v.xz + vec2(0.0001));
			vec3 o = along(t) * (1.0 + 0.25 * dot(out_, normalize(drag_c.xz + vec2(0.0001))) * t);  // what trails is blown further
			float a = atan(v.x, v.z);
			float w = sin(v.y * 5.0 + clock * (2.0 + 4.0 * wind) + a * 2.0) + 0.5 * sin(v.y * 11.0 + clock * (3.3 + 7.0 * wind) - a * 5.0);
			v.xz += out_ * w * t * t * (0.018 + 0.040 * wind);
			v += o;
		}
	} else {
		float fall = v.y;
		float fingers = smoothstep(knuckle.y + 0.03, knuckle.y - 0.05, fall);
		vec3 q = v - knuckle;
		float a = -bends.z * side_ * fingers;
		v = knuckle + roll(q, a);
		n = roll(n, a);
		hinge(v, n, wrist, -bends.y * smoothstep(wrist.y + 0.045, wrist.y - 0.045, fall));
		hinge(v, n, elbow, -bends.x * smoothstep(elbow.y + 0.07, elbow.y - 0.07, fall));
		if (cloth) { v += n * sin(fall * 21.0 + clock * 3.1 + v.x * 14.0) * 0.007 * smoothstep(0.0, -0.4, fall); }
	}
}"

## The monsters. The colour's alpha says what a face is made of: 0 cloth (.04: velvet), .3 bone, .6 flesh (.68: a horse's coat), .8 enamel and gold (never rusty),
## 1 steel (tools/models/real.py, smith.py)
const BEAST := "float is_steel = step(0.9, COLOR.a);
	float is_clean = step(0.74, COLOR.a) * (1.0 - is_steel);
	float calm = max(max(is_clean, step(0.02, COLOR.a) * step(COLOR.a, 0.08)), step(0.64, COLOR.a) * step(COLOR.a, 0.74));  // well kept: few stains
	float is_flesh = step(0.45, COLOR.a) * (1.0 - is_steel - is_clean);
	float is_bone = step(0.2, COLOR.a) * (1.0 - step(0.45, COLOR.a));
	float fine = grain(spot * 62.0);
	float broad = grain(spot * 15.0);
	float vein = smoothstep(0.88, 1.0, 1.0 - abs(2.0 * grain(spot * 6.5 + 3.0) - 1.0)) * smoothstep(0.35, 0.65, grain(spot * 3.1));
	ALBEDO *= mix(0.66 + 0.34 * broad + 0.34 * fine, 0.92 + 0.14 * broad, calm);
	ALBEDO *= mix(vec3(1.0), vec3(0.55, 0.36, 0.42), vein * is_flesh * 0.65 * (1.0 - calm));
	ALBEDO = mix(ALBEDO, vec3(0.13, 0.055, 0.02) * seen, is_steel * smoothstep(0.62, 0.80, broad) * 0.55);
	METALLIC = 0.35 * is_steel + 0.12 * is_clean;
	SPECULAR = (0.10 + 0.18 * is_bone + 0.30 * is_flesh + 0.45 * is_steel + 0.55 * is_clean) * seen;
	ROUGHNESS = 0.80 - 0.25 * is_bone - (0.36 - 0.24 * fine) * is_flesh - (0.44 - 0.25 * broad) * is_steel - 0.50 * is_clean;"

## What the maps are made of, per material (PLAIN to RUBBER): how much it shines, how rough, how deep its relief, how much
## metal; how strongly what's underneath shows, and its colour
const MADE_OF := "
	const float SHINE[13] = float[13](0.0, 0.45, 0.60, 0.20, 0.10, 0.03, 0.60, 0.03, 0.70, 0.10, 0.40, 0.12, 0.35);
	const float ROUGH[13] = float[13](1.0, 0.46, 0.42, 0.62, 0.90, 1.0, 0.30, 1.0, 0.28, 0.92, 0.55, 0.90, 0.55);
	const float DEEP[13] = float[13](0.0, 1.0, 1.0, 1.3, 1.2, 1.1, 0.8, 1.3, 1.2, 1.3, 1.3, 1.3, 1.0);
	const float METAL[13] = float[13](0.0, 0.10, 0.30, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.25, 0.0, 0.0);
	const float SHOWS[13] = float[13](0.0, 0.65, 0.42, 0.7, 0.45, 0.35, 0.5, 0.15, 0.35, 0.6, 0.45, 0.45, 0.4);
	const vec3 UNDER[13] = vec3[13](vec3(0.0), vec3(0.20, 0.17, 0.15), vec3(0.20, 0.075, 0.025), vec3(0.03, 0.016, 0.008), vec3(0.025), vec3(0.09, 0.065, 0.035),
		vec3(0.05, 0.045, 0.035), vec3(0.03, 0.022, 0.014), vec3(0.22, 0.08, 0.30), vec3(0.012), vec3(0.17, 0.075, 0.03), vec3(0.02), vec3(0.16, 0.15, 0.14));
	int m = int(stuff + 0.5);
	vec3 n = NORMAL;
	float rough = 1.0;
	float shine = 0.0;
	bool there = m > 0 && seen > 0.003;  // nothing to work out where it's black, which is most of the screen
	if (there) {
		bool own = edge.z > 0.0;
		bool up = abs(side.y) > max(abs(side.x), abs(side.z));
		vec2 p = up ? spot.xz : (abs(side.x) > abs(side.z) ? spot.zy : spot.xy);
		vec2 far = vec2(1.0);  // from the edges of the face
		vec3 to_u = vec3(0.0);
		vec3 to_v = vec3(0.0);
		if (own) {
			p = edge.xy;
			far = edge.zw - abs(edge.xy);
		}
		if (!PLAIN) {  // the directions p goes, as the camera sees them
			vec3 a = dFdx(VERTEX);
			vec3 b = dFdy(VERTEX);
			vec2 pa = dFdx(p);
			vec2 pb = dFdy(p);
			vec3 bn = cross(b, n);
			vec3 an = cross(n, a);
			to_u = bn * pa.x + an * pb.x;
			to_v = bn * pa.y + an * pb.y;
			float k = inversesqrt(max(max(dot(to_u, to_u), dot(to_v, to_v)), 1e-12));
			to_u *= k;
			to_v *= k;
		}
		bool turned = m == 3 && (own ? edge.w > edge.z : false);  // the grain runs along the plank
		vec2 q = (turned ? p.yx : p) + shift;
		vec4 t = texture(surfaces, vec3(q * 0.25, float(m)));
		vec4 big = texture(surfaces, vec3(up ? spot.xz * 0.055 : vec2((spot.x + spot.z) * 0.13, spot.y * 0.03 + spot.x * 0.011), 0.0));
		t.a = max(t.a * 1.232 - 0.232, 0.0);  // see tools/make_surfaces.py
		float near = min(far.x, far.y);
		big.rg *= grime;
		float under = t.a * SHOWS[m] * grime;
		bool metal = m == 1 || m == 2 || m == 10;
		ALBEDO *= 1.29 + (t.r * 2.0 - 1.0) * 1.15;
		ALBEDO = mix(ALBEDO, UNDER[m] * seen, under);
		if (metal) { ALBEDO = mix(ALBEDO, vec3(0.17, 0.065, 0.022) * (0.6 + 0.8 * t.r) * seen, big.g * 0.5); }
		ALBEDO *= 1.0 - (up ? 0.32 : 0.24) * big.r;
		float px = max(fwidth(p.x), fwidth(p.y));  // size of a pixel there: what's finer than it is left out
		float crisp = clamp(1.6 - px * 34.0, 0.0, 1.0);
		if (own) {  // rubbed along its edges
			float rub = smoothstep(0.042, 0.0, near + (t.r - 0.5) * 0.10 + big.r * 0.02) * step(0.05, min(edge.z, edge.w));
			ALBEDO = mix(ALBEDO, metal ? vec3(0.32, 0.31, 0.30) * seen : ALBEDO * 1.7, rub * (0.25 + 0.33 * crisp));
		}
		rough = clamp(ROUGH[m] + 0.35 * under + 0.25 * big.r * (1.0 - ROUGH[m]) - (t.r - 0.5) * 0.3, 0.08, 1.0);
		shine = SHINE[m] * (1.0 - 0.6 * under);
		if (!PLAIN) {
			vec2 lean = (vec2(t.g, t.b) * 2.0 - 1.0) * DEEP[m];
			if (turned) { lean = lean.yx; }
			WET
			n += to_u * lean.x + to_v * lean.y;
			if (own) {  // its edges are rounded
				vec2 round_ = min(vec2(0.035), edge.zw * 0.35);
				vec2 bend = smoothstep(round_, vec2(0.0), far) * sign(edge.xy);
				n += (to_u * bend.x + to_v * bend.y) * 0.7 * crisp;
				shine *= 1.0 - 0.7 * max(abs(bend.x), abs(bend.y));
			}
			n = normalize(n);
		}
	}
	NORMAL = n;
	METALLIC = METAL[m];
	SPECULAR = shine * seen;"
const GROUND := MADE_OF + "
	ROUGHNESS = rough;
	if (there) {
		float hidden = texture(shade, at / map).r;
		ALBEDO *= 1.0 - 0.6 * smoothstep(0.08, 0.95, hidden);
		if (side.y > 0.5) { ALBEDO *= edge.z > 0.0 ? mix(0.60, 1.0, smoothstep(0.0, 0.055, min(edge.z - abs(edge.x), edge.w - abs(edge.y)))) : 1.0; }
		else { ALBEDO *= mix(0.62, 1.0, smoothstep(0.0, 0.6, spot.y)) * mix(1.0, 0.75, smoothstep(1.6, 3.2, spot.y)); }
	}"
const THING := MADE_OF + "
	ROUGHNESS = m > 0 ? clamp(rough, 0.3, 0.75) : 0.45;  // how far the light wraps around, too
	if (m > 0) { ALBEDO *= mix(0.55, 1.0, smoothstep(0.0, 0.45, spot.y)); }"
const DAMP := "if (up) {  // puddles
				float pool = smoothstep(0.55, 0.85, big.b) * step(0.5, damp);
				ALBEDO *= 1.0 - 0.30 * pool;
				lean *= 1.0 - 0.97 * pool;
				crisp *= 1.0 - pool;
				rough = mix(rough, 0.16, pool);
				shine = mix(shine, 0.7, pool);
			}"
const KINDS := {
	"ground": ["diffuse_lambert, specular_schlick_ggx", GROUND],
	"thing": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled", THING],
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
	"gilded": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled",  # held by Gold's chain: gold all over, whatever its own colours
		BEAST + "
	float gilt = 0.30 + 1.25 * dot(COLOR.rgb, vec3(0.35, 0.45, 0.2));
	ALBEDO = vec3(1.0, 0.60, 0.12) * min(gilt, 0.85) * seen; METALLIC = 0.35; ROUGHNESS = 0.42; SPECULAR = 0.6 * seen;"],
	"veil": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled", BEAST],
	"veil_gilded": ["diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled", BEAST + "
	float gilt = 0.30 + 1.25 * dot(COLOR.rgb, vec3(0.35, 0.45, 0.2));
	ALBEDO = vec3(1.0, 0.60, 0.12) * min(gilt, 0.85) * seen; METALLIC = 0.35; ROUGHNESS = 0.42; SPECULAR = 0.6 * seen;"],
	"veil_flash": ["unshaded", "ALBEDO = vec3(0.34, 0.34, 0.36) * seen;"],
	"print": ["diffuse_lambert_wrap, specular_disabled, shadows_disabled",  # paper on a wall
		"ALBEDO = texture(picture, vec2(edge.x / edge.z, -edge.y / edge.w) * 0.5 + 0.5).rgb * 0.62 * seen; ROUGHNESS = 0.8;"],
	"flash": ["unshaded", "ALBEDO = vec3(0.34, 0.34, 0.36) * seen;"],  # just hurt: grey, not white, so that it doesn't dazzle
	"ghost_thing": ["diffuse_lambert_wrap, specular_disabled, shadows_disabled, depth_draw_always", "ROUGHNESS = 0.45; ALPHA = 0.35;"],
	"ghost_glow": ["unshaded", "ALPHA = 0.5;"],
}
const UPWARD: PackedVector3Array = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
const SURFACES := ["thing", "glow", "ground"]

static var _shaders: Dictionary = {}
static var _mats: Dictionary = {}  ## "kind tint" -> ShaderMaterial, kept for good: Godot forgets unused shaders
static var _cache: Dictionary = {}  ## primitive -> its triangles
static var _edges: Dictionary = {}  ## size of a box -> where each of its corners is on its face (`edge` in the shader)
static var _surfaces: Texture2DArray
static var _shade: Texture2D
static var _damp := 0.0
static var _grime := 1.0
static var _sight: Texture2D
static var _map := Vector2.ONE
static var _lit := 0.0
static var _plain := false

var wall := false  ## what is added is part of a wall
var top := INF  ## nothing is added above this height
var ground := false  ## what is added is floor or wall
var stuff := -1  ## what's added is made of this (-1: guessed from its colour)
var seamless := false  ## floor tiles run into one another
var _v := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _n := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var _c := [PackedColorArray(), PackedColorArray(), PackedColorArray()]
var _u := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
var _e := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]


static func _code(kind: String) -> String:
	var code: String = (CODE % KINDS[kind]).replace("WET", DAMP if kind == "ground" else "")
	var bends := kind.begins_with("veil")
	code = code.replace("MOVE_OF", VEIL if bends else "").replace("MOVE", "veil(VERTEX, NORMAL, COLOR.a);" if bends else "")
	if not _plain:
		return code
	if kind in ["ground", "thing"]:
		code = code.replace("specular_schlick_ggx", "specular_disabled")
	return code.replace("PLAIN = false", "PLAIN = true")


## Low graphics: no stains, no relief, no shine on the maps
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
		if kind in ["ground", "thing"]:
			m.set_shader_parameter("surfaces", surfaces())
			m.set_shader_parameter("shade", _shade)
			m.set_shader_parameter("damp", _damp)
			m.set_shader_parameter("grime", _grime)
		_mats[key] = m
	return _mats[key]


## a material of the Banshee's: kept like the others, one for each of her pieces
static func veil(kind: String, piece: int) -> ShaderMaterial:
	var key := "%s:%d" % [kind, piece]
	if not _mats.has(key):
		var m := mat(kind).duplicate() as ShaderMaterial
		m.set_shader_parameter("piece", piece)
		_mats[key] = m
	return _mats[key]


## a material with a shader of its own, that also needs to know what the player sees (Patches)
static func own(key: String, shader: Shader) -> ShaderMaterial:
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader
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


## the materials: the squares of surfaces.png as layers of one texture
static func surfaces() -> Texture2DArray:
	if not _surfaces:
		var sheet := (load("res://assets/textures/surfaces.png") as Texture2D).get_image()
		var side := sheet.get_width()
		var all: Array[Image] = []
		for i in sheet.get_height() / side:
			var one := sheet.get_region(Rect2i(0, i * side, side, side))
			one.generate_mipmaps()
			all.append(one)
		_surfaces = Texture2DArray.new()
		_surfaces.create_from_images(all)
	return _surfaces


## the area's map of what stands where, whether its floors are damp and how dirty it is (1: as dirty as it gets)
static func set_shade(t: Texture2D, damp: bool, grime: float = 1.0) -> void:
	_shade = t
	_damp = float(damp)
	_grime = grime
	for key: String in _mats:
		if key.begins_with("ground") or key.begins_with("thing"):
			(_mats[key] as ShaderMaterial).set_shader_parameter("shade", t)
			(_mats[key] as ShaderMaterial).set_shader_parameter("damp", _damp)
			(_mats[key] as ShaderMaterial).set_shader_parameter("grime", _grime)


static func set_lit(k: float) -> void:
	if k == _lit:
		return
	_lit = k
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("lit", k)


## a primitive mesh, unindexed: [its corners, the way they look]
static func shape(key: String, make: Callable, smooth: bool = false) -> Array:
	if not _cache.has(key):
		var a: Array = (make.call() as PrimitiveMesh).get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var out := PackedVector3Array()
		var way := PackedVector3Array()
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, index.size(), 3):
			var p := v[index[i]]
			var q := v[index[i + 1]]
			var r := v[index[i + 2]]
			var flat := (r - p).cross(q - p)
			if flat.length_squared() < 1e-12:
				continue
			for k in 3:
				out.append(v[index[i + k]])
				way.append(n[index[i + k]] if smooth else flat.normalized())
		_cache[key] = [out, way]
	return _cache[key]


## what something of this colour is probably made of
static func guess(c: Color) -> int:
	var s := c.s
	if c.r > .2 and c.g < c.r * .3 and c.b < c.r * .3 and c.v < .5:
		return RUBBER  # blood, leather
	if s < .30:
		return GLAZE if c.v > .66 else (STEEL if c.v > .13 else RUBBER)
	if c.h > .03 and c.h < .13 and c.v < .5:
		return WOOD
	return PAINT


## many corners at once: `own`: `edge` for each of them (empty: none)
func _lay(v: PackedVector3Array, n: PackedVector3Array, col: Color, glows: bool, own: PackedFloat32Array) -> void:
	var s := 1 if glows else (2 if ground else 0)
	var made := 0 if glows else (stuff if stuff >= 0 else guess(col))
	if top < INF:
		var kept := PackedVector3Array()  # what the top flattens is left out
		var way := PackedVector3Array()
		var rest := PackedFloat32Array()
		for i in range(0, v.size(), 3):
			var t := [v[i], v[i + 1], v[i + 2]]
			for k in 3:
				t[k].y = minf(t[k].y, top)
			if ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).length_squared() < 1e-10:
				continue
			for k in 3:
				kept.append(t[k])
				way.append(n[i + k])
			if not own.is_empty():
				rest.append_array(own.slice(i * 4, i * 4 + 12))
		v = kept
		n = way
		own = rest
	var many := v.size()
	var c := PackedColorArray()
	c.resize(many)
	c.fill(col)
	var u := PackedVector2Array()
	u.resize(many)
	u.fill(Vector2(made, float(wall)))
	if own.is_empty():
		own.resize(many * 4)
	_v[s].append_array(v)
	_n[s].append_array(n)
	_c[s].append_array(c)
	_u[s].append_array(u)
	_e[s].append_array(own)


func _put(what: Array, xf: Transform3D, col: Color, glows: bool, own: PackedFloat32Array = PackedFloat32Array()) -> void:
	_lay(xf * (what[0] as PackedVector3Array), Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (what[1] as PackedVector3Array), col, glows, own)


## any triangles
func add(t: PackedVector3Array, xf: Transform3D, col: Color, glows: bool = false, own: PackedFloat32Array = PackedFloat32Array()) -> void:
	var v: PackedVector3Array = xf * t
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, v.size(), 3):
		var way := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		n[i] = way
		n[i + 1] = way
		n[i + 2] = way
	_lay(v, n, col, glows, own)


static func _xf(pos: Vector3, rot: Vector3, scl: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(scl), pos)


func box(dim: Vector3, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, glows: bool = false) -> void:
	var b := shape("box", func() -> Mesh: return BoxMesh.new())
	if not _edges.has(dim):
		if _edges.size() > 6000:
			_edges.clear()
		var own := PackedFloat32Array()
		for i in 36:
			var p: Vector3 = b[0][i] * dim
			var n: Vector3 = b[1][i].abs()
			if n.y > .5:
				own.append_array([p.x, p.z, dim.x / 2, dim.z / 2])
			elif n.x > .5:
				own.append_array([p.z, p.y, dim.z / 2, dim.y / 2])
			else:
				own.append_array([p.x, p.y, dim.x / 2, dim.y / 2])
		_edges[dim] = own
	_put(b, _xf(pos, rot, dim), col, glows, _edges[dim])


## a flat shape with four corners, seen from the `way` side
func face(p: Array[Vector3], way: Vector3, col: Color) -> void:
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(way) < 0.0:
		p.reverse()
	add(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]), Transform3D.IDENTITY, col)


func prism(dim: Vector3, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	_put(shape("prism", func() -> Mesh: return PrismMesh.new()), _xf(pos, rot, dim), col, false)


func ball(r: float, col: Color, pos: Vector3, scl: Vector3 = Vector3.ONE, seg: int = 8, glows: bool = false) -> void:
	if r * maxf(scl.x, scl.z) > .15 and seg > 5:  # big ones are rounder
		seg += 4
	_put(shape("ball%d" % seg, func() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = seg
		s.rings = maxi(3, seg / 2)
		return s, true), _xf(pos, Vector3.ZERO, scl * r), col, glows)


func cyl(r_top: float, bottom: float, h: float, col: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, seg: int = 6,
		glows: bool = false) -> void:
	if maxf(r_top, bottom) > .12 and seg > 5:
		seg += seg / 2
	_put(_tube(r_top, bottom, seg), _xf(pos, rot, Vector3(1, h, 1)), col, glows)


static func _tube(r_top: float, bottom: float, seg: int) -> Array:
	return shape("cyl%.3f/%.3f/%d" % [r_top, bottom, seg], func() -> Mesh:
		var s := CylinderMesh.new()
		s.top_radius = r_top
		s.bottom_radius = bottom
		s.height = 1.0
		s.radial_segments = seg
		s.rings = 0
		return s, seg > 4)


## a tapered stick from a to b
func limb(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg: int = 6, glows: bool = false) -> void:
	var up := (b - a).normalized()
	var q := Quaternion(Vector3.UP, up) if up.y > -.999 else Quaternion(Vector3.RIGHT, PI)
	_put(_tube(rb, ra, seg), Transform3D(Basis(q) * Basis.from_scale(Vector3(1, a.distance_to(b), 1)), (a + b) / 2.0), col, glows)


## a flat hoop facing +Z, made of `seg` sticks
func hoop(r: float, thick: float, col: Color, pos: Vector3, scl: Vector2 = Vector2.ONE, seg: int = 10, glows: bool = false) -> void:
	for i in seg:
		var a := TAU * i / seg
		var c := TAU * (i + 1) / seg
		limb(pos + Vector3(cos(a) * r * scl.x, sin(a) * r * scl.y, 0), pos + Vector3(cos(c) * r * scl.x, sin(c) * r * scl.y, 0), thick, thick, col, 4, glows)


## a flat floor tile
func quad(x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	var w := (x1 - x0) / 2
	var d := (z1 - z0) / 2
	_lay(PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]), UPWARD, col, false,
		PackedFloat32Array() if seamless else PackedFloat32Array([-w, -d, w, d, w, -d, w, d, w, d, w, d, -w, -d, w, d, w, d, w, d, -w, d, w, d]))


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
		c[i] = c[i].lerp(sand, clampf(.62 * maxf(0.0, n[i].normalized().y) + .42 - v[i].y * .3, .12, .68))
	_c[0] = c


## everything another Bake holds, moved
func merge(o: Bake, xf: Transform3D) -> void:
	for s in 3:
		_v[s].append_array(xf * (o._v[s] as PackedVector3Array))
		_n[s].append_array(Transform3D(xf.basis, Vector3.ZERO) * (o._n[s] as PackedVector3Array))
		_c[s].append_array(o._c[s])
		_u[s].append_array(o._u[s])
		_e[s].append_array(o._e[s])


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
		if s != 1:
			a[Mesh.ARRAY_CUSTOM0] = _e[s]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if s != 1 else 0)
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
			elif look in ["aglow", "gilded"] and kind != "glow":
				m.set_surface_override_material(i, mat(look, tint))
			else:
				m.set_surface_override_material(i, null if tint == Color.WHITE or kind == "glow" else mat(kind, tint))
