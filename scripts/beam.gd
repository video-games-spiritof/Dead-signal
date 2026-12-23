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
