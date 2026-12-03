class_name Medpack
extends Sprite2D
## Health pickup (40% of max health). Walk over it while hurt.

var world: World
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
	var p := world.player
	if p.dead or p.hp >= p.max_hp:
		return
	if p.global_position.distance_to(global_position) < 13.0:
		var amount := p.heal_amount()
		p.heal(amount)
		Sfx.play("heal", 0.0, 0.0)
		Game.say("+%d HP" % amount, Color(0.5, 1.0, 0.6))
		queue_free()
