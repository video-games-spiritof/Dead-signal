class_name InventoryMenu
extends Control
## What you carry: medkits and the slot machine (to use), your chips, the keys and floppy disks, the relics and
## the bonuses of your deals. Pauses the game while open (solo).

const ITEMS := preload("res://assets/icons/items.png")  ## one 64x64 picture per ITEM_ORDER (tools/render_icons.gd)
const ITEM_ORDER: Array[String] = ["medkit", "slots", "chip", "laboratory", "cantina", "junkyard", "bridge"]
const KEY_ICON := preload("res://assets/icons/key.png")
const MASK_ICON := preload("res://assets/icons/mask_piece.png")
const BLUE := Color(0.6, 0.9, 1.0)
const GOLD := Color(1.0, 0.85, 0.4)
const GREEN := Color(0.5, 1.0, 0.6)
const PINK := Color(1.0, 0.6, 0.85)
const DIM := Color(0.55, 0.6, 0.66)

var _page: Control
var _shown := ""  ## what the page was drawn from
var _heal: Button
var _slot: Button
var _y := 0.0  ## next row of the right column


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.03, 0.93)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, "INVENTORY", Rect2(0, 14, 640, 26), 20, BLUE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := Button.new()
	back.text = "Close"
	back.position = Vector2(270, 326)
	back.size = Vector2(100, 24)
	back.pressed.connect(close)
	add_child(back)
	_draw_page()
	for b: Button in [_heal, _slot, back]:
		if not b.disabled:
			b.grab_focus()
			break


## online, the game goes on: a chip, a key or a wound may come while it's open
func _process(_delta: float) -> void:
	var p := _me()
	if p == null or p.dead or p.world.state != "play":
		close()
	elif _state() != _shown:
		var on_slot := _slot.has_focus()
		var on_heal := _heal.has_focus()
		_draw_page()
		if on_slot or on_heal:
			(_slot if on_slot else _heal).grab_focus()


func _me() -> Player:
	var w := Game.areas.get(Game.current_area) as World
	return w.player_by_peer(Net.my_id) if w else null


func _state() -> String:
	var me := Net.my_id
	return str([Game.medkits_of(me), _me().hp >= _me().max_hp, Game.chips_of(me), Game.spins.get(me, 0), Game.picks_left(me),
		Game.has_slots, Game.keys, Game.relics.size(), Game.cells, Game.mask_this_run, Game.deals.get(me, [])])


func _draw_page() -> void:
	_shown = _state()
	if _page:
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_left()
	_right()


# ------------------------------------------------------------------ to use
func _left() -> void:
	var me := Net.my_id
	var p := _me()
	_label(_page, "TO USE", Rect2(40, 50, 260, 14), 10, DIM)
	var kits := Game.medkits_of(me)
	_heal = _card(66, "medkit", "MEDKIT  x%d" % kits, GREEN,
		"Gives back 40%% of your max health.\nOr press %s at any time." % Game.btn_for("heal"))
	_heal.text = "Use"
	if kits > 0 and p.hp >= p.max_hp:
		_heal.text = "Full health"
	elif kits > 0 and p.heal_mult() <= 0.0:
		_heal.text = "Can't heal"
	_heal.disabled = kits <= 0 or p.hp >= p.max_hp or p.heal_mult() <= 0.0
	_heal.pressed.connect(Net.request_medkit)

	var chips := Game.chips_of(me)
	var price := Game.spin_price(me, "discount" in Game.perks)
	var info := "3 random upgrades, keep one. Each spin costs one more chip than the last."
	if not Game.has_slots:
		info = "Not found yet: it shines in the middle of the Cantina's hall."
	_slot = _card(146, "slots", "SLOT MACHINE", PINK if Game.has_slots else DIM, info)
	_picture(_page, ITEMS, _region("chip"), Rect2(104, 193, 20, 20))
	_label(_page, "x%d" % chips, Rect2(126, 195, 60, 16), 12, PINK)
	_slot.disabled = true
	if Game.picks_left(me) > 0:
		_slot.text = "Choose"
		_slot.disabled = false
	elif not Game.has_slots:
		_slot.text = "Not found"
	elif Game.upgrade_offers(me, p.char_id).is_empty():
		_slot.text = "Nothing left"
	else:
		_slot.text = "Spin: free" if price == 0 else "Spin: %d chip%s" % [price, "" if price == 1 else "s"]
		_slot.disabled = chips < price
	_slot.pressed.connect(_spin)

	var y := 232.0
	for d: Dictionary in Game.deals.get(me, []):
		var deal: Dictionary = Game.DEALS[d["id"]]
		if y == 232.0:
			_label(_page, "DEVIL DEALS", Rect2(40, y, 260, 14), 10, DIM)
			y += 16
		var what := str(deal["bonus"])
		if not d["on"]:
			what = str(deal["malus"])
		elif d["id"] == "leech":
			what += "  (%d/10)" % int(d["n"])
		elif deal.has("n"):
			what = "Used up" if int(d["n"]) <= 0 else "%s  (%d left)" % [what, int(d["n"])]
		_label(_page, "%s:  %s" % [deal["name"], what], Rect2(40, y, 262, 24), 9, GREEN if d["on"] else Color(1.0, 0.5, 0.4), true)
		y += 26


func _card(y: float, item: String, title: String, color: Color, info: String) -> Button:
	var box := Panel.new()
	box.position = Vector2(40, y)
	box.size = Vector2(268, 74)
	box.add_theme_stylebox_override("panel", get_theme_stylebox("normal", "Button"))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(box)
	_picture(box, ITEMS, _region(item), Rect2(6, 9, 54, 54))
	_label(box, title, Rect2(66, 5, 196, 16), 13, color)
	_label(box, info, Rect2(66, 21, 198, 26), 9, DIM.lightened(0.2), true)
	var b := Button.new()
	b.position = Vector2(160, 48)
	b.size = Vector2(102, 22)
	box.add_child(b)
	return b


func _spin() -> void:
	var hud := _me().world.hud
	if Game.picks_left(Net.my_id) <= 0:
		Sfx.play("clank", -2.0, 0.0)
		Net.request_spin("discount" in Game.perks)
	hud.spin_now = true  # the reels open as soon as this closes
	close()


# ------------------------------------------------------------------ found
func _right() -> void:
	_label(_page, "COLLECTED", Rect2(336, 50, 260, 14), 10, DIM)
	_y = 66.0
	if Game.keys > 0:
		_row(KEY_ICON, Rect2(0, 0, 64, 40), "KEY  x%d" % Game.keys, "Opens any locked door", GOLD)
	for id: String in Game.RIVALS:
		var flags := int(Game.rivals.get(id, 0))
		if flags == 0 or flags & Game.BEATEN:
			continue
		var whole := flags & Game.HALF_SHOP and flags & Game.HALF_SHIP
		for flag: int in [Game.HALF_SHOP, Game.HALF_SHIP]:
			if flags & flag:
				_picture(_page, HalfKey.SHEET, Rect2(HalfKey.frame_of(id, flag) * 64, 0, 64, 40), Rect2(338, _y + 1, 32, 20))
		_text("%s CELL KEY%s" % [id.to_upper(), "" if whole else ": HALF"],
			"Opens his cell" if whole else "The other half is %s" % ("on the ship" if flags & Game.HALF_SHOP else "in the shop"),
			Game.RIVALS[id]["color"])
	var disks := Game.VAULT_KEYS.filter(func(a: String) -> bool: return Game.relics.has(a))
	if not disks.is_empty():
		for i in Game.VAULT_KEYS.size():
			var has: bool = Game.VAULT_KEYS[i] in disks
			var c: Color = Game.RELICS[Game.VAULT_KEYS[i]]["color"] if has else Color(0.14, 0.15, 0.17)
			_rect(Rect2(338 + i * 11, _y + 6, 9, 10), c)
			if has:
				_rect(Rect2(340 + i * 11, _y + 6, 4, 3), Color(0.85, 0.87, 0.9))
				_rect(Rect2(339 + i * 11, _y + 11, 7, 4), Color(0.95, 0.94, 0.9))
		_text("FLOPPY DISKS  %d/3" % disks.size(), "All three open the Dormitory's vault", BLUE)
	if Game.mask_this_run:
		_row(MASK_ICON, Rect2(0, 0, 64, 64), "PIECE OF THE PURPLE MASK", "Yours if you win the run", Color(0.85, 0.6, 1.0))
	for area: String in Game.RELICS:
		if Game.relics.has(area) and not area in Game.VAULT_KEYS:
			_row(ITEMS, _region(area), str(Game.RELICS[area]["name"]), "Team: " + str(Game.RELICS[area]["desc"]).to_lower(), GOLD)
	if _y == 66.0:
		_label(_page, "Nothing yet. Keys, floppy disks and relics\nshow here once you find them.", Rect2(338, _y, 260, 40), 10, DIM)


func _row(sheet: Texture2D, region: Rect2, title: String, info: String, color: Color) -> void:
	var tall := 22.0 * region.size.x / region.size.y
	_picture(_page, sheet, region, Rect2(354 - tall / 2.0, _y, tall, 22))
	_text(title, info, color)


func _text(title: String, info: String, color: Color) -> void:
	_label(_page, title, Rect2(380, _y - 2, 230, 14), 11, color)
	_label(_page, info, Rect2(380, _y + 11, 230, 12), 9, DIM.lightened(0.2))
	_y += 28


static func _region(item: String) -> Rect2:
	return Rect2(ITEM_ORDER.find(item) * 64, 0, 64, 64)


func _picture(to: Control, sheet: Texture2D, region: Rect2, at: Rect2) -> void:
	var t := AtlasTexture.new()
	t.atlas = sheet
	t.region = region
	var tr := TextureRect.new()
	tr.texture = t
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = at.position
	tr.size = at.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(tr)


func _rect(r: Rect2, c: Color) -> void:
	var q := ColorRect.new()
	q.color = c
	q.position = r.position
	q.size = r.size
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(q)


func _label(to: Control, text: String, at: Rect2, font_size: int, color: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -2)
	l.text = text
	l.position = at.position
	l.size = at.size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)
	return l


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	for a in ["inventory", "back", "ui_cancel", "pause"]:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			close()
			return
