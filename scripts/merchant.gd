class_name Merchant
extends Fixture
## The devil deal merchant: 3 per run (Game.merchant_areas), each in his own room
## (RoomTemplates.MERCHANT_ROOM), behind his money table. He can't be hurt. Interact to pick 1 of his
## deals (Game.DEALS, DealMenu): one deal per player with each merchant, and none while the malus of
## the last one is still on (Game.MALUS_TIME).
## The node's origin is the front edge of the table, so characters sort in front of or behind both.

const GLOW := Color(1.0, 0.76, 0.5)

var _t := 0.0


func _ready() -> void:
	reach = 34.0
	_put_lamp(GLOW, 6.0, Vector2(0, -26))
	_put_body(Vector2(52, 20), Vector2(0, -11))  # one block over the table and the merchant


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 1.5 + 0.15 * sin(_t * 2.3)
	# only the person at this machine deals here (the menu is local UI)
	var p := _user()
	if p == null:
		return
	var refusal := Game.deal_refusal(p.peer_id, world.area)
	if refusal != "":
		world.hud.prompt = "\"%s\"" % refusal
		return
	world.hud.prompt = "%s MAKE A DEAL" % Game.btn_for("interact")
	if Input.is_action_just_pressed("interact"):
		Sfx.play("beep", -2.0, -0.4)
		world.hud.open_deal_menu()
