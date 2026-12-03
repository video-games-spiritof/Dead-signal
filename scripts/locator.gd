class_name LocatorPath
extends Node2D
## Dead Space style locator: a glowing trail on the floor toward the nearest offline terminal.

const LIFE := 4.0

var points := PackedVector2Array()
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - clampf((_t - LIFE + 1.0), 0.0, 1.0)
	var head := _t * 40.0  # pulse travelling along the path
	for i in range(1, points.size()):
		var p := points[i]
		var pulse := clampf(1.0 - absf(float(i) - fmod(head, float(points.size()) + 8.0)) / 6.0, 0.0, 1.0)
		var a := (0.35 + 0.65 * pulse) * fade
		var c := Color(0.35, 0.9, 1.0, a)
		draw_line(points[i - 1], p, Color(c, a * 0.5), 1.0)
		if i % 2 == 0:
			draw_circle(p, 1.5 + pulse, c)
	if points.size() > 0:
		var end := points[points.size() - 1]
		draw_arc(end, 8.0 + sin(_t * 6.0) * 2.0, 0.0, TAU, 20, Color(0.35, 0.9, 1.0, fade), 1.5)
