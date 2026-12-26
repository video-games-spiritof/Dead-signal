shader_type canvas_item;
// Over the 3D picture: vignette, film grain and a red pulse when hurt.
uniform float hurt = 0.0;
uniform float grainy = 1.0;  // 0: no grain

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float vig = smoothstep(0.42, 0.95, length((UV - 0.5) * vec2(1.25, 1.0)));
	float grain = grainy > 0.0 ? hash(floor(FRAGCOORD.xy / 2.0) + floor(TIME * 8.0) * 7.0) - 0.5 : 0.0;
	vec3 col = mix(vec3(0.0), vec3(0.55, 0.0, 0.02), hurt);
	float a = max(vig * 0.8, hurt * (0.15 + 0.45 * vig));
	COLOR = vec4(col + grain * 0.06, clamp(a + abs(grain) * 0.03, 0.0, 1.0));
}
