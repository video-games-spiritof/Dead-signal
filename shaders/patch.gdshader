shader_type spatial;
// What lies on the floor and hurts: scorched ground under flames, pools of poison, slime, rotten grain (scripts/view/patches.gd).
// One quad each, wider than the patch: a little light spills around it.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D sight : filter_linear, repeat_disable;  // black where the player can't see, like everything else (Bake)
uniform vec2 map;
uniform float lit = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0;  // stops with the game, unlike TIME

varying vec2 at;     // on the floor, in tiles
varying vec2 here;   // from the middle of the patch, in tiles
varying flat vec4 own;  // radius in tiles, how much of it is there (0 to 1), what it is (Patches.FIRE...), seed
varying flat vec3 tone;

const float FIRE = 0.0;
const float GRAIN = 2.0;
const float ICE = 3.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

void vertex() {
	own = INSTANCE_CUSTOM;
	tone = COLOR.rgb;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w.xz;
	here = at - MODEL_MATRIX[3].xz;
}

// bubbles rising in a grid of cells: x how bright, y how opaque
vec2 bubbles(vec2 p, float size, float deep) {
	vec2 cell = floor(p / size);
	float h = hash(cell + 3.0);
	float speed = 0.22 + 0.3 * hash(cell + 11.0);
	float beat = clock * speed + h * 7.0;
	float k = fract(beat);
	float turn = floor(beat);  // somewhere else in its cell each time
	vec2 mid = 0.32 + 0.36 * vec2(hash(cell + turn * 1.7), hash(cell + turn * 2.3 + 5.0));
	vec2 v = p / size - cell - mid;
	float d = length(v);
	float big = (0.15 + 0.17 * h) * smoothstep(0.0, 0.75, k);
	float there = step(0.45, hash(cell + turn + 20.0)) * smoothstep(0.10, 0.22, deep);
	if (k < 0.86) {
		float body = smoothstep(big, big - 0.05, d);
		float rim = smoothstep(0.07, 0.0, abs(d - big + 0.05)) * smoothstep(0.04, 0.12, big);
		float glint = smoothstep(0.085, 0.03, length(v + big * vec2(0.35, 0.40)));
		return vec2(rim * 0.75 + glint * 1.4 * step(0.08, big), body) * there;
	}
	float pop = (k - 0.86) / 0.14;  // it bursts: a ring that widens and fades
	float ring = smoothstep(0.05, 0.0, abs(d - big * (1.0 + pop * 0.6)));
	return vec2(ring * 0.5 * (1.0 - pop), 0.0) * there;
}

void fragment() {
	float seen = max(lit, smoothstep(0.25, 0.75, texture(sight, at / map).r));
	float there = own.y;
	float far = length(here);
	if (seen * there < 0.004 || far > own.x + 1.1) { discard; }
	vec4 slow = texture(noise, at * 0.16 + own.w);
	float ragged = (slow.r - 0.5) * min(0.42, own.x * 0.40);
	float deep = own.x - far + ragged;  // tiles from its edge, inwards
	vec3 light = vec3(0.0);
	float cover = 0.0;
	if (own.z < FIRE + 0.5) {
		// burnt floor, embers breathing in its cracks, and a burning edge
		vec4 fine = texture(noise, at * 0.62 + 0.3);
		float veins = pow(1.0 - abs(2.0 * fine.r - 1.0), 7.0);
		float breath = 0.45 + 0.55 * texture(noise, at * 0.13 + vec2(clock * 0.05, clock * 0.035)).g;
		float inside = smoothstep(-0.02, 0.16, deep);
		cover = inside * (0.80 + 0.18 * fine.g);
		vec3 hot = mix(tone, vec3(1.0, 0.78, 0.36), 0.35);
		float alive = smoothstep(0.42, 0.72, texture(noise, at * 0.21 + vec2(0.4, clock * 0.02)).b + 0.10 * breath);  // most of it is cold
		light = mix(tone * vec3(0.8, 0.5, 0.4), hot, alive) * veins * (0.10 + 0.75 * alive) * breath * inside;
		light += tone * vec3(0.30, 0.16, 0.10) * alive * inside * (0.4 + 0.6 * fine.g);
		float lip = smoothstep(-0.05, 0.03, deep) * smoothstep(0.17, 0.05, deep);
		light += mix(tone, hot, fine.b) * lip * (0.12 + 0.85 * smoothstep(0.35, 0.7, fine.b));
		light += tone * 0.20 * smoothstep(-0.9, 0.5, deep) * smoothstep(-0.9, 0.0, own.x - far) * breath * 1.3;
	} else if (own.z < GRAIN - 0.5) {
		// a thick liquid: dark in the middle, bright at its edge, slowly turning
		vec2 flow = vec2(clock * 0.018, -clock * 0.013);
		vec2 warp = texture(noise, at * 0.11 + flow).rg - 0.5;
		vec2 q = at * 0.17 + warp * 0.30 + flow;
		float h0 = texture(noise, q).r;
		vec2 lean = vec2(texture(noise, q + vec2(0.02, 0.0)).r, texture(noise, q + vec2(0.0, 0.02)).r) - h0;
		float inside = smoothstep(0.0, 0.05, deep);
		float shallow = 1.0 - smoothstep(0.0, 0.42, deep);
		vec3 dark = tone * tone * 0.16 + tone * 0.035;
		vec3 body = mix(dark, tone * 0.20, smoothstep(0.35, 0.75, h0));
		body = mix(body, tone * 0.36, shallow * shallow * 0.8);
		float shine = pow(smoothstep(0.02, 0.19, -lean.x * 0.7 - lean.y), 2.0) * inside;
		float brim = smoothstep(0.0, 0.05, deep) * smoothstep(0.14, 0.06, deep);
		vec2 out_ = here / max(far, 0.001);
		brim *= 0.45 + 0.75 * max(0.0, dot(out_, vec2(-0.55, -0.83)));  // its raised edge catches the light on one side
		vec2 b = bubbles(at + own.w * 9.0, 0.62, deep);
		vec2 s = bubbles(at.yx * 1.01 + 4.7 + own.w * 5.0, 0.36, deep);
		body = mix(body, tone * 0.40, b.y * 0.75);
		body = mix(body, tone * 0.38, s.y * 0.7);
		cover = inside * 0.93;
		light = body * cover + mix(tone, vec3(1.0), 0.45) * (shine * 0.30 + brim * 0.55) * inside + mix(tone, vec3(1.0), 0.3) * (b.x * 0.95 + s.x * 0.8) * inside;
		light += tone * 0.10 * smoothstep(-0.7, 0.0, deep) * (1.0 - inside);
	} else if (own.z > ICE - 0.5) {
		// a sheet of ice: clear and dark, cracked, with frost creeping in from its edge. No outline: a trail is many
		// of them on top of each other, and has to look like one
		float n1 = texture(noise, at * 0.30).r;
		vec4 fine = texture(noise, at * 0.85 + 0.17);
		float cracks = pow(1.0 - abs(2.0 * n1 - 1.0), 22.0) + 0.5 * pow(1.0 - abs(2.0 * texture(noise, at * 0.47 + 0.6).g - 1.0), 26.0);
		float inside = smoothstep(-0.06, 0.14, deep + (fine.r - 0.5) * 0.22);
		float frost = smoothstep(0.42, 0.75, fine.g * 0.6 + n1 * 0.25 + 0.38 * smoothstep(0.55, 0.0, deep));
		vec2 lean = vec2(texture(noise, at * 0.13 + vec2(0.02, 0.0)).b, texture(noise, at * 0.13 + vec2(0.0, 0.02)).b) - texture(noise, at * 0.13).b;
		float shine = pow(smoothstep(0.0, 0.13, -lean.x * 0.7 - lean.y), 2.0);
		vec3 pale = mix(tone, vec3(1.0), 0.45);
		vec3 body = tone * (0.10 + 0.10 * n1) + pale * (frost * 0.22 + shine * 0.18 + min(cracks, 1.0) * 0.20);
		cover = inside * (0.72 + 0.22 * frost);
		light = body * inside;
		light += tone * 0.05 * smoothstep(-0.6, 0.1, deep) * (1.0 - inside);
	} else {
		// rotten grain, spilled and mouldy
		vec2 g = at * 7.0 + (slow.gb - 0.5) * 3.0;
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 v = fract(g) - 0.5 - (vec2(h, hash(cell + 9.0)) - 0.5) * 0.35;
		float a = h * 6.28;
		v = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
		float seed = smoothstep(0.50, 0.40, length(v * vec2(1.0, 1.55)));
		float thick = smoothstep(0.0, 0.55, deep);
		float inside = smoothstep(-0.02, 0.05, deep);
		seed *= step(h, 0.30 + 0.70 * thick) * inside;
		float mould = smoothstep(0.50, 0.66, slow.b);
		vec3 husk = mix(tone * (0.40 + 0.50 * hash(cell + 2.0)), vec3(0.22, 0.27, 0.13), mould * 0.7);
		husk *= 0.75 + 0.5 * smoothstep(0.25, -0.3, v.y);
		cover = inside * mix(0.55 + 0.35 * thick, 0.97, seed);
		light = mix(tone * 0.16, husk, seed) * cover;
		light += tone * 0.30 * smoothstep(-0.03, 0.03, deep) * smoothstep(0.10, 0.04, deep);
	}
	ALBEDO = light * seen * there;
	ALPHA = cover * there * seen;
}
