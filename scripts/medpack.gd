class_name Medpack
extends Node2D
## Health pickup (40% of max health). Walk over it while hurt.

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
		if p.hp >= p.max_hp or p.global_position.distance_to(global_position) >= 13.0 \
				or not p.can_use_medpack():
			continue
		var amount := p.heal_amount()
		p.heal(amount)
		world.sfx_from(p, "heal", 0.0, 0.0)
		world.say_to(p, "+%d HP" % amount, Color(0.5, 1.0, 0.6))
		queue_free()
		return
