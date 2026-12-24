class_name DispenserMenu
extends Control
## What the drug dispenser sells (Game.DRUGS), paid with the credits saved by earlier runs. What you buy goes
## in your inventory. Pauses the game while open (solo).

const GREEN := Color(0.45, 1.0, 0.75)
const GOLD := Color(1.0, 0.85, 0.4)
const GREY := Color(0.65, 0.7, 0.76)

var _money: Label
var _buy: Dictionary = {}  ## kind -> its button
var _have: Dictionary = {}  ## kind -> how many you carry


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.03, 0.03, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, "DRUG DISPENSER", Rect2(0, 40, 640, 26), 20, GREEN)
	_money = _label(self, "", Rect2(0, 70, 640, 18), 13, GOLD)
	var x := 130.0
	for kind: String in Game.DRUGS:
		_card(kind, x)
		x += 200.0
	var back := Button.new()
	back.text = "Close"
	back.position = Vector2(270, 300)
	back.size = Vector2(100, 24)
	back.pressed.connect(_close)
	add_child(back)
	_refresh()
	for b: Button in _buy.values() + [back]:
		if not b.disabled:
			b.grab_focus()
			break


func _card(kind: String, x: float) -> void:
	var d: Dictionary = Game.DRUGS[kind]
	var box := Panel.new()
	box.position = Vector2(x, 104)
	box.size = Vector2(180, 176)
	box.add_theme_stylebox_override("panel", get_theme_stylebox("normal", "Button"))
	add_child(box)
	var pic := AtlasTexture.new()
	pic.atlas = InventoryMenu.ITEMS
	pic.region = InventoryMenu.region(kind)
	var tr := TextureRect.new()
	tr.texture = pic
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = Vector2(62, 8)
	tr.size = Vector2(56, 56)
	box.add_child(tr)
	_label(box, d["name"], Rect2(0, 66, 180, 18), 14, Color.WHITE)
	_label(box, d["desc"], Rect2(8, 86, 164, 28), 10, GREY)
	_have[kind] = _label(box, "", Rect2(0, 120, 180, 14), 10, GREY)
	var b := Button.new()
	b.position = Vector2(20, 142)
	b.size = Vector2(140, 24)
	b.pressed.connect(_pay.bind(kind))
	box.add_child(b)
	_buy[kind] = b


func _refresh() -> void:
	_money.text = "YOUR CREDITS:  %d" % Game.credits
	for kind: String in _buy:
		var price := Balance.price(Game.DRUGS[kind]["price"])
		var b := _buy[kind] as Button
		var full := not Game.room_for(Net.my_id, kind)
		b.disabled = full or Game.credits < price
		b.text = "Inventory full" if full else "Buy: %d credits" % price
		(_have[kind] as Label).text = "You carry %d / %d" % [Game.item_count(Net.my_id, kind), Game.MAX_STACK]


## online the game goes on: what you carry can change, and so can your health
func _process(_delta: float) -> void:
	var w := Game.areas.get(Game.current_area) as World
	var p: Player = w.player_by_peer(Net.my_id) if w else null
	if p == null or p.dead or w.state != "play":
		_close()
		return
	_refresh()


func _pay(kind: String) -> void:
	var price := Balance.price(Game.DRUGS[kind]["price"])
	if Game.credits < price or not Game.room_for(Net.my_id, kind):
		return
	Game.spend_credits(price)
	Net.request_item("bought", kind)
	Sfx.play("online", -6.0, 0.3)
	_refresh()


func _label(to: Control, text: String, at: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = text
	l.position = at.position
	l.size = at.size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)
	return l


func _close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
