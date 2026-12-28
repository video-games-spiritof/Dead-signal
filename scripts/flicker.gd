class_name Flicker
extends Lamp
## Broken lamp: mostly steady, sometimes stutters off.

var base_energy := 0.9
var tube := Vector2.INF  ## where its neon tube is on the wall, px (INF: none to be seen)
var nerves := 0.35  ## how often it goes off, times a second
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
	if randf() < delta * nerves:
		_off = randf_range(0.05, 0.6)
	energy = base_energy * (0.85 + 0.15 * sin(_t * 13.0) * sin(_t * 3.1))
