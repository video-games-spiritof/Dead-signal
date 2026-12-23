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
