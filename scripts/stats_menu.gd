class_name StatsMenu
extends Control
## STATS overlay (title screen): change any character's or monster's stats to test the balance.
## Left: the list (a * marks changed entries). Right: the selected entry's stats.
## On a stat: LEFT / RIGHT (or the - / + buttons) change it, hold Shift / a shoulder for ×10.
## Every change is saved right away (Balance, user://balance.cfg) and kept across restarts.

signal closed

const CHANGED := Color(1.0, 0.85, 0.4)
const NORMAL := Color(0.85, 0.9, 0.95)

var _entries: Dictionary = {}  # id -> list Button
var _names: Dictionary = {}  # id -> display name
var _id := ""
var _title: Label
var _rows: VBoxContainer
var _stat_btns: Dictionary = {}  # stat -> Button
var _reset_entry: Button
var _hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.position = Vector2(24, 10)
	root.size = Vector2(592, 340)
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	var title := Label.new()
	title.text = "STATS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	root.add_child(title)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	# left: every character, monster and boss
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(190, 0)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	_header(list, "CHARACTERS")
	for c in Game.CHARACTER_ORDER:
		_entry(list, c, str(Game.CHARACTERS[c]["name"]).capitalize())
	_header(list, "SHOP")
	_entry(list, "shop", "Prices")
	_header(list, "MONSTERS")
	for m in Balance.MONSTERS:
		_entry(list, m[0], m[1])
	_header(list, "BOSSES")
	for b in Balance.BOSSES:
		_entry(list, b[0], b[1])

	# right: the selected entry
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", 4)
	body.add_child(panel)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 15)
	_title.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	panel.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	panel.add_child(_rows)
	_reset_entry = Button.new()
	_reset_entry.text = "Reset this one"
	_reset_entry.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_reset_entry.pressed.connect(_on_reset_entry)
	panel.add_child(_reset_entry)

	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color(0.55, 0.6, 0.65))
	_hint.text = "LEFT / RIGHT: change  (Shift / LB RB: x10)    Changes are saved and kept    %s: back" \
		% Game.btn("B", "ESC")
	root.add_child(_hint)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	var reset_all := Button.new()
	reset_all.text = "Reset everything"
	reset_all.pressed.connect(_on_reset_all)
	bottom.add_child(reset_all)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(close)
	bottom.add_child(back)

	_show(Game.CHARACTER_ORDER[0])
	(_entries[_id] as Button).grab_focus()


func _header(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(0.55, 0.6, 0.65))
	parent.add_child(l)


func _entry(parent: Control, id: String, label: String) -> void:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 17)
	b.focus_entered.connect(_show.bind(id))
	b.pressed.connect(_enter_stats)
	parent.add_child(b)
	_entries[id] = b
	_names[id] = label
	_refresh_entry(id)


func _refresh_entry(id: String) -> void:
	var b: Button = _entries[id]
	var mod := Balance.is_modified(id)
	b.text = ("* " if mod else "  ") + str(_names[id])
	b.add_theme_color_override("font_color", CHANGED if mod else NORMAL)


## fill the right panel with the entry's stats
func _show(id: String) -> void:
	if id == _id and not _stat_btns.is_empty():
		return
	_id = id
	_title.text = str(_names[id]).to_upper()
	for c in _rows.get_children():
		c.queue_free()
	_stat_btns.clear()
	var stats := Balance.stats_of(id)
	for stat in stats:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_rows.add_child(row)
		var l := Label.new()
		l.text = str(stats[stat][0])
		l.custom_minimum_size = Vector2(110, 0)
		row.add_child(l)
		var minus := _small_btn("-", _step.bind(stat, -1.0))
		row.add_child(minus)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 18)
		b.gui_input.connect(_on_stat_input.bind(stat))
		b.pressed.connect(_step.bind(stat, 1.0))
		row.add_child(b)
		row.add_child(_small_btn("+", _step.bind(stat, 1.0)))
		_stat_btns[stat] = b
	_link_focus()
	_refresh_stats()


func _small_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE  # mouse only: the pad uses LEFT / RIGHT on the value
	b.custom_minimum_size = Vector2(18, 18)
	b.pressed.connect(cb)
	return b


## up / down walk the stats, then "Reset this one"; left on the first column goes back to the list
func _link_focus() -> void:
	var btns: Array = _stat_btns.values()
	for i in btns.size():
		var b: Button = btns[i]
		b.focus_neighbor_top = b.get_path_to(btns[i - 1] if i > 0 else _reset_entry)
		b.focus_neighbor_bottom = b.get_path_to(btns[i + 1] if i + 1 < btns.size() else _reset_entry)
	_reset_entry.focus_neighbor_top = _reset_entry.get_path_to(btns[-1])
	_reset_entry.focus_neighbor_bottom = _reset_entry.get_path_to(btns[0])
	_reset_entry.focus_neighbor_left = _reset_entry.get_path_to(_entries[_id])


func _refresh_stats() -> void:
	var stats := Balance.stats_of(_id)
	for stat in _stat_btns:
		var spec: Array = stats[stat]
		var v := Balance.value(_id, stat)
		var b: Button = _stat_btns[stat]
		var text := _fmt(v, int(spec[4])) + str(spec[5])
		if Balance.is_modified(_id, stat):
			text += "   (was %s)" % _fmt(Balance.default_value(_id, stat), int(spec[4]))
			b.add_theme_color_override("font_color", CHANGED)
		else:
			b.remove_theme_color_override("font_color")
		b.text = text
	_reset_entry.disabled = not Balance.is_modified(_id)
	_refresh_entry(_id)


func _fmt(v: float, decimals: int) -> String:
	if decimals == 0 or is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return String.num(v, decimals)


func _enter_stats() -> void:
	if not _stat_btns.is_empty():
		(_stat_btns.values()[0] as Button).grab_focus()


## one step of a stat (bigger steps for big numbers, like boss health)
func _step(stat: String, dir: float, big: bool = false) -> void:
	var spec: Array = Balance.stats_of(_id)[stat]
	var step := float(spec[1])
	var v := Balance.value(_id, stat)
	if stat == "hp" and not Balance.is_character(_id):
		step = 1.0 if v < 50.0 else (5.0 if v < 300.0 else 25.0)
	if big or Input.is_key_pressed(KEY_SHIFT):
		step *= 10.0
	Balance.set_value(_id, stat, v + dir * step)
	Sfx.play("beep", -12.0, 0.1)
	_refresh_stats()


func _on_stat_input(event: InputEvent, stat: String) -> void:
	var big := not (event is InputEventMouseButton) \
		and (event.is_action_pressed("prev_weapon") or event.is_action_pressed("next_weapon"))
	if event.is_action_pressed("ui_right", true) or (big and event.is_action_pressed("next_weapon")):
		_step(stat, 1.0, big)
		accept_event()
	elif event.is_action_pressed("ui_left", true) or (big and event.is_action_pressed("prev_weapon")):
		_step(stat, -1.0, big)
		accept_event()


func _on_reset_entry() -> void:
	Balance.reset(_id)
	_refresh_stats()
	_enter_stats()


func _on_reset_all() -> void:
	Balance.reset_all()
	for id in _entries:
		_refresh_entry(id)
	_refresh_stats()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		var f := get_viewport().gui_get_focus_owner()
		if f != null and not (f in _entries.values()):
			(_entries[_id] as Button).grab_focus()  # from the stats: back to the list first
		else:
			close()


func close() -> void:
	closed.emit()
	queue_free()
