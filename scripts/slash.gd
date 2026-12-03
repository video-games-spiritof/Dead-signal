class_name Slash
extends Node2D
## Unlit melee swing arc that fades out quickly.

const LIFE := 0.14

var reach := 24.0
var arc := PI / 2.0
var color := Color.WHITE
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var a := 1.0 - k
	var sweep := arc * minf(1.0, k * 2.5)  # the blade sweeps across the arc
	draw_arc(Vector2.ZERO, reach, -arc / 2.0, -arc / 2.0 + sweep, 16, Color(color, a), 3.0)
	draw_arc(Vector2.ZERO, reach * 0.7, -arc / 2.0, -arc / 2.0 + sweep, 12, Color(color, a * 0.4), 2.0)
