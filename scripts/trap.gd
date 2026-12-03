class_name SpikeTrap
extends Sprite2D
## White's spike trap: snaps on the first monster that steps on it (damage + stun), then breaks.

const TRIGGER_RADIUS := 11.0

var world: World
var dmg := 7.0
var stun := 1.5
var _sprung := false


func _ready() -> void:
	texture = preload("res://assets/sprites/trap.png")
	hframes = 2
	offset = Vector2(0, -4)


func _physics_process(_delta: float) -> void:
	if _sprung:
		return
	for e: Enemy in world.enemies:
		if not e.dead and e.global_position.distance_to(global_position) < TRIGGER_RADIUS + e.body_radius:
			_snap(e)
			return


func _snap(e: Enemy) -> void:
	_sprung = true
	frame = 1
	Sfx.play_at("snap", global_position, 0.0)
	e.stun_for(stun)
	e.take_damage(dmg, (e.global_position - global_position).normalized(), 20.0)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func is_active() -> bool:
	return not _sprung
