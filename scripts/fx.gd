class_name AnimatedFx
extends Sprite2D
## Plays a horizontal sprite strip once, then frees itself.

var _frame_time := 0.07
var _t := 0.0


func setup(strip: Texture2D, frame_count: int, frame_time: float) -> void:
	texture = strip
	hframes = frame_count
	_frame_time = frame_time


func _process(delta: float) -> void:
	_t += delta
	var f := int(_t / _frame_time)
	if f >= hframes:
		queue_free()
		return
	frame = f
