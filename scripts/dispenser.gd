class_name Dispenser
extends Fixture
## The dispensers: drugs in the Asylum's pharmacy, ammo on the platform of the extraction site. They sell for the
## credits already saved (DispenserMenu, Game.SOLD). Everyone pays with their own.

const GLOWS := {"drugs": Color(0.45, 1.0, 0.75), "ammo": Color(1.0, 0.68, 0.28)}
const NAMES := {"drugs": "DRUG DISPENSER", "ammo": "AMMO DISPENSER"}

var sells := "drugs"  ## a Game.SOLD key

var _t := 0.0


func _ready() -> void:
	reach = 32.0
	_put_lamp(GLOWS[sells], 5.0, Vector2(0, 8))
	_put_body(Vector2(22, 10))


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 0.9 + 0.1 * sin(_t * 3.0)
	# only the person at this machine buys here (the menu is local)
	if _user() == null:
		return
	world.hud.prompt = "%s %s" % [Game.btn_for("interact"), NAMES[sells]]
	if Input.is_action_just_pressed("interact"):
		Sfx.play("beep", -2.0, 0.2)
		world.hud.open_dispenser(sells)
