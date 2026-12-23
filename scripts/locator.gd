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
