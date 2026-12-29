class_name Fixture
extends Node2D
## Something solid that stands in an area and answers Interact: its lamp, its body, and who is next to it.

var world: World
var reach := 26.0  ## px: how near one has to be
var _light: Lamp


func _put_lamp(color: Color, tiles: float, at: Vector2, energy: float = 1.0) -> void:
	_light = Lamp.make(color, tiles, energy)
	_light.position = at
	add_child(_light)


## stops movement and bullets
func _put_body(size: Vector2, at: Vector2 = Vector2(0, -2)) -> CollisionShape2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = at
	body.add_child(shape)
	add_child(body)
	return shape


func _near(p: Player) -> bool:
	return p.global_position.distance_to(global_position) < reach


## is whoever this machine is watching next to it? (they're told what it does)
func _watched() -> bool:
	var v := world.player
	return is_instance_valid(v) and not v.dead and world.state == "play" and _near(v)


## the person at this machine, when next to it (its menu is local): null otherwise
func _user() -> Player:
	return world.player if _watched() and world.player.is_local() else null
