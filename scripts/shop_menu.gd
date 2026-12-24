class_name ShopMenu
extends Control
## SHOP overlay (title screen): where the credits earned by each run (Game.pay_credits) get spent, for good:
## the chest (random things), the Soldier kit, the first half of Green's and White's cell keys, perks for the slot machine and
## the devil deals, tracks for the music tape, and the side-grades of the
## characters already unlocked (Game.shop_items).

signal closed

const TOOLS := preload("res://assets/icons/tools.png")
const DIM := Color(0.55, 0.6, 0.66)
const GOLD := Color(1.0, 0.85, 0.4)

var _money: Label
var _rows: Dictionary = {}  ## item (or "chest") -> {"buy": Button, "state": Label, "icons": Array}
var _back: Button
var _list: VBoxContainer
var _won: Control  ## what the chest just gave


func _ready() -> void:
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, "SHOP", Rect2(0, 8, 640, 30), 20, Color(0.6, 0.9, 1.0), true)
	_money = _label(self, "", Rect2(0, 34, 640, 22), 14, GOLD, true)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(70, 62)
	scroll.size = Vector2(500, 256)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	_row("chest", "CHEST", GOLD, [])
	_perks("kit", "GEAR", GOLD)
	_header("CELL KEYS")
	for item in Game.shop_items():
		if item.begins_with("half:"):
			var id := item.get_slice(":", 1)
			var icons := []
			for flag in [Game.HALF_SHOP, Game.HALF_SHIP]:
				icons.append(_icon(InventoryMenu.HALVES, Rect2(InventoryMenu.half_frame(id, flag) * 64, 0, 64, 40), Vector2(34, 22)))
			_row(item, Game.item_name(item), Game.RIVALS[id]["color"], icons)
	for part: Array in [["slot", "SLOT MACHINE", Color(1.0, 0.6, 0.85)], ["deal", "DEVIL DEALS", Color(1.0, 0.5, 0.4)],
			["tape", "MUSIC TAPES", Game.TAPE_COLOR]]:
		_perks(part[0], part[1], part[2])
	var who := ""
	for item in Game.shop_items():
		if item.begins_with("side:"):
			var c := item.get_slice(":", 1)
			if c != who:
				who = c
				_header("SIDE-GRADES: %s" % str(Game.CHARACTERS[c]["name"]))
			var i := int(item.get_slice(":", 2))
			var base: Dictionary = Game.tools_for(c)[i % Game.SIDE]
			var tool: Dictionary = base.merged(Game.SIDE_GRADES[c][i]["set"], true)
			_row(item, "%s  (%s)" % [Game.item_name(item), str(base["name"]).to_lower()],
				(Game.CHARACTERS[c]["color"] as Color).lightened(0.25),
				[_icon(TOOLS, Rect2(int(tool["icon"]) * 160, 0, 160, 80), Vector2(64, 32))])
	_header("Side-grades you own join the upgrades drawn by the slot machine.")
	_back = Button.new()
	_back.text = "Back"
	_back.position = Vector2(270, 326)
	_back.size = Vector2(100, 24)
	_back.pressed.connect(close)
	add_child(_back)
	_refresh()
	_focus("chest")


func _perks(part: String, title: String, color: Color) -> void:
	_header(title)
	for id: String in Game.PERKS:
		if Game.PERKS[id]["for"] == part:
			_row(id, Game.item_name(id), color, [])


func _header(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", DIM)
	_list.add_child(l)


func _icon(sheet: Texture2D, region: Rect2, at_size: Vector2) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = region
	var tr := TextureRect.new()
	tr.texture = at
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.size = at_size
	return tr


func _row(item: String, title: String, color: Color, icons: Array) -> void:
	var row := Control.new()
	row.custom_minimum_size = Vector2(0, 40)
	_list.add_child(row)
	var x := 2.0
	for i: TextureRect in icons:
		i.position = Vector2(x, 3 + (32 - i.size.y) / 2.0)
		x += i.size.x
		row.add_child(i)
	_label(row, title, Rect2(78, 0, 290, 16), 12, color)
	var state := _label(row, "", Rect2(78, 15, 282, 24), 9, DIM)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buy := Button.new()
	buy.position = Vector2(368, 6)
	buy.size = Vector2(116, 24)
	buy.pressed.connect(_buy.bind(item))
	row.add_child(buy)
	_rows[item] = {"buy": buy, "state": state, "icons": icons}


func _refresh() -> void:
	_money.text = "%d CREDITS" % Game.credits
	for item: String in _rows:
		var row: Dictionary = _rows[item]
		var buy := row["buy"] as Button
		var state := row["state"] as Label
		if item == "chest":
			var left := Game.chest_pool().size()
			state.text = "%d things from this shop, at random, never one you already have" % Game.CHEST_ITEMS
			if left < Game.CHEST_ITEMS:
				state.text = "Only %d thing%s left to buy: not enough to fill a chest" % [left, "" if left == 1 else "s"]
				if left == 0:
					state.text = "Nothing left to put in a chest"
			_price(buy, Balance.price("chest"), false, left < Game.CHEST_ITEMS)
			continue
		var owned := Game.item_owned(item)
		_price(buy, Game.item_price(item), owned, false)
		if Game.PERKS.has(item):
			state.text = str(Game.PERKS[item]["desc"])
			continue
		if item.begins_with("side:"):
			state.text = str(Game.SIDE_GRADES[item.get_slice(":", 1)][int(item.get_slice(":", 2))]["desc"])
			continue
		var id := item.get_slice(":", 1)
		var flags := int(Game.rivals[id])
		var ship := flags & Game.HALF_SHIP != 0
		(row["icons"][0] as Control).modulate = Color.WHITE if owned else Color(0.22, 0.22, 0.26)
		(row["icons"][1] as Control).modulate = Color.WHITE if ship else Color(0.22, 0.22, 0.26)
		state.text = "Other half, hidden in the facility: %s" % ("found" if ship else "not found yet")
		if flags & Game.BEATEN:
			state.text = "Beaten: he's yours to play"
		elif owned and ship:
			state.text = "Key complete: open the %s cell" % id


func _price(buy: Button, price: int, owned: bool, blocked: bool) -> void:
	buy.text = "OWNED" if owned else ("%d CREDITS" % price if price > 0 else "FREE")
	buy.disabled = owned or blocked or Game.credits < price


## back on what was just bought, or the next thing that can be
func _focus(item: String) -> void:
	var order := _rows.keys()
	var from := maxi(0, order.find(item))
	for k in order.size():
		var b := _rows[order[(from + k) % order.size()]]["buy"] as Button
		if not b.disabled:
			b.grab_focus()
			return
	_back.grab_focus()


func _buy(item: String) -> void:
	if item == "chest":
		var got := Game.open_chest()
		_refresh()
		if got.is_empty():
			Sfx.play("denied", 0.0, 0.0)
			_focus(item)
		else:
			Sfx.play("online", 0.0, 0.0)
			_show_won(got)
		return
	Sfx.play("levelup" if Game.buy_item(item) else "denied", 0.0, 0.0)
	_refresh()
	_focus(item)


## the chest's contents, one after the other
func _show_won(items: Array[String]) -> void:
	_won = Control.new()
	_won.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_won)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_won.add_child(bg)
	_label(_won, "THE CHEST HOLDS", Rect2(0, 60, 640, 30), 18, GOLD, true)
	for i in items.size():
		var l := _label(_won, Game.item_name(items[i]), Rect2(0, 110 + i * 28, 640, 24), 15, Color(0.9, 0.93, 1.0), true)
		l.modulate.a = 0.0
		var tw := l.create_tween()
		tw.tween_interval(0.25 + i * 0.35)
		tw.tween_callback(func() -> void: Sfx.play("beep", -4.0, 0.0))
		tw.tween_property(l, "modulate:a", 1.0, 0.2)
	var ok := Button.new()
	ok.text = "Take them"
	ok.position = Vector2(260, 276)
	ok.size = Vector2(120, 26)
	ok.pressed.connect(_close_won)
	_won.add_child(ok)
	ok.grab_focus()


func _close_won() -> void:
	_won.queue_free()
	_won = null
	_focus("chest")


func _label(parent: Control, text: String, r: Rect2, font_size: int, color: Color, centered: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position
	l.size = r.size
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _won:
			_close_won()
		else:
			close()


func close() -> void:
	closed.emit()
	queue_free()
