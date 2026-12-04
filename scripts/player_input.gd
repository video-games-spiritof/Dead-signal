class_name PlayerInput
extends RefCounted
## One player's controls for this frame. The local player reads the real devices;
## on the host, remote players get theirs from the network (Net._c_input / _c_press).

const PRESS_ACTIONS: Array[String] = ["next_weapon", "prev_weapon", "reload"]

var move := Vector2.ZERO
var stick := Vector2.ZERO  ## right stick (aim)
var mouse_world := Vector2.ZERO  ## mouse position in the world (mouse aiming, grenade target)
var using_mouse := false
var fire := false
var focus := false
var interact := false  ## held
var presses: Array[String] = []  ## one-shot buttons since last frame


## Fill from the local keyboard / mouse / controller. `node` gives the mouse world position.
func read_local(node: Node2D) -> void:
	move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	stick = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	mouse_world = node.get_global_mouse_position()
	using_mouse = Game.using_mouse
	fire = Input.is_action_pressed("fire")
	focus = Input.is_action_pressed("focus")
	interact = Input.is_action_pressed("interact")
	for a in PRESS_ACTIONS:
		if Input.is_action_just_pressed(a):
			presses.append(a)


func take_presses() -> Array[String]:
	var p := presses.duplicate()
	presses.clear()
	return p


func to_dict() -> Dictionary:
	return {"m": move, "s": stick, "mw": mouse_world, "um": using_mouse,
		"f": fire, "fo": focus, "i": interact}


func from_dict(d: Dictionary) -> void:
	move = d.get("m", Vector2.ZERO)
	stick = d.get("s", Vector2.ZERO)
	mouse_world = d.get("mw", Vector2.ZERO)
	using_mouse = bool(d.get("um", false))
	fire = bool(d.get("f", false))
	focus = bool(d.get("fo", false))
	interact = bool(d.get("i", false))
