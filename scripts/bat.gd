class_name Bat
extends Sprite2D
## Summoned bat: flies to the nearest monster (anywhere nearby, not just around its shrine) and bites it.
## Has a little hidden health: each bite costs it some (monsters fight back), so bats die off.

const SPEED := 130.0
const HUNT_RANGE := 400.0  ## measured from the bat
const BITE_EVERY := 0.6
const BITE_COST := 0.5

var world: World
var net_id := 0
var puppet := false  ## client copy: follows net_pos
var net_pos := Vector2.ZERO
var home: Node2D
var dmg := 1.5
var hp := 2.0
var poison := false  ## upgrade: a poison cloud (damage + slow) where it dies
var _bite_t := 0.0
var _t := 0.0
var _vel := Vector2.ZERO
var _target: Enemy
var _retarget := 0.0


func _ready() -> void:
	texture = preload("res://assets/sprites/bat.png")
	hframes = 2
	offset = Vector2(0, -16)  # flies above the floor
	_t = randf() * 10.0


func _physics_process(delta: float) -> void:
	if puppet:
		_t += delta
		frame = int(_t * 12.0) % 2
		flip_h = net_pos.x < position.x
		position = position.lerp(net_pos, minf(1.0, delta * 15.0))
		return
	if not is_instance_valid(home):
		queue_free()
		return
	_t += delta
	_bite_t -= delta
	frame = int(_t * 12.0) % 2
	_retarget -= delta
	if _target == null or not is_instance_valid(_target) or _target.dead or _retarget <= 0.0:
		_retarget = 0.4  # keep switching to whichever monster is nearest
		_target = _find_target()
	var goal: Vector2
	if _target:
		goal = _target.global_position
	else:  # circle the shrine
		goal = home.global_position + Vector2.from_angle(_t * 2.0) * 20.0
	var want := (goal - global_position).limit_length(1.0) * SPEED
	_vel = _vel.lerp(want, minf(1.0, delta * 5.0))
	global_position += _vel * delta + Vector2(0, sin(_t * 9.0) * 0.3)
	flip_h = _vel.x < 0.0
	if _target and _bite_t <= 0.0 and global_position.distance_to(_target.global_position) < 10.0:
		_bite_t = BITE_EVERY
		_target.take_damage(dmg, _vel.normalized(), 10.0)
		world.sfx_at("bat", global_position, -6.0, 0.3)
		hp -= BITE_COST
		if hp <= 0.0:
			world.spawn_spark(global_position + offset)
			if poison:
				world.spawn_hazard(global_position, 18.0, 5.0, 0.8, true, "poison")
			queue_free()


func _find_target() -> Enemy:
	var best: Enemy = null
	var best_d := HUNT_RANGE
	for e: Enemy in world.enemies:
		if e.dead:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	return best
