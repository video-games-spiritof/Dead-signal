class_name ShopMenu
extends Control
## SHOP overlay (title screen): where the credits earned by each run (Game.pay_credits) get spent.
## Nothing is for sale yet: it only shows the balance.

signal closed


func _ready() -> void:
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label("SHOP", 40, 24, Color(0.6, 0.9, 1.0))
	_label("%d CREDITS" % Game.credits, 84, 16, Color(1.0, 0.85, 0.4))
	_label("Nothing for sale yet", 160, 12, Color(0.55, 0.6, 0.65))
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(270, 300)
	back.size = Vector2(100, 24)
	back.pressed.connect(close)
	add_child(back)
	back.grab_focus()


func _label(text: String, y: float, font_size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(640, font_size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()
