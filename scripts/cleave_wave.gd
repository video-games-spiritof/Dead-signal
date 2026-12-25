class_name CleaveWave
extends Node2D
## The Prisoner's cleave: three crescents of force race away from him along the floor, in a fan, with
## a gap between them to slip through. Walls stop them. Each hits a player (or a build of White's)
## once per cleave. Client copies are visual only.
## Green's Cleave waves are the same thing: one crescent, for the monsters. So is what Purple's Parry sends.

const SPEED := 165.0
const FAN := 34.0  ## degrees between two crescents
const HALF := 11.0  ## half a crescent's width, in degrees
const DAMAGE := 4.0
const SAW_REACH := 120.0

var world: World
var from: Node = null  ## who cleaved (host)
var dir := Vector2.RIGHT
var dmg_mult := 1.0
var visual_only := false
var reach := 190.0
var saw := 0.0  ## > 0: Green's, damage to each monster
var peer := 0
var strike: Strike
var violet := false
var _r := 16.0
var _lanes: Array = []  ## [direction, how far before a wall]
var _hit: Array = []


func _ready() -> void:
	for k in ([-1, 0, 1] if saw <= 0.0 else [0]):
		var d := dir.rotated(deg_to_rad(FAN * k))
		var end := world.ray_end(global_position, global_position + d * reach)
		_lanes.append([d, end.distance_to(global_position)])


func _physics_process(delta: float) -> void:
	_r += SPEED * delta
	if _r >= reach:
		queue_free()
		return
	if visual_only:
		return
	for lane in _lanes:
		if _r > float(lane[1]):
			continue
		if saw > 0.0:
			_cut(lane[0])
			continue
		for p in world.alive_players():
			if not p in _hit and _touches(lane[0], p.global_position):
				_hit.append(p)
				p.hurt(DAMAGE * dmg_mult, lane[0])
		var st := world.structure_target(global_position + (lane[0] as Vector2) * _r, 14.0)
		if st and not st in _hit:
			_hit.append(st)
			st.call("take_damage", DAMAGE * dmg_mult, from if is_instance_valid(from) else null)


func _cut(lane: Vector2) -> void:
	for e: Enemy in world.enemies.duplicate():
		if not e.dead and not e in _hit and absf(e.global_position.distance_to(global_position) - _r) < e.hurt_radius + 6.0 \
				and absf(rad_to_deg(lane.angle_to(e.global_position - global_position))) < HALF + 6.0 \
				and world.has_los(global_position, e.global_position):
			_hit.append(e)
			world.attacker = peer
			world.strike = strike
			e.take_damage(saw, lane, 20.0)
			world.strike = null
			world.attacker = 0


func _touches(lane: Vector2, at: Vector2) -> bool:
	var to := at - global_position
	return absf(to.length() - _r) < 8.0 and absf(rad_to_deg(lane.angle_to(to))) < HALF + 2.0 \
		and world.has_los(global_position, at)
