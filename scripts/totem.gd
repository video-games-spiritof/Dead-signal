class_name BoneTotem
extends Node2D
## White's bone totem: a turret that spits bone shards at the nearest visible monster.

const RANGE := 150.0
const FIRE_EVERY := 0.5

var world: World
var life := 20.0
var dmg := 1.5
var _t := 0.0


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://assets/sprites/totem.png")
	s.offset = Vector2(0, -11)
	add_child(s)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = 0.2
	l.color = Color(0.75, 0.45, 1.0)
	l.position = Vector2(0, -16)
	add_child(l)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if life < 3.0:
		modulate.a = 0.4 + 0.6 * absf(sin(life * 8.0))
	_t -= delta
	if _t > 0.0:
		return
	var best: Enemy = null
	var best_d := RANGE
	for e: Enemy in world.enemies:
		if e.dead:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d and world.has_los(global_position, e.global_position):
			best_d = d
			best = e
	if best:
		_t = FIRE_EVERY
		var dir := (best.global_position - global_position).normalized()
		world.spawn_bullet(global_position + dir * 6.0, dir, 360.0, dmg, 0.6, 0, 20.0, "bullet", 16.0)
		Sfx.play_at("empty", global_position, -6.0, 0.3)
