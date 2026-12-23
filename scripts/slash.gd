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
