class_name BatShrine
extends Node2D
## White's bat shrine: keeps up to `max_bats` bats alive that hunt nearby monsters, then crumbles.

const SPAWN_EVERY := 2.5

var world: World
var life := 25.0
var max_bats := 3
var bat_dmg := 1.5
var _bats: Array[Bat] = []
var _spawn_t := 0.3
var _sprite: Sprite2D
var _anim := 0.0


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


func _process(delta: float) -> void:
	life -= delta
	_anim += delta * 6.0
	_sprite.frame = int(_anim) % 2
	if life <= 0.0:
		for b in _bats:
			if is_instance_valid(b):
				b.queue_free()
		queue_free()
		return
	if life < 3.0:
		modulate.a = 0.4 + 0.6 * absf(sin(life * 8.0))
	for i in range(_bats.size() - 1, -1, -1):
		if not is_instance_valid(_bats[i]):
			_bats.remove_at(i)
	_spawn_t -= delta
	if _spawn_t <= 0.0 and _bats.size() < max_bats:
		_spawn_t = SPAWN_EVERY
		var b := Bat.new()
		b.world = world
		b.home = self
		b.dmg = bat_dmg
		b.position = global_position + Vector2(0, -10)
		world.entities.add_child(b)
		_bats.append(b)
		Sfx.play_at("bat", global_position, -4.0)
