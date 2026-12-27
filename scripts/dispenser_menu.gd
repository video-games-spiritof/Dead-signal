class_name DispenserMenu
extends Control
## What a dispenser sells (Game.SOLD), paid with the credits saved by earlier runs. What you buy goes
## in your inventory. The game goes on meanwhile.

const WHAT := {"medkit": "Gives back 40% of your max health.", "shield": "Absorbs 30 damage. One active at a time.",
	"ammo": "For any weapon."}
const CARD := Vector2(120, 178)
const GOLD := Color(1.0, 0.85, 0.4)
const GREY := Color(0.65, 0.7, 0.76)

var sells := "drugs"  ## a Game.SOLD key
var _money: Label
var _buy: Dictionary = {}  ## kind -> its button
var _have: Dictionary = {}  ## kind -> how many you carry


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.03, 0.03, 0.8)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, Dispenser.NAMES[sells], Rect2(0, 40, 640, 26), 20, Dispenser.GLOWS[sells])
	_money = _label(self, "", Rect2(0, 70, 640, 18), 13, GOLD)
	var kinds: Array = Game.SOLD[sells]
	var x := 320.0 - (kinds.size() * (CARD.x + 5) - 5) / 2.0
	for kind: String in kinds:
		_card(kind, x)
		x += CARD.x + 5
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
	var base := Game.base_kind(kind)
	var box := Panel.new()
	box.position = Vector2(x, 104)
	box.size = CARD
	box.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "Screen"))
	add_child(box)
	var pic := AtlasTexture.new()
	pic.atlas = InventoryMenu.ITEMS
	pic.region = InventoryMenu.region(kind)
	var tr := TextureRect.new()
	tr.texture = pic
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = Vector2(CARD.x / 2 - 22, 6)
	tr.size = Vector2(44, 44)
	box.add_child(tr)
	var special := ":" in kind
	_label(box, Game.kind_name(kind), Rect2(4, 50, CARD.x - 8, 30), 11, DroppedItem.tint(kind) if special else Color.WHITE)
	var does := Game.mix_text(Game.mix_of(kind))
	_label(box, WHAT[base] if not special else ("Heals, and: %s." % does if base == "medkit" else "Each attack: %s." % does), Rect2(6, 81, CARD.x - 12, 40), 9, GREY)
	_have[kind] = _label(box, "", Rect2(0, 126, CARD.x, 14), 9, GREY)
	var b := Button.new()
	b.position = Vector2(8, 144)
	b.size = Vector2(CARD.x - 16, 24)
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(_pay.bind(kind))
	box.add_child(b)
	_buy[kind] = b


## is there room for what it gives at once?
func _room(kind: String) -> bool:
	return Game.item_count(Net.my_id, kind) + Game.sold_count(kind) <= Game.MAX_STACK


func _refresh() -> void:
	_money.text = "YOUR CREDITS:  %d" % Game.credits
	for kind: String in _buy:
		var price := Game.sold_price(kind)
		var b := _buy[kind] as Button
		var full := not _room(kind)
		b.disabled = full or Game.credits < price
		b.text = "Inventory full" if full else ("%d credits" % price if Game.sold_count(kind) == 1 else "%d for %d credits" % [Game.sold_count(kind), price])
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
	var price := Game.sold_price(kind)
	if Game.credits < price or not _room(kind):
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
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
