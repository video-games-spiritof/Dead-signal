class_name ShopMenu
extends Control
## SHOP overlay (title screen): where the credits earned by each run (Game.pay_credits) get spent.
## For sale: the first half of Green's and White's cell keys (Game.RIVALS), for good.

signal closed

const ROW_Y := 130.0
const ROW_H := 62.0

var _money: Label
var _rows: Dictionary = {}  ## rival -> {"buy": Button, "state": Label, "ship": Sprite}
var _back: Button


func _ready() -> void:
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label("SHOP", Vector2(0, 30), 640, 24, Color(0.6, 0.9, 1.0), true)
	_money = _label("", Vector2(0, 68), 640, 16, Color(1.0, 0.85, 0.4), true)
	var y := ROW_Y
	for id: String in Game.RIVALS:
		_add_row(id, y)
		y += ROW_H
	_label("The other halves are somewhere on the ship. Whatever you find or buy stays yours.",
		Vector2(0, y + 4), 640, 10, Color(0.5, 0.55, 0.6), true)
	_back = Button.new()
	_back.text = "Back"
	_back.position = Vector2(270, 300)
	_back.size = Vector2(100, 24)
	_back.pressed.connect(close)
	add_child(_back)
	_refresh()
	_focus_first()


func _add_row(id: String, y: float) -> void:
	var color: Color = Game.RIVALS[id]["color"]
	var icons := []
	for flag in [Game.HALF_SHOP, Game.HALF_SHIP]:
		var at := AtlasTexture.new()
		at.atlas = HalfKey.SHEET
		at.region = Rect2(HalfKey.frame_of(id, flag) * 64, 0, 64, 40)
		var tr := TextureRect.new()
		tr.texture = at
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(48, 30)
		tr.position = Vector2(110, y)
		add_child(tr)
		icons.append(tr)
	_label("%s CELL KEY, FIRST HALF" % id.to_upper(), Vector2(176, y - 4), 240, 13, color)
	var state := _label("", Vector2(176, y + 16), 240, 10, Color(0.6, 0.65, 0.7))
	var buy := Button.new()
	buy.position = Vector2(420, y)
	buy.size = Vector2(120, 26)
	buy.pressed.connect(_buy.bind(id))
	add_child(buy)
	_rows[id] = {"buy": buy, "state": state, "icons": icons}


func _refresh() -> void:
	_money.text = "%d CREDITS" % Game.credits
	for id in _rows:
		var flags := int(Game.rivals[id])
		var owned := flags & Game.HALF_SHOP != 0
		var ship := flags & Game.HALF_SHIP != 0
		var row: Dictionary = _rows[id]
		var buy := row["buy"] as Button
		buy.text = "OWNED" if owned else "%d CREDITS" % Game.HALF_PRICE
		buy.disabled = owned or Game.credits < Game.HALF_PRICE
		buy.focus_mode = Control.FOCUS_NONE if buy.disabled else Control.FOCUS_ALL
		(row["icons"][0] as Control).modulate = Color.WHITE if owned else Color(0.22, 0.22, 0.26)
		(row["icons"][1] as Control).modulate = Color.WHITE if ship else Color(0.22, 0.22, 0.26)
		var text := "Other half: %s" % ("found" if ship else "not found yet")
		if flags & Game.BEATEN:
			text = "Beaten: he's yours to play"
		elif owned and ship:
			text = "Key complete: open the %s cell" % id
		(row["state"] as Label).text = text


func _focus_first() -> void:
	for id in _rows:
		if not (_rows[id]["buy"] as Button).disabled:
			(_rows[id]["buy"] as Button).grab_focus()
			return
	_back.grab_focus()


func _buy(id: String) -> void:
	if Game.buy_half(id):
		Sfx.play("levelup", 0.0, 0.0)
	else:
		Sfx.play("denied", 0.0, 0.0)
	_refresh()
	_focus_first()


func _label(text: String, pos: Vector2, width: float, font_size: int, color: Color, centered: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, font_size + 10)
	if centered:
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
