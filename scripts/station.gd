class_name Station
extends Node2D
## Subway route console on the station platform. Interact to choose another area.

const RANGE := 26.0

var world: World
var _sprite: Sprite2D


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/subway_console.png")
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = 0.3
	l.color = Color(0.4, 0.8, 1.0)
	l.position = Vector2(0, -14)
	add_child(l)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 6)
	shape.shape = rect
	shape.position = Vector2(0, -2)
	body.add_child(shape)
	add_child(body)


## where the player stands when getting off the train
func arrival_point() -> Vector2:
	return global_position + Vector2(28, 10)


func _process(_delta: float) -> void:
	# only the person at this machine uses this console (its menu is local UI)
	var p := world.player
	if p == null or not is_instance_valid(p) or p.dead or not p.is_local() or world.state != "play":
		return
	if p.global_position.distance_to(global_position) > RANGE:
		return
	world.hud.prompt = "%s TAKE THE SUBWAY" % Game.btn_for("interact")
	if Input.is_action_just_pressed("interact"):
		Sfx.play("beep", -2.0, 0.0)
		world.hud.open_subway_menu()
