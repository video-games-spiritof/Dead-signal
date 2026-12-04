class_name HealWaves
extends Node2D
## Slow green rings that expand from a healing fountain out to its healing radius.

const PERIOD := 2.4
const WAVES := 2

var radius := 32.0
var source: Node2D
var _t := 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(source):
		queue_free()
		return
	global_position = source.global_position
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0.4, 1.0, 0.6, 0.18), 1.0)  # the edge
	for i in WAVES:
		var k := fmod(_t / PERIOD + float(i) / WAVES, 1.0)
		var a := (1.0 - k) * 0.45
		draw_arc(Vector2.ZERO, maxf(2.0, radius * k), 0.0, TAU, 32, Color(0.4, 1.0, 0.6, a), 1.5)
