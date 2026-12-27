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
var sprint := false  ## run faster: one press starts it, another stops it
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
	sprint = Game.sprinting
	vision = Input.is_action_pressed("tool_4")
	if node.world.hud.menu_open():  # the game goes on behind a menu: its clicks aren't shots, its stick doesn't walk
		if not using_mouse:
			move = Vector2.ZERO
			stick = Vector2.ZERO
		fire = false
		interact = false
		vision = false
		return
	if Input.is_action_just_pressed("sprint"):
		Game.sprinting = not Game.sprinting
		sprint = Game.sprinting
	for a in PRESS_ACTIONS:
		if Input.is_action_just_pressed(a) and (a != "stasis" or not node.world.hud.just_closed()):  # B closes menus too
			presses.append(a)


func take_presses() -> Array[String]:
	var p := presses.duplicate()
	presses.clear()
	return p


## as a dictionary, for what Purple's Vision records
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


## 13 bytes for the network
func pack() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(13)
	b.encode_s8(0, roundi(clampf(move.x, -1.0, 1.0) * 127.0))
	b.encode_s8(1, roundi(clampf(move.y, -1.0, 1.0) * 127.0))
	b.encode_s8(2, roundi(clampf(stick.x, -1.0, 1.0) * 127.0))
	b.encode_s8(3, roundi(clampf(stick.y, -1.0, 1.0) * 127.0))
	b.encode_s16(4, clampi(roundi(mouse_world.x * 8.0), -32768, 32767))
	b.encode_s16(6, clampi(roundi(mouse_world.y * 8.0), -32768, 32767))
	b[8] = int(using_mouse) | int(auto_aim) << 1 | int(fire) << 2 | int(interact) << 3 | int(sprint) << 4 | int(vision) << 5
	b.encode_u32(9, clampi(credits, 0, 0xFFFFFFFF))
	return b


func unpack(b: PackedByteArray) -> void:
	if b.size() != 13:
		return
	move = Vector2(b.decode_s8(0), b.decode_s8(1)) / 127.0
	stick = Vector2(b.decode_s8(2), b.decode_s8(3)) / 127.0
	mouse_world = Vector2(b.decode_s16(4), b.decode_s16(6)) / 8.0
	using_mouse = b[8] & 1 != 0
	auto_aim = b[8] & 2 != 0
	fire = b[8] & 4 != 0
	interact = b[8] & 8 != 0
	sprint = b[8] & 16 != 0
	vision = b[8] & 32 != 0
	credits = b.decode_u32(9)
