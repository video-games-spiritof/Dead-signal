class_name HealFountain
extends Node2D
## White's healing fountain (no limit, destructible): slowly heals the players standing nearby.
## Slow green waves expand out to its healing radius.

var world: World
var puppet := false  ## client copy: drawn only
var radius := 32.0
var heal_every := 2.0
var hp := 6.0
var dead := false
var _flash := 0.0
var shield := 0.0  ## upgrade: healing also gives a shield (fraction of max health)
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
	_flash -= delta
	_sprite.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	if puppet:
		return
	var anyone := false
	for p in world.alive_players():
		if _wants(p):
			anyone = true
	if not anyone:
		_t = heal_every
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = heal_every
	for p in world.alive_players():  # everyone hurt (or unshielded) inside the radius
		if _wants(p):
			if p.hp < p.max_hp:
				p.heal(1)
			if shield > 0.0:
				p.add_shield(shield)
			world.sfx_from(p, "heal", -8.0, 0.0)
			world.spawn_spark(p.global_position + Vector2(0, -16))


func _wants(p: Player) -> bool:
	if p.global_position.distance_to(global_position) > radius:
		return false
	return p.hp < p.max_hp or (shield > 0.0 and p.shield < p.max_hp * shield - 0.01)


## monsters next to it attack it (like shrines and snares)
func take_damage(amount: float, attacker: Node = null) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.1
	world.spawn_spark(global_position + Vector2(0, -10))
	world.sfx_at("hit", global_position, -4.0)
	if attacker is Enemy:
		(attacker as Enemy).reveal(5.0)
	if hp <= 0.0:
		dead = true
		world.minimap_ping(global_position, Color(1.0, 0.3, 0.25))
		world.sfx_at("snap", global_position, 0.0)
		queue_free()
