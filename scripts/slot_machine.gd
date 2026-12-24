class_name SlotMachine
extends Node2D
## The slot machine, shining in the middle of the Cantina's hall and its zombies. Hold Interact to take it: the
## whole team can then use it from the inventory (InventoryMenu), anywhere, for as long as the run lasts.

const RANGE := 28.0
const HOLD_TIME := 1.0
const COLORS: Array[Color] = [Color(1.0, 0.45, 0.8), Color(1.0, 0.8, 0.35)]

var world: World
var progress := 0.0
var _light: Lamp
var _ring: Ring
var _solid: CollisionShape2D
var _t := 0.0


func _ready() -> void:
	_light = Lamp.new()
	_light.reach = 11.0
	_light.position = Vector2(0, -20)
	add_child(_light)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	_solid = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 10)
	_solid.shape = rect
	_solid.position = Vector2(0, -2)
	body.add_child(_solid)
	add_child(body)
	_ring = Ring.new()
	_ring.radius = 14.0
	_ring.color = COLORS[0]
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)


func _process(delta: float) -> void:
	visible = not Game.has_slots
	_solid.disabled = Game.has_slots
	if Game.has_slots:
		_ring.visible = false
		return
	_t += delta
	_light.color = COLORS[int(_t * 1.5) % 2]
	_light.energy = 2.0 + 0.4 * sin(_t * 6.0)
	# prompt for whoever this machine is watching
	var v := world.player
	if is_instance_valid(v) and not v.dead and world.state == "play" \
			and v.global_position.distance_to(global_position) < RANGE:
		world.hud.prompt = "HOLD %s: TAKE THE SLOT MACHINE" % Game.btn_for("interact")
	if not world.puppet:
		_tick_take(delta)
	_ring.visible = progress > 0.0
	_ring.hover(global_position, 34.0)
	_ring.progress = progress


## host: any living player holding Interact next to it takes it
func _tick_take(delta: float) -> void:
	var holding := world.state == "play" and world.alive_players().any(func(p: Player) -> bool:
		return p.inp.interact and p.global_position.distance_to(global_position) < RANGE)
	progress = clampf(progress + (delta / HOLD_TIME if holding else -delta), 0.0, 1.0)
	if progress >= 1.0:
		Game.has_slots = true
		Net.mark_global_dirty()
		if Game.save_area != "":
			Game.save_run(Game.save_area)
		world.sfx_at("levelup", global_position, 0.0, 0.0)
		world.shake_area(1.5)
		Net.global_say("SLOT MACHINE TAKEN  ·  USE IT FROM THE INVENTORY", COLORS[1])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
