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
var target: Node2D  ## follow this node (the ring dies with it)
var anchor = null  ## or stay at this position
var _t := 0.0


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
	queue_redraw()


func _draw() -> void:
	if manual:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color, 0.25), 2.0)
		draw_arc(Vector2.ZERO, radius, -PI / 2.0, -PI / 2.0 + TAU * progress, 32, color, 2.0)
	else:
		if inward:
			draw_arc(Vector2.ZERO, maxf(2.0, radius * (1.0 - progress)), 0.0, TAU, 40, Color(color, 1.0 - progress), 2.0)
			return
		draw_circle(Vector2.ZERO, radius * progress, Color(color, 0.18))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color, 0.5 + 0.5 * progress), 1.5)
