class_name Medpack
extends Sprite2D
## Health pickup (40% of max health). Walk over it while hurt.

var world: World
var net_id := 0
var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	offset = Vector2(0, -6)
	_t = randf() * TAU
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.12
	_light.color = Color(1.0, 0.3, 0.3)
	_light.energy = 1.2
	_light.position = Vector2(0, -6)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta * 3.0
	offset.y = -6.0 + sin(_t) * 1.5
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
