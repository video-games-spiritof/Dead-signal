shader_type spatial;
// The crystals standing in the Lich's ice (scripts/view/patches.gd): flat facets, clear at the foot, white at the tip.
render_mode unshaded, shadows_disabled;

uniform sampler2D sight : filter_linear, repeat_disable;
uniform vec2 map;
uniform float lit = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0;

varying vec3 spot;
varying flat vec3 tone;
varying flat float facet;
varying flat float seen;
varying flat float seed;

void vertex() {
	spot = VERTEX;
	tone = COLOR.rgb;
	seed = INSTANCE_CUSTOM.x;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	facet = clamp(dot(n, normalize(vec3(-0.55, 0.65, 0.45))), 0.0, 1.0);
	seen = max(lit, smoothstep(0.25, 0.75, textureLod(sight, MODEL_MATRIX[3].xz / map, 0.0).r));
}

void fragment() {
	float vein = texture(noise, vec2(spot.x * 0.35 + spot.z * 0.3 + seed, spot.y * 0.16 + seed * 3.0)).r;
	float white = smoothstep(0.45, 1.0, spot.y + (vein - 0.5) * 0.7);
	vec3 c = tone * (0.10 + 0.55 * facet * facet + 0.16 * vein);
	c = mix(c, mix(tone, vec3(1.0), 0.55) * (0.32 + 0.62 * facet), white * 0.75);
	float gleam = smoothstep(0.10, 0.0, abs(spot.y - fract(clock * 0.16 + seed) * 2.2 + 0.4));  // a slow glint climbs it
	c += mix(tone, vec3(1.0), 0.5) * gleam * facet * 0.30;
	ALBEDO = c * seen;
}
