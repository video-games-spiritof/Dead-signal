class_name SlotMachine
extends Node2D
## The Laboratory's slot machine: Interact to spend chips (one per computer online, Game.chips) on a pick
## among 3 random upgrades (UpgradeMenu). Each spin of the run costs one more than the last
## (Game.spin_price). Everyone has their own chips and prices.

const RANGE := 30.0
const GLOW := Color(1.0, 0.45, 0.8)

var world: World
var _light: Lamp
var _t := 0.0
var _wait := 0.0  ## a spin was asked for: ignore the button until the answer comes


func _ready() -> void:
	_light = Lamp.new()
	_light.reach = 5.0
	_light.color = GLOW
	_light.position = Vector2(0, -14)
	add_child(_light)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 10)
	shape.shape = rect
	shape.position = Vector2(0, -2)
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	_t += delta
	_wait -= delta
	_light.energy = 1.2 + 0.25 * signf(sin(_t * 5.0))
	# only the person at this machine plays here (the menu is local UI)
	var p := world.player
	if not is_instance_valid(p) or p.dead or not p.is_local() or world.state != "play" \
			or p.global_position.distance_to(global_position) > RANGE or Game.picks_left(p.peer_id) > 0:
		return
	if Game.upgrade_offers(p.peer_id, p.char_id).is_empty():
		world.hud.prompt = "NOTHING LEFT TO WIN"
		return
	var discount := "discount" in Game.perks
	var price := Game.spin_price(p.peer_id, discount)
	var have := Game.chips_of(p.peer_id)
	var cost := "FREE" if price == 0 else "%d CHIP%s" % [price, "" if price == 1 else "S"]
	if have < price:
		world.hud.prompt = "A SPIN COSTS %s  (YOU HAVE %d)  ·  ONE PER COMPUTER REBOOTED" % [cost, have]
		return
	world.hud.prompt = "%s SPIN: %s  (YOU HAVE %d)" % [Game.btn_for("interact"), cost, have]
	if Input.is_action_just_pressed("interact") and _wait <= 0.0:
		_wait = 1.0
		Sfx.play("clank", -2.0, 0.0)
		Net.request_spin(discount)
