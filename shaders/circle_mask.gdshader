shader_type canvas_item;
// Clips a Control's drawing to a circle (used by the minimap).

uniform vec2 center = vec2(42.0, 42.0);
uniform float radius = 42.0;
varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	if (distance(local_pos, center) > radius) {
		discard;
	}
}
