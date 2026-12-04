class_name HealFountain
extends Node2D
## White's healing fountain (permanent, no limit): slowly heals the player standing nearby.
## Slow green waves expand out to its healing radius.

var world: World
var puppet := false  ## client copy: drawn only
var radius := 32.0
var heal_every := 2.0
var _t := 0.0
var _sprite: Sprite2D
var _anim := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/fountain.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -9)
	add_child(_sprite)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = radius / 128.0 * 1.4
	l.color = Color(0.4, 1.0, 0.65)
	l.energy = 0.7
	l.position = Vector2(0, -6)
	add_child(l)
	_t = heal_every
	var waves := HealWaves.new()  # shows the healing radius, unlit so it reads in the dark
	waves.radius = radius
	waves.source = self
	world.glow.add_child(waves)


func _process(delta: float) -> void:
	_anim += delta * 4.0
	_sprite.frame = int(_anim) % 2
	if puppet:
		return
	var anyone := false
	for p in world.alive_players():
		if p.hp < p.max_hp and p.global_position.distance_to(global_position) <= radius:
			anyone = true
	if not anyone:
		_t = heal_every
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = heal_every
	for p in world.alive_players():  # everyone hurt inside the radius
		if p.hp < p.max_hp and p.global_position.distance_to(global_position) <= radius:
			p.heal(1)
			world.sfx_from(p, "heal", -8.0, 0.0)
			world.spawn_spark(p.global_position + Vector2(0, -16))
