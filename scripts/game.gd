extends Node
## Global run state, weapon table, XP/levels and controller/keyboard input map.

signal xp_changed
signal leveled_up(new_level: int)
signal message(text: String, color: Color)

## XP needed to reach level index+1 (level 1 is free).
const XP_LEVELS: Array[int] = [0, 8, 24, 50]
const MAX_LEVEL := 4

## One entry per weapon, unlocked when Game.level >= index + 1.
## spread = half-angle in degrees. Ammo reloads are unlimited.
const WEAPONS: Array[Dictionary] = [
	{"name": "PISTOL", "kind": "gun", "dmg": 2.0, "interval": 0.30, "spread": 1.5, "pellets": 1,
		"mag": 12, "reload": 0.9, "speed": 520.0, "life": 0.6, "knock": 40.0,
		"sfx": "pistol", "shake": 1.0, "noise": 220.0},
	{"name": "SHOTGUN", "kind": "gun", "dmg": 1.4, "interval": 0.55, "spread": 24.0, "pellets": 7,
		"mag": 4, "reload": 1.3, "speed": 430.0, "life": 0.32, "knock": 70.0,
		"sfx": "shotgun", "shake": 3.5, "noise": 300.0},
	{"name": "MACHINE GUN", "kind": "gun", "dmg": 1.1, "interval": 0.075, "spread": 7.0, "pellets": 1,
		"mag": 24, "reload": 1.6, "speed": 560.0, "life": 0.55, "knock": 25.0,
		"sfx": "mg", "shake": 1.2, "noise": 280.0},
	{"name": "GRENADE", "kind": "grenade", "dmg": 10.0, "interval": 0.4, "mag": 1, "reload": 2.2,
		"range": 130.0, "fuse": 1.0, "radius": 56.0, "sfx": "throw", "shake": 0.5, "noise": 120.0},
]

var xp := 0
var level := 1
var kills := 0
var run_time := 0.0
var run_seed := 0
var using_mouse := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()


func reset_run() -> void:
	xp = 0
	level = 1
	kills = 0
	run_time = 0.0
	run_seed = randi()


func add_xp(amount: int) -> void:
	xp += amount
	while level < MAX_LEVEL and xp >= XP_LEVELS[level]:
		level += 1
		leveled_up.emit(level)
	xp_changed.emit()


func xp_progress() -> float:
	if level >= MAX_LEVEL:
		return 1.0
	var lo := XP_LEVELS[level - 1]
	var hi := XP_LEVELS[level]
	return clampf(float(xp - lo) / float(hi - lo), 0.0, 1.0)


func say(text: String, color: Color = Color(0.55, 0.95, 1.0)) -> void:
	message.emit(text, color)


func has_joypad() -> bool:
	return Input.get_connected_joypads().size() > 0 and not using_mouse


## Button label for prompts, depending on the active device.
func btn(pad: String, key: String) -> String:
	return "(" + pad + ")" if has_joypad() else "[" + key + "]"


func _input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	var jm := event as InputEventJoypadMotion
	if mm != null and mm.relative.length() > 2.0:
		using_mouse = true
	elif event is InputEventMouseButton:
		using_mouse = true
	elif event is InputEventJoypadButton:
		using_mouse = false
	elif jm != null and absf(jm.axis_value) > 0.4:
		using_mouse = false


# ------------------------------------------------------------------ input map
func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.device = -1
	return e


func _jb(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	return e


func _ja(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	e.device = -1
	return e


func _mb(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.device = -1
	return e


func _add(action: String, events: Array, deadzone: float = 0.25) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, deadzone)
	for e in events:
		InputMap.action_add_event(action, e)


func _setup_input() -> void:
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _ja(JOY_AXIS_LEFT_X, -1.0)], 0.2)
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _ja(JOY_AXIS_LEFT_X, 1.0)], 0.2)
	_add("move_up", [_key(KEY_W), _key(KEY_UP), _ja(JOY_AXIS_LEFT_Y, -1.0)], 0.2)
	_add("move_down", [_key(KEY_S), _key(KEY_DOWN), _ja(JOY_AXIS_LEFT_Y, 1.0)], 0.2)
	_add("aim_left", [_ja(JOY_AXIS_RIGHT_X, -1.0)], 0.25)
	_add("aim_right", [_ja(JOY_AXIS_RIGHT_X, 1.0)], 0.25)
	_add("aim_up", [_ja(JOY_AXIS_RIGHT_Y, -1.0)], 0.25)
	_add("aim_down", [_ja(JOY_AXIS_RIGHT_Y, 1.0)], 0.25)
	_add("fire", [_ja(JOY_AXIS_TRIGGER_RIGHT, 1.0), _mb(MOUSE_BUTTON_LEFT), _key(KEY_J)], 0.3)
	_add("focus", [_ja(JOY_AXIS_TRIGGER_LEFT, 1.0), _mb(MOUSE_BUTTON_RIGHT), _key(KEY_SHIFT)], 0.3)
	_add("next_weapon", [_jb(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_E), _mb(MOUSE_BUTTON_WHEEL_DOWN)])
	_add("prev_weapon", [_jb(JOY_BUTTON_LEFT_SHOULDER), _key(KEY_Q), _mb(MOUSE_BUTTON_WHEEL_UP)])
	_add("reload", [_jb(JOY_BUTTON_X), _key(KEY_R)])
	_add("interact", [_jb(JOY_BUTTON_A), _key(KEY_F)])
	_add("locator", [_jb(JOY_BUTTON_Y), _jb(JOY_BUTTON_RIGHT_STICK), _key(KEY_TAB)])
	_add("pause", [_jb(JOY_BUTTON_START), _key(KEY_ESCAPE), _key(KEY_P)])
	_add("confirm", [_jb(JOY_BUTTON_A), _jb(JOY_BUTTON_START), _key(KEY_ENTER), _key(KEY_SPACE)])
	_add("back", [_jb(JOY_BUTTON_B), _jb(JOY_BUTTON_BACK), _key(KEY_BACKSPACE)])
