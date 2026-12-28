class_name Swing
extends Node2D
## The park's swing: one of its two seats goes back and forth with nobody on it, and stops dead when somebody comes
## near. Each player has his own: nothing of it is sent.

const SHY := 60.0  ## px: closer than this, it stops
const HEARD := 260.0
const WIDE := 0.5  ## radians
const RATE := 2.1

var world: World
var angle := 0.0
var _amp := WIDE
var _t := 0.0


func _process(delta: float) -> void:
	var p := world.player
	if not is_instance_valid(p):
		return
	var d := p.global_position.distance_to(global_position)
	_amp = move_toward(_amp, 0.0 if d < SHY else WIDE, delta * (0.9 if d < SHY else 0.12))
	var before := cos(_t * RATE)
	_t += delta
	angle = _amp * sin(_t * RATE)
	if d < HEARD and _amp > 0.15 and signf(before) != signf(cos(_t * RATE)):  # at each end
		Sfx.play_at("creak", global_position, -9.0, 0.08)
