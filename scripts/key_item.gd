class_name KeyItem
extends Sprite2D
## A key lying in a room (ShipMaps "item": "key"). Walk over it: the whole team has it, and it opens
## any one normal door on any map (LockedDoor). Taken ones are in Game.keys_taken.

const GLOW := Color(1.0, 0.8, 0.3)

var world: World
var id := ""  ## Game.key_id
var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	texture = preload("res://assets/sprites/key.png")
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.25
	_light.color = GLOW
	_light.energy = 1.1
	_light.shadow_enabled = false  # perf
	add_child(_light)


func taken() -> bool:
	return Game.keys_taken.has(id)


func _process(delta: float) -> void:
	visible = not taken()
	if not visible:
		return
	_t += delta * 3.0
	offset.y = -8.0 + sin(_t) * 1.5
	if world.puppet or world.state != "play":
		return
	for p in world.alive_players():
		if p.global_position.distance_to(global_position) < 16.0:
			Game.keys_taken[id] = true
			Game.keys += 1
			Net.mark_global_dirty()
			world.sfx_at("levelup", global_position, -4.0, 0.3)
			Net.global_say("KEY FOUND  ·  %d IN HAND" % Game.keys, GLOW)
			return
