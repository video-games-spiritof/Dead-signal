class_name Dispenser
extends Node2D
## The drug dispenser of the Asylum's pharmacy: sells medkits and shields for the credits already saved
## (DispenserMenu). Everyone pays with their own.

const RANGE := 32.0
const GLOW := Color(0.45, 1.0, 0.75)

var world: World
var _light: Lamp
var _t := 0.0


func _ready() -> void:
	_light = Lamp.make(GLOW, 5.0)
	_light.position = Vector2(0, 8)
	add_child(_light)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 10)
	shape.shape = rect
	shape.position = Vector2(0, -2)
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 0.9 + 0.1 * sin(_t * 3.0)
	# only the person at this machine buys here (the menu is local)
	var p := world.player
	if not is_instance_valid(p) or p.dead or not p.is_local() or world.state != "play" \
			or p.global_position.distance_to(global_position) > RANGE:
		return
	world.hud.prompt = "%s DRUG DISPENSER" % Game.btn_for("interact")
	if Input.is_action_just_pressed("interact"):
		Sfx.play("beep", -2.0, 0.2)
		world.hud.open_dispenser()
