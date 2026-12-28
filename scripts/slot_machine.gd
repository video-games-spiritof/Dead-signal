class_name SlotMachine
extends Node2D
## The slot machine of the Cantina's hall. Interact next to it to pay a spin with your chips: its reels open at once
## (UpgradeMenu). It stays where it is, so one comes back to it with the chips of the next computers.

const RANGE := 28.0
const COLORS: Array[Color] = [Color(1.0, 0.45, 0.8), Color(1.0, 0.8, 0.35)]

var world: World
var _light: Lamp
var _t := 0.0


func _ready() -> void:
	_light = Lamp.new()
	_light.reach = 11.0
	_light.position = Vector2(0, 14)
	add_child(_light)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 11)
	shape.shape = rect
	shape.position = Vector2(0, -2)
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	_t += delta
	_light.color = COLORS[int(_t * 1.5) % 2]
	_light.energy = 2.0 + 0.4 * sin(_t * 6.0)
	# only the person at this machine plays here (the reels are local)
	var p := world.player
	if not is_instance_valid(p) or p.dead or not p.is_local() or world.state != "play":
		return
	var d := p.global_position.distance_to(global_position)
	if d > RANGE or world.terminals.any(func(t: Terminal) -> bool: return p.global_position.distance_to(t.global_position) <= d):
		return
	var key := Game.btn_for("interact")
	var chips := Game.chips_of(p.peer_id)
	var price := Game.spin_price(p.peer_id, "discount" in Game.perks)
	var ready := Game.picks_left(p.peer_id) > 0
	if ready:
		world.hud.prompt = "%s CHOOSE YOUR UPGRADE" % key
	elif Game.upgrade_offers(p.peer_id, p.char_id).is_empty():
		world.hud.prompt = "SLOT MACHINE: NOTHING LEFT TO WIN"
		return
	elif chips < price:
		world.hud.prompt = "SLOT MACHINE: %d CHIP%s A SPIN, YOU HAVE %d" % [price, "" if price == 1 else "S", chips]
		return
	else:
		world.hud.prompt = "%s SPIN: %s" % [key, "FREE" if price == 0 else "%d CHIP%s (YOU HAVE %d)" % [price, "" if price == 1 else "S", chips]]
	if Input.is_action_just_pressed("interact"):
		if not ready:
			Sfx.play("clank", -2.0, 0.0)
			Net.request_spin("discount" in Game.perks)
		world.hud.spin_now = true  # the reels open as soon as the host has taken the chips
