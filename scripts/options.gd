class_name OptionsMenu
extends Control
## Options overlay (from the title screen or the pause menu).
## Rebind every action for keyboard/mouse and for controller, toggle auto-reload.
## Settings are saved to user://settings.cfg as soon as they change.

signal closed

const LISTEN_TIMEOUT := 6.0

var _rows: Dictionary = {}  # action -> [kb Button, pad Button]
var _auto: CheckButton
var _back: Button
var _hint: Label
var _listen_action := ""
var _listen_slot := -1
var _listen_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.position = Vector2(80, 14)
	root.size = Vector2(480, 334)
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var title := Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	root.add_child(title)

	_auto = CheckButton.new()
	_auto.text = "Auto-reload when the magazine is empty"
	_auto.button_pressed = Game.auto_reload
	_auto.toggled.connect(_on_auto_toggled)
	root.add_child(_auto)

	var header := _grid_row(root)
	for t in ["ACTION", "KEYBOARD / MOUSE", "CONTROLLER"]:
		var l := Label.new()
		l.text = t
		l.add_theme_color_override("font_color", Color(0.55, 0.6, 0.65))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(l)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for spec in Game.ACTIONS:
		var action: String = spec[0]
		var row := _grid_row(list)
		var l := Label.new()
		l.text = spec[1]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var pair: Array[Button] = []
		for slot in 2:
			var b := Button.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 18)
			b.pressed.connect(_start_listen.bind(action, slot))
			row.add_child(b)
			pair.append(b)
		_rows[action] = pair

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	_hint.custom_minimum_size = Vector2(0, 14)
	root.add_child(_hint)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.pressed.connect(_on_reset)
	bottom.add_child(reset)
	_back = Button.new()
	_back.text = "Back"
	_back.pressed.connect(close)
	bottom.add_child(_back)

	_refresh()
	_auto.grab_focus()


func _grid_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	return row


func _refresh() -> void:
	for action in _rows:
		var b: Array = Game.bindings[action]
		for slot in 2:
			var btn: Button = _rows[action][slot]
			btn.text = Game.binding_name(b[slot])
	_hint.text = "Select an input to change it. %s: back" % Game.btn("B", "ESC")


func _on_auto_toggled(on: bool) -> void:
	Game.auto_reload = on
	Game.save_settings()


func _on_reset() -> void:
	Game.reset_bindings()
	_refresh()


func _start_listen(action: String, slot: int) -> void:
	_listen_action = action
	_listen_slot = slot
	_listen_t = 0.0
	var btn: Button = _rows[action][slot]
	btn.text = "press a key or click…" if slot == 0 else "press a button or stick…"
	_hint.text = "Waiting for input  —  ESC cancels, DELETE clears" if slot == 0 \
		else "Waiting for controller input  —  ESC cancels"


func _stop_listen() -> void:
	_listen_action = ""
	_listen_slot = -1
	_refresh()


func _process(delta: float) -> void:
	if _listen_action != "":
		_listen_t += delta
		if _listen_t > LISTEN_TIMEOUT:
			_stop_listen()


func _input(event: InputEvent) -> void:
	if _listen_action == "":
		return
	get_viewport().set_input_as_handled()
	if _listen_t < 0.2:  # ignore the press that opened the prompt
		return
	var key := event as InputEventKey
	if key != null and key.pressed and key.physical_keycode == KEY_ESCAPE:
		_stop_listen()
		return
	if _listen_slot == 0 and key != null and key.pressed and key.physical_keycode == KEY_DELETE:
		Game.set_binding(_listen_action, 0, {})
		_stop_listen()
		return
	var d := Game.event_to_binding(event, _listen_slot == 1)
	if d.is_empty():
		return
	Game.set_binding(_listen_action, _listen_slot, d)
	var btn: Button = _rows[_listen_action][_listen_slot]
	_stop_listen()
	btn.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _listen_action == "" and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("back")):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()
