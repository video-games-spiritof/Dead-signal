class_name AwardsMenu
extends Control
## ACHIEVEMENTS overlay (title screen): all of them, with how far the ones that count something have got.

signal closed

const ROW := Vector2(292, 48)

var _scroll: ScrollContainer


func _ready() -> void:
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	for line: Array in [["ACHIEVEMENTS", 8, 20, Color(0.6, 0.9, 1.0)], ["%d / %d" % [Awards.got.size(), Awards.LIST.size()], 34, 14, Awards.GOLD]]:
		var l := Awards._text(self, line[0], Rect2(0, line[1], 640, 18), line[2], line[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(20, 60)
	_scroll.size = Vector2(606, 258)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	_scroll.add_child(grid)
	for id: String in Awards.LIST:
		grid.add_child(_row(id))
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(270, 326)
	back.size = Vector2(100, 24)
	back.pressed.connect(close)
	add_child(back)
	back.grab_focus()


func _row(id: String) -> Control:
	var info: Dictionary = Awards.LIST[id]
	var has := Awards.got.has(id)
	var row := Control.new()
	var desc := Rect2(52, 18, 234, 28)
	desc.size.y = maxf(desc.size.y, Awards._tall(str(info["desc"]), desc.size.x, 9))
	row.custom_minimum_size = Vector2(ROW.x, maxf(ROW.y, desc.end.y + 2))  # as high as its text
	var tr := TextureRect.new()
	tr.texture = Awards.picture(id)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = Vector2(2, 3)
	tr.size = Vector2(42, 42)
	tr.modulate = Color.WHITE if has else Color(0.2, 0.22, 0.27)
	row.add_child(tr)
	Awards._text(row, str(info["name"]), Rect2(52, 3, 180, 16), 12, Awards.GOLD if has else Color(0.6, 0.65, 0.72))
	Awards._text(row, str(info["desc"]), desc, 9, Color(0.86, 0.9, 0.95) if has else Color(0.5, 0.55, 0.62))
	if info.has("n") and not has and int(info["n"]) > 1:
		var l := Awards._text(row, "%d / %d" % [Awards.total(info["of"]), info["n"]], Rect2(228, 4, 60, 14), 10, Color(0.6, 0.9, 1.0))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return row


func _process(delta: float) -> void:
	_scroll.scroll_vertical += roundi(Input.get_axis("ui_up", "ui_down") * delta * 420.0)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()
