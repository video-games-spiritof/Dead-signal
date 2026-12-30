shader_type spatial;
// Tongues of fire, the sparks above them and the fumes of poison (scripts/view/patches.gd): quads that face the camera.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 map;
uniform float lit = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0;

varying vec2 q;  // x from -1 to 1, y from 0 (foot) to 1
varying flat vec4 own;  // seed, how much of it is there, what it is (Patches.TONGUE...), free
varying flat vec3 tone;
varying flat float seen;

void vertex() {
	own = INSTANCE_CUSTOM;
	tone = COLOR.rgb;
	q = vec2(VERTEX.x * 2.0, VERTEX.y);
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + INV_VIEW_MATRIX[1].xyz * 0.45);  // leaning back a little: they'd look squat from above
	seen = max(lit, smoothstep(0.25, 0.75, textureLod(sight, foot.xz / map, 0.0).r));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(foot + right * VERTEX.x * size.x + up * VERTEX.y * size.y, 1.0)).xyz;
}

void fragment() {
	float there = own.y * seen;
	if (there < 0.004) { discard; }
	vec3 light = vec3(0.0);
	float cover = 0.0;
	if (own.z < 0.5) {  // a tongue of fire
		float t = clock * (0.75 + 0.25 * fract(own.x * 7.0)) + own.x * 13.0;
		float wide = texture(noise, vec2(q.x * 0.10 + own.x * 3.1, q.y * 0.22 - t * 0.42)).r - 0.5;
		float fine = texture(noise, vec2(q.x * 0.24 + own.x * 5.7, q.y * 0.42 - t * 0.85)).g - 0.5;
		float x = q.x + (wide * 1.7 + fine * 0.5) * q.y;
		float w = 0.60 * pow(1.0 - q.y, 0.75) * smoothstep(-0.12, 0.22, q.y);
		float body = 1.0 - abs(x) / max(w, 0.001);
		body += fine * 1.5 * (0.25 + q.y) - q.y * 0.12;
		float a = smoothstep(0.0, 0.30, body) * smoothstep(1.0, 0.80, q.y) * smoothstep(0.0, 0.20, q.y);
		float heat = clamp(body * 1.05 - q.y * 0.55, 0.0, 1.0);
		vec3 c = mix(tone * vec3(0.75, 0.32, 0.25), tone, smoothstep(0.0, 0.35, heat));
		c = mix(c, vec3(1.0, 0.72, 0.26), smoothstep(0.30, 0.70, heat) * own.w);
		c = mix(c, vec3(1.0, 0.93, 0.66), smoothstep(0.66, 1.0, heat) * own.w);
		light = c * a * 0.92;
		cover = a * 0.62;
	} else if (own.z < 1.5) {  // a spark
		float d = length(vec2(q.x, q.y * 2.0 - 1.0));
		light = mix(tone, vec3(1.0, 0.85, 0.5), 0.5) * smoothstep(1.0, 0.2, d);
	} else {  // fumes
		vec2 p = vec2(q.x, q.y * 2.0 - 1.0);
		float n = texture(noise, p * 0.13 + vec2(own.x * 3.3, own.x * 1.7 - clock * 0.05)).r;
		float a = smoothstep(1.0, 0.15, length(p) + (n - 0.5) * 1.3);
		cover = a * own.w;
		light = tone * (0.35 + 0.4 * n) * cover;
	}
	ALBEDO = light * there;
	ALPHA = cover * there;
}
