class_name SubwayMenu
extends Control
## Destination picker shown at a subway console. Lists every area except the current one,
## with its computer status. Pauses the game while open.

var current_area := ""
var _first: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.04, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(200, 90)
	box.size = Vector2(240, 180)
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := Label.new()
	title.text = "SUBWAY — CHOOSE A DESTINATION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
	box.add_child(title)
	for id in Game.AREA_ORDER:
		if id == current_area:
			continue  # you're already here
		var b := Button.new()
		var done := Game.terminals_online.has(id)
		b.text = "%s   ·   %s" % [str(Game.AREAS[id]["name"]), "COMPUTER ONLINE" if done else "computer offline"]
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(_go.bind(id))
		box.add_child(b)
		if _first == null:
			_first = b
	var cancel := Button.new()
	cancel.text = "Stay here"
	cancel.pressed.connect(_close)
	box.add_child(cancel)
	_first.grab_focus()


func _go(id: String) -> void:
	Sfx.play("online", -6.0, 0.0)
	get_tree().paused = false
	queue_free()  # the area is kept in memory: don't leave the menu open in it
	Game.request_travel(id)


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
