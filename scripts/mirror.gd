class_name Mirror
extends Node2D
## White's mirror (max 2, a new one replaces the oldest; destructible). With two mirrors up, anything
## that walks into one (player or monster) comes out of the other.

const ENTER_RADIUS := 9.0
const EXIT_DIST := 16.0

var world: World
var puppet := false  ## client copy: drawn only
var haste := false  ## upgrade: allies +50% speed and attack speed, monsters -50%, for 5 s
var hp := 4.0
var dead := false
var _flash := 0.0
var _sprite: Sprite2D
var _anim := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/mirror.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = 0.2
	l.color = Color(0.55, 0.75, 1.0)
	l.position = Vector2(0, -12)
	add_child(l)


func _process(delta: float) -> void:
	_anim += delta * 3.0
	_sprite.frame = int(_anim) % 2
	modulate.a = 1.0 if world.other_mirror(self) else 0.55  # dim until paired
	_flash -= delta
	_sprite.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE


func _physics_process(_delta: float) -> void:
	if puppet:
		return
	var other := world.other_mirror(self)
	if other == null:
		return
	var bodies: Array[CharacterBody2D] = []
	for p in world.alive_players():
		bodies.append(p)
	for e: Enemy in world.enemies:
		if not e.dead and not e.heavy and not e.disguised:
			bodies.append(e)
	for b in bodies:
		if b.global_position.distance_to(global_position) < ENTER_RADIUS and world.can_teleport(b):
			var dir := b.velocity.normalized() if b.velocity.length() > 5.0 else Vector2.DOWN
			var out := world.ray_end(other.global_position, other.global_position + dir * EXIT_DIST) - dir * 2.0
			b.global_position = out
			world.mark_teleported(b)
			if haste:
				if b is Player:
					(b as Player).boost(5.0, 1.5)
				elif b is Enemy:
					(b as Enemy).weaken_for(5.0)
			world.sfx_at("portal", global_position, -2.0)
			world.spawn_spark(global_position + Vector2(0, -12))
			world.spawn_spark(out + Vector2(0, -12))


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
