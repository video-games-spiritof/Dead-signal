class_name Flicker
extends PointLight2D
## Broken ship lamp: mostly steady, sometimes stutters off.

var base_energy := 0.9
var _t := 0.0
var _off := 0.0


func _ready() -> void:
	base_energy = energy
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	if _off > 0.0:
		_off -= delta
		energy = base_energy * 0.05
		return
	if randf() < delta * 0.35:
		_off = randf_range(0.05, 0.6)
	energy = base_energy * (0.85 + 0.15 * sin(_t * 13.0) * sin(_t * 3.1))
