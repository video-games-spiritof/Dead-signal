class_name CleaveWave
extends Node2D
## The Prisoner's cleave: three crescents of force race away from him along the floor, in a fan, with
## a gap between them to slip through. Walls stop them. Each hits a player (or a build of White's)
## once per cleave. Client copies are visual only.

const SPEED := 165.0
const REACH := 190.0
const FAN := 34.0  ## degrees between two crescents
const HALF := 11.0  ## half a crescent's width, in degrees
const DAMAGE := 4.0

var world: World
var from: Node = null  ## who cleaved (host)
var dir := Vector2.RIGHT
var dmg_mult := 1.0
var visual_only := false
var _r := 16.0
var _lanes: Array = []  ## [direction, how far before a wall]
var _hit: Array = []


func _ready() -> void:
	for k in [-1, 0, 1]:
		var d := dir.rotated(deg_to_rad(FAN * k))
		var end := world.ray_end(global_position, global_position + d * REACH)
		_lanes.append([d, end.distance_to(global_position)])


func _physics_process(delta: float) -> void:
	_r += SPEED * delta
	queue_redraw()
	if _r >= REACH:
		queue_free()
		return
	if visual_only:
		return
	for lane in _lanes:
		if _r > float(lane[1]):
			continue
		for p in world.alive_players():
			if not p in _hit and _touches(lane[0], p.global_position):
				_hit.append(p)
				p.hurt(DAMAGE * dmg_mult, lane[0])
		var st := world.structure_target(global_position + (lane[0] as Vector2) * _r, 14.0)
		if st and not st in _hit:
			_hit.append(st)
			st.call("take_damage", DAMAGE * dmg_mult, from if is_instance_valid(from) else null)


func _touches(lane: Vector2, at: Vector2) -> bool:
	var to := at - global_position
	return absf(to.length() - _r) < 8.0 and absf(rad_to_deg(lane.angle_to(to))) < HALF + 2.0 \
		and world.has_los(global_position, at)


func _draw() -> void:
	var fade := 1.0 - _r / REACH
	for lane in _lanes:
		if _r > float(lane[1]):
			continue
		var a := (lane[0] as Vector2).angle()
		var h := deg_to_rad(HALF)
		for i in 3:  # a bright edge, with a trail behind it
			draw_arc(Vector2.ZERO, maxf(4.0, _r - i * 5.0), a - h, a + h, 10,
				Color(0.8, 0.9, 1.0, (0.35 + 0.65 * fade) * [1.0, 0.45, 0.2][i]), [3.0, 3.0, 2.0][i])
