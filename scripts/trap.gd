class_name SpikeTrap
extends Sprite2D
## White's snare trap (permanent, no limit): monsters that step on it are slowed by 70%
## for a few seconds, and a ping shows up on the minimap.

const TRIGGER_RADIUS := 11.0
const REARM := 1.5

var world: World
var slow_time := 4.0
var _cd := 0.0


func _ready() -> void:
	texture = preload("res://assets/sprites/trap.png")
	hframes = 2
	offset = Vector2(0, -4)


func _physics_process(delta: float) -> void:
	_cd -= delta
	frame = 1 if _cd > 0.0 else 0
	if _cd > 0.0:
		return
	for e: Enemy in world.enemies:
		if not e.dead and e.global_position.distance_to(global_position) < TRIGGER_RADIUS + e.body_radius:
			_cd = REARM
			e.slow_for(slow_time)
			Sfx.play_at("snap", global_position, -4.0)
			world.minimap_ping(global_position, Color(0.85, 0.55, 1.0))
			return
