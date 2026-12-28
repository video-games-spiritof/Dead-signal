class_name StoneAngel
extends Node2D
## A stone angel of the Crypt, hiding her face. She doesn't hurt anyone, but whenever nobody looks she turns to
## whoever is near, and lowers her hands. Each player has his own: nothing of it is sent.

const NEAR := 190.0  ## px: closer than this, she lowers her hands
const FAR := 320.0  ## px: farther, she doesn't care
const BEAM := 0.45  ## how close to where he looks (dot product)
const PATIENCE := 0.7  ## s out of sight before she moves

var world: World
var watching := false
var _unseen := 0.0
var _tick := 0.0
var _quiet := 0.0


func _process(delta: float) -> void:
	_tick -= delta
	_quiet -= delta
	if _tick > 0.0:
		return
	_tick = 0.15
	var p := world.player
	if not is_instance_valid(p):
		return
	var way := p.global_position - global_position
	if way.length() > FAR:
		return
	_unseen = 0.0 if _seen_by(p, way) else _unseen + 0.15
	if _unseen < PATIENCE:
		return
	var goal := atan2(way.x, way.y)
	var close := way.length() < NEAR
	if absf(angle_difference(rotation_to, goal)) < 0.12 and close == watching:
		return
	if _quiet <= 0.0 and close:
		_quiet = 5.0
		Sfx.play_at("drag", global_position, -16.0, 0.05)
	rotation_to = goal
	watching = close


var rotation_to := 0.0  ## which way she faces: 0 = south, as View3D counts it


func _seen_by(p: Player, way: Vector2) -> bool:
	var d := way.length()
	if not world.has_los(p.global_position, global_position + way / maxf(d, 1.0) * 13.0):
		return false
	return world.lit() or d < 34.0 or p.look.dot(-way / maxf(d, 1.0)) > BEAM
