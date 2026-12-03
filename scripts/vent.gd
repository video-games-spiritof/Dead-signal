class_name Vent
extends Sprite2D
## Wall vent: when you're nearby, aliens crawl out of it from time to time.

var world: World
var _t := 0.0


func _ready() -> void:
	_t = randf_range(8.0, 20.0)


func _process(delta: float) -> void:
	if world.state != "play":
		return
	var p := world.player
	var d := p.global_position.distance_to(global_position)
	if d > 300.0 or d < 40.0:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = randf_range(16.0, 30.0)
	var kind := "stalker" if Game.level >= 2 and randf() < 0.3 else "drone"
	var e := world.spawn_enemy(global_position + Vector2(0, 14), kind)
	if e:
		e.alert()
		world.spawn_blood(global_position + Vector2(0, 10), Vector2.DOWN, 6)
		Sfx.play_at("slam", global_position, -8.0, 0.3)
