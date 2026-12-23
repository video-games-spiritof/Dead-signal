class_name ThrownCleaver
extends Node2D
## The Prisoner's cleaver, thrown in a straight line: it goes through players, hurting each once, then
## lies on the floor until he comes to pick it up (Prisoner, World.cleaver). Client copies are visual only.

const SPEED := 290.0
const DAMAGE := 5.0
const WIDTH := 14.0

var world: World
var from: Node = null
var to := Vector2.ZERO  ## where it lands
var dmg_mult := 1.0
var visual_only := false
var landed := false
var _hit: Array = []
var _t := 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	if landed:
		return
	global_position = global_position.move_toward(to, SPEED * delta)
	if not visual_only:
		for p in world.alive_players():
			if not p in _hit and p.global_position.distance_to(global_position) < WIDTH:
				_hit.append(p)
				p.hurt(DAMAGE * dmg_mult, global_position.direction_to(to))
		var st := world.structure_target(global_position, WIDTH)
		if st and not st in _hit:
			_hit.append(st)
			st.call("take_damage", DAMAGE * dmg_mult, from if is_instance_valid(from) else null)
	if global_position.distance_to(to) < 1.0:
		landed = true
		if not visual_only:
			world.sfx_at("clank", global_position, 4.0, -0.2)
			world.shake_area(3.0)
