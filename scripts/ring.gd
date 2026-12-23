class_name Ring
extends Node2D
## Unlit circle used for attack telegraphs (auto, follows a target, then frees itself)
## and for progress rings (manual = true, progress 0..1 set by owner).

var radius := 40.0
var color := Color.RED
var duration := 0.8
var manual := false
var inward := false  ## shrinking ring (things being pulled in)
var progress := 0.0
var lift := 0.0  ## px above the floor: it then stands up facing the camera (progress over an object)
var target: Node2D  ## follow this node (the ring dies with it)
var anchor = null  ## or stay at this position
var _t := 0.0


## show a progress ring `h` px above a spot
func hover(at: Vector2, h: float) -> void:
	global_position = at
	lift = h


func _process(delta: float) -> void:
	if manual:
		return
	_t += delta
	progress = clampf(_t / duration, 0.0, 1.0)
	if anchor != null:
		global_position = anchor
	elif is_instance_valid(target):
		global_position = target.global_position
	if _t >= duration + 0.05 or (anchor == null and not is_instance_valid(target)):
		queue_free()
