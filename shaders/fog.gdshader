shader_type canvas_item;
// Screen-space overlay: drifting fog anchored to world space, vignette,
// film grain and a red pulse when hurt. Cheap value-noise fbm (3 octaves + 1 detail layer).

uniform vec2 cam_pos = vec2(0.0);
uniform vec2 view_size = vec2(426.0, 240.0);
uniform vec3 fog_color : source_color = vec3(0.32, 0.38, 0.36);
uniform float density = 0.30;
uniform float hurt = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {  // 3 octaves: cheap enough for old integrated GPUs
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 world = cam_pos + (UV - 0.5) * view_size;
	float t = TIME;
	float f = fbm(world * 0.011 + vec2(t * 0.05, t * 0.018));
	f += 0.3 * vnoise(world * 0.03 - vec2(t * 0.09, -t * 0.03));
	f = smoothstep(0.45, 1.05, f);
	float vig = smoothstep(0.38, 0.9, length((UV - 0.5) * vec2(1.25, 1.0)));
	float grain = hash(UV * 1000.0 + fract(t * 7.0) * 61.0) - 0.5;

	vec3 col = fog_color;
	float a = f * density;
	col = mix(col, vec3(0.0), vig);
	a = max(a, vig * 0.9);
	col = mix(col, vec3(0.55, 0.0, 0.02), hurt);
	a = max(a, hurt * (0.15 + 0.45 * vig));
	col += grain * 0.08;
	COLOR = vec4(col, clamp(a + abs(grain) * 0.05, 0.0, 1.0));
}
