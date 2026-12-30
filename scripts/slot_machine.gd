class_name SlotMachine
extends Fixture
## The slot machine of the Cantina's hall. Interact next to it to pay a spin with your chips: its reels open at once
## (UpgradeMenu). It stays where it is, so one comes back to it with the chips of the next computers.

const COLORS: Array[Color] = [Color(1.0, 0.45, 0.8), Color(1.0, 0.8, 0.35)]

var _t := 0.0


func _ready() -> void:
	reach = 28.0
	_put_lamp(Color.WHITE, 11.0, Vector2(0, 14))
	_put_body(Vector2(26, 11))


func _process(delta: float) -> void:
	_t += delta
	_light.color = COLORS[int(_t * 1.5) % 2]
	_light.energy = 2.0 + 0.4 * sin(_t * 6.0)
	# only the person at this machine plays here (the reels are local)
	var p := _user()
	if p == null:
		return
	var d := p.global_position.distance_to(global_position)
	if world.terminals.any(func(t: Terminal) -> bool: return p.global_position.distance_to(t.global_position) <= d):
		return
	var key := Game.btn_for("interact")
	var chips := Game.chips_of(p.peer_id)
	var price := Game.spin_price(p.peer_id, "discount" in Game.perks)
	var waiting := Game.picks_left(p.peer_id) > 0
	if waiting:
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
		if not waiting:
			Sfx.play("clank", -2.0, 0.0)
			Net.request_spin("discount" in Game.perks)
		world.hud.spin_now = true  # the reels open as soon as the host has taken the chips
