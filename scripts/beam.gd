class_name Beam
extends Node2D
## Unlit wavering line between two points that fades out (a skeleton mage draining someone).

var a := Vector2.ZERO
var b := Vector2.ZERO
var color := Color(0.6, 0.9, 1.0)
var duration := 0.6
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := 1.0 - _t / duration
	var n := 8
	var side := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for i in n + 1:
		var f := float(i) / n
		var wobble := sin(f * PI) * sin(_t * 30.0 + f * 9.0) * 2.5
		pts.append(a.lerp(b, f) + side * wobble)
	draw_polyline(pts, Color(color, 0.35 * k), 3.0)
	draw_polyline(pts, Color(color.lightened(0.4), 0.9 * k), 1.0)
