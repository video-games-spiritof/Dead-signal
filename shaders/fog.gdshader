shader_type canvas_item;
// Screen-space overlay: drifting fog anchored to world space, vignette,
// film grain and a red pulse when hurt.
// The fog noise is precomputed in a tileable texture (tools/gen_assets.py, fog_noise.png):
// R = 3-octave value-noise fbm, G = one detail layer, B = white noise for the grain. That's 3
// texture reads per pixel instead of 17 sin-based hashes, which matters on old integrated GPUs
// where this covers the whole screen.

uniform vec2 cam_pos = vec2(0.0);
uniform vec2 view_size = vec2(426.0, 240.0);
uniform vec3 fog_color : source_color = vec3(0.32, 0.38, 0.36);
uniform float density = 0.30;
uniform float hurt = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear;

const float CELLS = 8.0;  // lattice cells across the texture's base octave (see make_fog_noise)

void fragment() {
	vec2 world = cam_pos + (UV - 0.5) * view_size;
	float t = TIME;
	float f = texture(noise_tex, (world * 0.011 + vec2(t * 0.05, t * 0.018)) / CELLS).r;
	f += 0.3 * texture(noise_tex, (world * 0.03 - vec2(t * 0.09, -t * 0.03)) / CELLS).g;
	f = smoothstep(0.45, 1.05, f);
	float vig = smoothstep(0.38, 0.9, length((UV - 0.5) * vec2(1.25, 1.0)));
	// grain: one white-noise texel per screen pixel, jumping to a new spot ~7 times a second
	vec2 jump = floor(vec2(fract(t * 7.0) * 61.0, fract(t * 7.0 + 0.37) * 47.0)) * vec2(37.0, 59.0);
	float grain = texelFetch(noise_tex, ivec2(mod(FRAGCOORD.xy + jump, 256.0)), 0).b - 0.5;

	vec3 col = fog_color;
	float a = f * density;
	col = mix(col, vec3(0.0), vig);
	a = max(a, vig * 0.9);
	col = mix(col, vec3(0.55, 0.0, 0.02), hurt);
	a = max(a, hurt * (0.15 + 0.45 * vig));
	col += grain * 0.08;
	COLOR = vec4(col, clamp(a + abs(grain) * 0.05, 0.0, 1.0));
}
