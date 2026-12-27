class_name InventoryMenu
extends Control
## What you carry: medkits, ammo, shields and the slot machine (to use), your chips, the keys and floppy disks, the
## relics and the bonuses of your deals. Medkits, ammo, shields, chips and keys can be put on the ground (DroppedItem).
## Pauses the game while open (solo).

const ITEMS := preload("res://assets/icons/items.png")  ## one 64x64 picture per ITEM_ORDER (tools/render_icons.gd)
const ITEM_ORDER: Array[String] = ["medkit", "slots", "chip", "laboratory", "cantina", "junkyard", "bridge", "shield", "ammo", "tape", "overcharge"]
const KEY_ICON := preload("res://assets/icons/key.png")
const HALVES := preload("res://assets/icons/key_halves.png")  ## green shop, green found, white shop, white found
const MASK_ICON := preload("res://assets/icons/mask_piece.png")
const BLUE := Color(0.6, 0.9, 1.0)
const GOLD := Color(1.0, 0.85, 0.4)
const GREEN := Color(0.5, 1.0, 0.6)
const PINK := Color(1.0, 0.6, 0.85)
const DIM := Color(0.55, 0.6, 0.66)

var _page: Control
var _shown := ""  ## what the page was drawn from
var _heal: Button
var _picked := {"medkit": "medkit", "ammo": "ammo"}  ## which kind each card shows: the plain one, or one of Gold's
var _loads: Array[Button] = []  ## one for each weapon that runs on ammo
var _shield: Button  ## null while there is none
var _over: Button
var _slot: Button  ## null until the machine is found
var _back: Button
var _y := 0.0  ## next row of the column being drawn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.03, 0.8)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, _title(), Rect2(0, 14, 640, 26), 20, BLUE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_back = Button.new()
	_back.text = "Close"
	_back.position = Vector2(500, 324)
	_back.size = Vector2(100, 24)
	_back.pressed.connect(close)
	add_child(_back)
	_draw_page()
	_focus()


func _title() -> String:
	return "INVENTORY"


func _focus() -> void:
	for b: Button in [_heal] + _loads + [_shield, _slot, _back]:
		if b and not b.disabled:
			b.grab_focus()
			return


## online, the game goes on: a chip, a key or a wound may come while it's open
func _process(_delta: float) -> void:
	var p := _me()
	if p == null or p.dead or p.world.state != "play":
		close()
	elif _state() != _shown:
		var on := get_viewport().gui_get_focus_owner()
		var which := on.name if on and (on.name.begins_with("drop_") or on.name.begins_with("load_") or on.name.begins_with("kind_")) else &""
		var use := [_heal, _shield, _over, _slot].find(on) if on else -1
		_draw_page()
		var next: Button = null
		if which != &"":
			next = _page.find_child(which, true, false) as Button
			if next == null:  # that was the last one
				next = _heal
		elif use >= 0:
			next = [_heal, _shield, _over, _slot][use]
		if next:
			next.grab_focus()


func _me() -> Player:
	var w := Game.areas.get(Game.current_area) as World
	return w.player_by_peer(Net.my_id) if w else null


func _state() -> String:
	var me := Net.my_id
	return str([Game.special.get(me, {}), _me().mixes, Game.medkits_of(me), Game.item_count(me, "ammo"), Game.level, _me().stock, _me().ammo, _me().gadgets, _me().funds(), Game.item_count(me, "shield"), _me().armor, Game.item_count(me, "overcharge"), ceili(_me().over_t), _me().hp >= _me().max_hp, Game.chips_of(me), Game.spins.get(me, 0), Game.picks_left(me),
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
	_y = 66.0
	var kit := _kind("medkit")
	var plain := kit == "medkit"
	var kits := Game.item_count(me, kit)
	_heal = _card(kit, "%s  x%d" % [Game.kind_name(kit), kits], GREEN if plain else DroppedItem.tint(kit),
		"Heals 40%% of your max health.  Key: %s" % Game.btn_for("heal") if plain else "Also: %s" % Game.mix_text(Game.mix_of(kit)))
	_kind_button(_heal.get_parent(), "medkit", Rect2(120, 25, 38, 18))
	_heal.text = "Use"
	if plain and kits > 0 and p.hp >= p.max_hp:
		_heal.text = "Full health"
	elif plain and kits > 0 and p.heal_mult() <= 0.0:
		_heal.text = "Can't heal"
	_heal.disabled = kits <= 0 or (plain and (p.hp >= p.max_hp or p.heal_mult() <= 0.0))
	_heal.pressed.connect(Net.request_item.bind("use", kit))

	_ammo_card(p)

	_shield = null
	var spare := Game.item_count(me, "shield")
	if spare > 0 or p.armor > 0.0:
		_shield = _card("shield", "SHIELD  x%d" % spare, BLUE,
			"Active: %d / %d left" % [ceili(p.armor), int(Game.SHIELD_HP)] if p.armor > 0.0 else "Absorbs %d damage. One at a time." % int(Game.SHIELD_HP))
		_shield.text = "Active" if p.armor > 0.0 else "Use"
		_shield.disabled = spare <= 0 or p.armor > 0.0
		_shield.pressed.connect(Net.request_item.bind("use", "shield"))

	_over = null
	var cells := Game.item_count(me, "overcharge")
	if cells > 0 or p.over_t > 0.0:
		_over = _card("overcharge", "OVERCHARGE CELL  x%d" % cells, DroppedItem.COLORS["overcharge"],
			"Active: %d s left" % ceili(p.over_t) if p.over_t > 0.0 else "+%d%% damage for %d s. One at a time." % [roundi(Game.OVERCHARGE * 100), int(Game.OVERCHARGE_TIME)])
		_over.text = "Active" if p.over_t > 0.0 else "Use"
		_over.disabled = cells <= 0 or p.over_t > 0.0
		_over.pressed.connect(Net.request_item.bind("use", "overcharge"))

	_slot = null
	if Game.has_slots:
		var chips := Game.chips_of(me)
		var price := Game.spin_price(me, "discount" in Game.perks)
		_slot = _card("slots", "SLOT MACHINE", PINK, "3 random upgrades, keep one. You have %d chip%s." % [chips, "" if chips == 1 else "s"])
		_slot.disabled = true
		if Game.picks_left(me) > 0:
			_slot.text = "Choose"
			_slot.disabled = false
		elif Game.upgrade_offers(me, p.char_id).is_empty():
			_slot.text = "Nothing left"
		else:
			_slot.text = "Spin: free" if price == 0 else "Spin: %d chip%s" % [price, "" if price == 1 else "s"]
			_slot.disabled = chips < price
		_slot.pressed.connect(_spin)

	var mine: Array = Game.deals.get(me, [])
	if not mine.is_empty():
		_label(_page, "DEVIL DEALS", Rect2(40, _y + 2, 260, 14), 10, DIM)
		_y += 16
	for d: Dictionary in mine:
		var deal: Dictionary = Game.DEALS[d["id"]]
		var what := str(deal["bonus"])
		if not d["on"]:
			what = str(deal["malus"])
		elif d["id"] == "leech":
			what += "  (%d/10)" % int(d["n"])
		elif deal.has("n"):
			what = "Used up" if int(d["n"]) <= 0 else "%s  (%d left)" % [what, int(d["n"])]
		_label(_page, "%s:  %s" % [deal["name"], what], Rect2(40, _y, 268, 24), 9, GREEN if d["on"] else Color(1.0, 0.5, 0.4), true)
		_y += 22


## ammo, and a button for each weapon it can go in: what the weapon has left, what a load adds and takes
func _ammo_card(p: Player) -> void:
	var kind := _kind("ammo")
	var have := Game.item_count(Net.my_id, kind)
	var several := _kinds("ammo").size() > 1
	var high := (58 if p.char_id != "gold" else 34) + (20 if several else 0)
	var box := _box(kind, "%s  x%d" % [Game.kind_name(kind), have], DroppedItem.tint(kind),
		_ammo_hint(p) if kind == "ammo" else "Each attack: %s" % Game.mix_text(Game.mix_of(kind)), high)
	_kind_button(box, "ammo", Rect2(56, high - 21, 60, 18))
	if have > 0:
		_drop_button(box, kind, Rect2(202, high - 21, 62, 18) if several else Rect2(202, 3, 62, 18))
	_loads.clear()
	for i in range(1, Game.level):
		var w := p.tool(i)
		if not w.has("cost"):  # Gold works for credits
			continue
		var n := p.loads(i, kind)
		var left := p.uses_left(i)
		var b := Button.new()
		b.name = "load_%d" % i
		b.theme_type_variation = "CardButton"
		box.add_child(b)
		b.position = Vector2(56 + (i - 1) * 70, 27)
		b.size = Vector2(68, 30)
		b.disabled = n <= 0
		b.pressed.connect(Net.request_item.bind("use", kind, i))
		_picture(b, preload("res://assets/icons/tools.png"), Rect2(int(w["icon"]) * 160, 0, 160, 80), Rect2(3, 1, 36, 18))
		_label(b, str(left), Rect2(43, 0, 22, 14), 11, Color(1.0, 0.35, 0.3) if left == 0 else Color.WHITE)
		var what := "+%d for %d" % [n, n * int(w["cost"])]
		if n <= 0:
			what = "Full" if p.stock[i] >= p.stock_max(i) else "Needs %d" % int(w["cost"])
			if kind != "ammo" and not p.takes_mix(i):
				what = "Plain only"
		_label(b, what, Rect2(4, 16, 62, 12), 9, GREEN if n > 0 else DIM)
		_loads.append(b)
	_y += high + 3
	if p.gadgets.is_empty():
		return
	var row := Panel.new()  # Gold's gadgets load like any weapon
	row.position = Vector2(40, _y)
	row.size = Vector2(268, 34)
	row.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "Screen"))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(row)
	var x := 6.0
	for k in Game.GADGETS.size():
		var gadget: String = Game.GADGETS.keys()[k]
		if not p.gadgets.has(gadget):
			continue
		var g: Dictionary = p.gadgets[gadget]
		var spec: Dictionary = Game.GADGETS[gadget]
		var n := p.gadget_loads(gadget, kind)
		var b := Button.new()
		b.name = "load_%d" % (Player.GADGET + k)
		b.theme_type_variation = "CardButton"
		row.add_child(b)
		b.position = Vector2(x, 2)
		b.size = Vector2(126, 30)
		b.disabled = n <= 0
		b.pressed.connect(Net.request_item.bind("use", kind, Player.GADGET + k))
		_picture(b, preload("res://assets/icons/tools.png"), Rect2(int(spec["icon"]) * 160, 0, 160, 80), Rect2(3, 5, 40, 20))
		_label(b, "%s  %d/%d" % [str(spec["name"]).get_slice(" ", 0), g["n"], g["most"]], Rect2(46, 1, 78, 14), 10, Color(1.0, 0.35, 0.3) if int(g["n"]) == 0 else Color.WHITE)
		var what := "+%d for %d ammo" % [n, spec["ammo"]]
		if n <= 0:
			what = "Full" if int(g["n"]) >= int(g["most"]) else "Needs %d ammo" % spec["ammo"]
			if kind != "ammo" and gadget != "drone":
				what = "Plain only"
		_label(b, what, Rect2(46, 15, 78, 12), 9, GREEN if n > 0 else DIM)
		_loads.append(b)
		x += 130
	_y += 37


## the kinds of it he carries, the plain one first
func _kinds(base: String) -> Array:
	return [base] + Game.specials(Net.my_id, base)


## the one its card shows
func _kind(base: String) -> String:
	var kinds := _kinds(base)
	if not _picked[base] in kinds or (_picked[base] == base and Game.item_count(Net.my_id, base) == 0):
		_picked[base] = kinds[-1]
	return _picked[base]


## shows the next kind on that card
func _kind_button(to: Control, base: String, at: Rect2) -> void:
	var kinds := _kinds(base)
	if kinds.size() < 2:
		return
	var b := Button.new()
	b.name = "kind_" + base
	b.add_theme_font_size_override("font_size", 10)
	to.add_child(b)
	b.position = at.position
	b.size = at.size
	b.text = ("%d / %d" if at.size.x < 50 else "Kind %d / %d") % [kinds.find(_picked[base]) + 1, kinds.size()]
	b.pressed.connect(func() -> void:
		var i := (kinds.find(_picked[base]) + 1) % kinds.size()
		_picked[base] = kinds[i] if i > 0 or Game.item_count(Net.my_id, base) > 0 else kinds[1]
		_shown = "")


func _ammo_hint(p: Player) -> String:
	if p.char_id == "gold":
		return "For friends and gadgets."
	return "Pick the weapon to load." if Game.level > 1 else "For your next weapons."


## something to use; what can be put down has a second button for it
func _card(item: String, title: String, color: Color, info: String, mine: bool = true) -> Button:
	var box := _box(item, title, color, info, 48)
	if mine and Game.base_kind(item) in DroppedItem.COLORS and Game.item_count(Net.my_id, item) > 0:
		_drop_button(box, item, Rect2(56, 25, 60, 18))
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 10)
	box.add_child(b)
	b.position = Vector2(162, 25)
	b.size = Vector2(102, 18)
	_y += 50
	return b


func _box(item: String, title: String, color: Color, info: String, high: float) -> Panel:
	var box := Panel.new()
	box.position = Vector2(40, _y)
	box.size = Vector2(268, high)
	box.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "Screen"))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(box)
	var art := _art(item)
	var shape: Vector2 = (art[1] as Rect2).size
	var tall := 40.0 * shape.y / shape.x
	_picture(box, art[0], art[1], Rect2(6, 24 - tall / 2.0, 40, tall))
	_label(box, title, Rect2(56, 0, 206, 16), 12, color)
	_label(box, info, Rect2(56, 13, 208, 14), 9, DIM.lightened(0.2))
	return box


## [sheet, region] of its picture
func _art(item: String) -> Array:
	return [KEY_ICON, Rect2(0, 0, 64, 40)] if item == "key" else [ITEMS, region(item)]


## puts one on the ground, for a teammate or for later
func _drop_button(to: Control, kind: String, at: Rect2) -> void:
	var b := Button.new()
	b.name = "drop_" + kind
	b.add_theme_font_size_override("font_size", 10)
	to.add_child(b)  # first: it takes its size from the theme
	b.position = at.position
	b.size = at.size
	b.text = "Drop" if Game.base_kind(kind) != "ammo" else "Drop %d" % mini(Game.AMMO_FOUND, Game.item_count(Net.my_id, kind))
	b.pressed.connect(Net.request_item.bind("drop", kind))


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
		_drop_button(_page, "key", Rect2(552, _y + 2, 50, 18))
		_row(KEY_ICON, Rect2(0, 0, 64, 40), "KEY  x%d" % Game.keys, "Opens any locked door", GOLD)
	if Game.chips_of(Net.my_id) > 0:
		_drop_button(_page, "chip", Rect2(552, _y + 2, 50, 18))
		_row(ITEMS, region("chip"), "CHIP  x%d" % Game.chips_of(Net.my_id), "One for each computer rebooted", PINK)
	for id: String in Game.RIVALS:
		var flags := int(Game.rivals.get(id, 0))
		if flags == 0 or flags & Game.BEATEN:
			continue
		var whole := flags & Game.HALF_SHOP and flags & Game.HALF_SHIP
		for flag: int in [Game.HALF_SHOP, Game.HALF_SHIP]:
			if flags & flag:
				_picture(_page, HALVES, Rect2(half_frame(id, flag) * 64, 0, 64, 40), Rect2(338, _y + 1, 32, 20))
		_text("%s CELL KEY%s" % [id.to_upper(), "" if whole else ": HALF"],
			"Opens his cell" if whole else "The other half is %s" % ("hidden in the facility" if flags & Game.HALF_SHOP else "in the shop"),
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
			_row(ITEMS, region(area), str(Game.RELICS[area]["name"]), "Team: " + str(Game.RELICS[area]["desc"]).to_lower(), GOLD)
	if _y == 66.0:
		_label(_page, "Nothing yet. Keys, floppy disks and relics\nshow here once you find them.", Rect2(338, _y, 260, 40), 10, DIM)


func _row(sheet: Texture2D, region: Rect2, title: String, info: String, color: Color) -> void:
	var tall := 22.0 * region.size.x / region.size.y
	_picture(_page, sheet, region, Rect2(354 - tall / 2.0, _y, tall, 22))
	_text(title, info, color)


func _text(title: String, info: String, color: Color) -> void:
	_label(_page, title, Rect2(380, _y - 2, 230, 14), 11, color)
	_label(_page, info, Rect2(380, _y + 11, 230, 12), 9, DIM.lightened(0.2))
	_y += 27


static func half_frame(rival: String, flag: int) -> int:
	return (0 if rival == "green" else 2) + (0 if flag == Game.HALF_SHOP else 1)


static func region(item: String) -> Rect2:
	return Rect2(ITEM_ORDER.find(Game.base_kind(item)) * 64, 0, 64, 64)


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
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	for a in ["inventory", "back", "ui_cancel", "pause"]:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			close()
			return
