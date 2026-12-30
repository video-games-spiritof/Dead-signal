class_name DispenserMenu
extends RunMenu
## What a dispenser sells (Game.SOLD), paid with the credits saved by earlier runs. What you buy goes
## in your inventory. The game goes on meanwhile.

const WHAT := {"medkit": "Gives back 40% of your max health.", "shield": "Absorbs 30 damage. One active at a time.",
	"overcharge": "+25% damage for 20 s. One active at a time.", "ammo": "For any weapon."}
const CARD := Vector2(180, 178)
const GOLD := Color(1.0, 0.85, 0.4)
const GREY := Color(0.65, 0.7, 0.76)

var sells := "drugs"  ## a Game.SOLD key
var _money: Label
var _buy: Dictionary = {}  ## kind -> its button
var _have: Dictionary = {}  ## kind -> how many you carry


func _ready() -> void:
	_cover(Color(0.01, 0.03, 0.03, 0.8))
	Ui.label(self, Dispenser.NAMES[sells], Rect2(0, 40, 640, 26), 20, Dispenser.GLOWS[sells], true, true)
	_money = Ui.label(self, "", Rect2(0, 70, 640, 18), 13, GOLD, true, true)
	var kinds: Array = Game.SOLD[sells]
	var x := 320.0 - (kinds.size() * (CARD.x + 20) - 20) / 2.0
	for kind: String in kinds:
		_card(kind, x)
		x += CARD.x + 20
	var back := Button.new()
	back.text = "Close"
	back.position = Vector2(270, 300)
	back.size = Vector2(100, 24)
	back.pressed.connect(close)
	add_child(back)
	_refresh()
	for b: Button in _buy.values() + [back]:
		if not b.disabled:
			b.grab_focus()
			break


func _card(kind: String, x: float) -> void:
	var box := Panel.new()
	box.position = Vector2(x, 104)
	box.size = CARD
	box.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "Screen"))
	add_child(box)
	var part := AtlasTexture.new()
	part.atlas = InventoryMenu.ITEMS
	part.region = InventoryMenu.region(kind)
	var pic := TextureRect.new()
	pic.texture = part
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.position = Vector2(CARD.x / 2 - 22, 6)
	pic.size = Vector2(44, 44)
	box.add_child(pic)
	Ui.label(box, Game.kind_name(kind), Rect2(0, 56, CARD.x, 20), 14, Color.WHITE, true, true)
	Ui.label(box, WHAT[kind], Rect2(8, 80, CARD.x - 16, 40), 10, GREY, true, true)
	_have[kind] = Ui.label(box, "", Rect2(0, 124, CARD.x, 14), 10, GREY, true, true)
	var b := Button.new()
	b.position = Vector2(20, 144)
	b.size = Vector2(CARD.x - 40, 24)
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
		close()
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
