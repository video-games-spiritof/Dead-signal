class_name PlayerInput
extends RefCounted
## One player's controls for this frame. The local player reads the real devices;
## on the host, remote players get theirs from the network (Net._c_input / _c_press).

const PRESS_ACTIONS: Array[String] = ["next_weapon", "prev_weapon", "reload", "heal", "stasis", "cheer", "tool_1", "tool_2", "tool_3", "tool_4"]

var move := Vector2.ZERO
var stick := Vector2.ZERO  ## right stick (aim)
var mouse_world := Vector2.ZERO  ## mouse position in the world (mouse aiming, grenade target)
var using_mouse := false
var auto_aim := false  ## his option: aim at the nearest monster (Player._pick_auto)
var fire := false
var interact := false  ## held
var sprint := false  ## held: run faster
var vision := false  ## held: the tool 4 key (Purple's Vision button)
var credits := 0  ## what he has saved: Gold pays his work with it
var presses: Array[String] = []  ## one-shot buttons since last frame


## Fill from the local keyboard / mouse / controller. `node` gives where the mouse points.
func read_local(node: Player) -> void:
	move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	stick = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	mouse_world = node.mouse_spot()
	using_mouse = Game.using_mouse
	auto_aim = Game.auto_aim
	credits = Game.credits
	fire = Input.is_action_pressed("fire")
	interact = Input.is_action_pressed("interact")
	sprint = Input.is_action_pressed("sprint")
	vision = Input.is_action_pressed("tool_4")
	if node.world.hud.menu_open():  # online, the game goes on behind a menu: its clicks aren't shots
		fire = false
		interact = false
		vision = false
		return
	for a in PRESS_ACTIONS:
		if Input.is_action_just_pressed(a) and (a != "stasis" or not node.world.hud.just_closed()):  # B closes menus too
			presses.append(a)


func take_presses() -> Array[String]:
	var p := presses.duplicate()
	presses.clear()
	return p


func to_dict() -> Dictionary:
	return {"m": move, "s": stick, "mw": mouse_world, "um": using_mouse, "aa": auto_aim,
		"f": fire, "i": interact, "r": sprint, "v": vision, "cr": credits}


func from_dict(d: Dictionary) -> void:
	move = d.get("m", Vector2.ZERO)
	stick = d.get("s", Vector2.ZERO)
	mouse_world = d.get("mw", Vector2.ZERO)
	using_mouse = bool(d.get("um", false))
	auto_aim = bool(d.get("aa", false))
	fire = bool(d.get("f", false))
	interact = bool(d.get("i", false))
	sprint = bool(d.get("r", false))
	vision = bool(d.get("v", false))
	credits = int(d.get("cr", 0))
