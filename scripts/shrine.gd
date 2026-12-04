class_name BatShrine
extends Node2D
## White's bat shrine (max 5: a 6th replaces the oldest). Spawns a bat right away, then one
## every 5 s (up to `max_bats` alive). Bats fly to the nearest monster. Monsters attack shrines near them.

const SPAWN_EVERY := 5.0

var world: World
var puppet := false  ## client copy: drawn only (bats are mirrored separately)
var hp := 8.0
var max_bats := 5
var bat_dmg := 1.5
var bat_hp := 2.0
var poison := false  ## upgrade: bats leave a poison cloud when they die
var dead := false
var _bats: Array[Bat] = []
var _spawn_t := 0.0  # first bat immediately
var _sprite: Sprite2D
var _anim := 0.0
var _flash := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/shrine.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = 0.25
	l.color = Color(0.75, 0.45, 1.0)
	l.energy = 1.0
	l.position = Vector2(0, -12)
	add_child(l)


func take_damage(amount: float, _attacker: Node = null) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.1
	world.spawn_spark(global_position + Vector2(0, -10))
	world.sfx_at("hit", global_position, -4.0)
	if hp <= 0.0:
		dead = true
		for b in _bats:
			if is_instance_valid(b):
				b.queue_free()
		world.spawn_gibs(global_position, 3, true)
		world.sfx_at("snap", global_position, 0.0)
		queue_free()


func _process(delta: float) -> void:
	_anim += delta * 6.0
	_flash -= delta
	_sprite.frame = int(_anim) % 2
	_sprite.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	for i in range(_bats.size() - 1, -1, -1):
		if not is_instance_valid(_bats[i]):
			_bats.remove_at(i)
	if puppet:
		return
	_spawn_t -= delta
	if _spawn_t <= 0.0 and _bats.size() < max_bats:
		_spawn_t = SPAWN_EVERY
		var b := Bat.new()
		b.world = world
		b.home = self
		b.dmg = bat_dmg
		b.hp = bat_hp
		b.poison = poison
		b.position = global_position + Vector2(0, -10)
		world.entities.add_child(b)
		world.register_bat(b)
		_bats.append(b)
		world.sfx_at("bat", global_position, -4.0)
