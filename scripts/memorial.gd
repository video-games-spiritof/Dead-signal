class_name Memorial
extends Node2D
## "In memory of the fallen ones": a stone in a room of the city. Offer it enough of the credits saved between runs
## (MemorialMenu, Game.offer) and Gold stands in front of it in the next run (GoldNpc). Everyone gives their own.

const RANGE := 46.0
const TEXT := "IN MEMORY OF THE FALLEN ONES"
const GLOW := Color(1.0, 0.66, 0.32)

var world: World
var _lights: Array[Lamp] = []
var _t := 0.0


func _ready() -> void:
	for x in [-34, 34]:  # its candles
		var l := Lamp.make(GLOW, 5.5, 1.2)
		l.position = Vector2(x, 14)
		add_child(l)
		_lights.append(l)


func _process(delta: float) -> void:
	_t += delta
	for i in _lights.size():
		_lights[i].energy = 1.2 + 0.12 * sin(_t * (7.0 + i)) + 0.08 * sin(_t * 17.0 + i)
	var p := world.player
	if not is_instance_valid(p) or p.dead or not p.is_local() or world.state != "play" \
			or p.global_position.distance_to(global_position) > RANGE:
		return
	if world.gold and p.global_position.distance_to(world.gold.global_position) < GoldNpc.RANGE:
		return  # he comes first
	if Game.memorial_left() <= 0:
		world.hud.prompt = TEXT
		return
	world.hud.prompt = "%s  ·  %s MAKE AN OFFERING" % [TEXT, Game.btn_for("interact")]
	if Input.is_action_just_pressed("interact"):
		Sfx.play("beep", -4.0, -0.5)
		world.hud.open_memorial()
