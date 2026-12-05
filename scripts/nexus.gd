class_name Nexus
extends Node2D
## The Horde: the launch Nexus next to the Dormitory spawn. Night waves march on it;
## if it's destroyed the run is lost. Health lives in Game.horde (synced to clients).

var world: World
var puppet := false
var dead := false
var _t := 0.0
var _flash := 0.0
var _light: PointLight2D


func _ready() -> void:
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.9
	_light.color = Color(0.35, 0.85, 1.0)
	_light.energy = 1.1
	_light.position = Vector2(0, -20)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	_flash -= delta
	var k := health_frac()
	_light.energy = (0.7 + 0.3 * sin(_t * 2.0)) * (0.5 + 0.5 * k)
	_light.color = Color(0.35, 0.85, 1.0).lerp(Color(1.0, 0.3, 0.2), 1.0 - k)
	queue_redraw()


func health_frac() -> float:
	return clampf(float(Game.horde.get("nexus", 0.0)) / float(Game.horde.get("nexus_max", 1.0)), 0.0, 1.0)


## host: monsters hitting it
func take_damage(amount: float, _attacker: Node = null) -> void:
	if dead or puppet:
		return
	_flash = 0.1
	world.spawn_spark(global_position + Vector2(randf_range(-8, 8), randf_range(-30, -10)))
	Game.horde["nexus"] = maxf(0.0, float(Game.horde["nexus"]) - amount)  # synced twice a second
	if float(Game.horde["nexus"]) <= 0.0:
		dead = true
		world.on_nexus_destroyed()


func _draw() -> void:
	var glow := Color(0.35, 0.85, 1.0).lerp(Color(1.0, 0.3, 0.2), 1.0 - health_frac())
	if _flash > 0.0:
		glow = Color.WHITE
	# base plinth
	draw_rect(Rect2(-14, -6, 28, 10), Color(0.16, 0.17, 0.2))
	draw_rect(Rect2(-12, -8, 24, 4), Color(0.3, 0.32, 0.38))
	# pylons
	for x: float in [-10.0, 6.0]:
		draw_rect(Rect2(x, -30, 4, 24), Color(0.22, 0.24, 0.28))
		draw_rect(Rect2(x + 1, -28, 2, 20), Color(glow, 0.6))
	# floating core
	var bob := sin(_t * 2.0) * 2.0
	var c := Vector2(0, -34 + bob)
	var pts := PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 0), c + Vector2(0, 9), c + Vector2(-6, 0)])
	draw_colored_polygon(pts, glow)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(3, 0), c + Vector2(0, 5),
		c + Vector2(-3, 0)]), Color(1, 1, 1, 0.8))
	draw_arc(c, 13.0 + sin(_t * 3.0), 0.0, TAU, 24, Color(glow, 0.35), 1.0)
