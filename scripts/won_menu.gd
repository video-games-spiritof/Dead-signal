class_name WonMenu
extends Control
## What a chest (shop) or a daily safe (title screen) held, one line after the other.

signal closed

var title := ""
var lines: Array[String] = []


func _ready() -> void:
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_line(title, 60, 18, ShopMenu.GOLD)
	for i in lines.size():
		var l := _line(lines[i], 110 + i * 28, 15, Color(0.9, 0.93, 1.0))
		l.modulate.a = 0.0
		var tw := l.create_tween()
		tw.tween_interval(0.25 + i * 0.35)
		tw.tween_callback(func() -> void: Sfx.play("beep", -4.0, 0.0))
		tw.tween_property(l, "modulate:a", 1.0, 0.2)
	var ok := Button.new()
	ok.text = "Take them" if lines.size() > 1 else "Take it"
	ok.position = Vector2(260, 276)
	ok.size = Vector2(120, 26)
	ok.pressed.connect(close)
	add_child(ok)
	ok.grab_focus()


func _line(text: String, y: float, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(640, font_size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()
