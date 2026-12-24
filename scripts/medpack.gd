class_name Medpack
extends Node2D
## Health pickup: walk over it to put it in your inventory (Player.use_medkit heals 40% of max health).

var world: World
var net_id := 0
var _light: Lamp


func _ready() -> void:
	_light = Lamp.new()
	_light.reach = 1.0
	_light.color = Color(1.0, 0.3, 0.3)
	_light.energy = 1.2
	_light.position = Vector2(0, -6)
	add_child(_light)


func _process(_delta: float) -> void:
	if world.puppet:
		return  # the host decides who picks it up
	for p in world.alive_players():
		if p.global_position.distance_to(global_position) < 13.0 and Game.room_for(p.peer_id, "medkit"):
			p.take_item("medkit")
			queue_free()
			return
