class_name UpgradeMenu
extends Control
## The slot machine's three reels: 3 cards drawn at random (Game.upgrade_offers), upgrades and the side-grades
## you own. They spin, stop one by one, then you pick one, or reroll if you bought that in the shop. Opened by
## the HUD. The game goes on meanwhile.

const CARD := Vector2(184, 176)
const TOOLS := preload("res://assets/icons/tools.png")
const GOLD := Color(1.0, 0.85, 0.4)
const BLUE := Color(0.62, 0.8, 1.0)

signal left  ## closed without choosing

var player: Player
var _offers: Array[int] = []
var _cards: Array[Button] = []
var _reels: Array[Panel] = []
var _icons: Array[int] = []  ## what goes by on the reels: this character's tools
var _reroll: Button
var _t := 0.0  ## since the reels started; < 0 = stopped


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.04, 0.8)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, "SLOT MACHINE", Vector2(0, 46), 640, 18, GOLD)
	_label(self, "Choose one", Vector2(0, 70), 640, 10, Color(0.6, 0.65, 0.7))
	_label(self, "%s LEAVE: YOUR SPIN WAITS AT THE MACHINE" % Game.btn("B", "ESC"), Vector2(0, 336), 640, 9, Color(1, 1, 1, 0.35))
	for t in Game.tools_for(player.char_id):
		_icons.append(int(t["icon"]))
	_reroll = Button.new()
	_reroll.position = Vector2(250, 286)
	_reroll.size = Vector2(140, 24)
	_reroll.pressed.connect(_draw_again)
	add_child(_reroll)
	_spin()


## show the current draw, reels first
func _spin() -> void:
	for b in _cards:
		b.queue_free()
	for f in _reels:
		f.queue_free()
	_cards.clear()
	_reels.clear()
	_t = 0.0
	_offers = Game.upgrade_offers(player.peer_id, player.char_id)
	var x0 := (640.0 - _offers.size() * CARD.x - (_offers.size() - 1) * 14.0) / 2.0
	for i in _offers.size():
		var b := _card(_offers[i])
		b.position = Vector2(x0 + i * (CARD.x + 14.0), 96)
		b.visible = false
		_cards.append(b)
		var reel := Panel.new()
		reel.position = b.position
		reel.size = CARD
		reel.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "Screen"))
		reel.clip_contents = true
		for k in 2:  # two pictures chasing each other
			var tr := _picture(0)
			tr.position = Vector2(CARD.x / 2.0 - 60, 0)
			tr.size = Vector2(120, 60)
			reel.add_child(tr)
		add_child(reel)
		_reels.append(reel)
	_reroll.visible = false


## the reel `i` stops at this time
func _stop_at(i: int) -> float:
	return 0.55 + 0.35 * i


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	for i in _reels.size():
		if not _reels[i].visible:
			continue
		if _t >= _stop_at(i):
			_reels[i].visible = false
			_cards[i].visible = true
			Sfx.play("clank", -4.0, 0.0)
			continue
		var turn := _t * 7.0 + i * 1.7
		for k in 2:
			var tr := _reels[i].get_child(k) as TextureRect
			tr.position.y = fposmod(turn + k, 2.0) * (CARD.y + 20.0) / 1.5 - 70.0
			(tr.texture as AtlasTexture).region.position.x = 160.0 * _icons[int(turn / 2.0 + k * 0.5 + i) % _icons.size()]
	if _t >= _stop_at(_reels.size() - 1):
		_t = -1.0
		Sfx.play("levelup", -2.0, 0.0)
		var more := Game.rerolls_left(player.peer_id)
		_reroll.visible = more > 0 and Game.upgrade_pool(player.peer_id, player.char_id).size() > _offers.size()
		_reroll.text = "Reroll  (%d left)" % more
		if not _cards.is_empty():
			_cards[0].grab_focus()


## leave without choosing: the same three cards wait at the machine, already paid
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		left.emit()
		queue_free()


func _draw_again() -> void:
	_reroll.visible = false
	var used := int(Game.rerolls.get(player.peer_id, 0))
	Net.request_reroll()
	while int(Game.rerolls.get(player.peer_id, 0)) == used:  # online, the host answers
		await get_tree().process_frame
	_spin()


func _picture(icon: int) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = TOOLS
	at.region = Rect2(icon * 160, 0, 160, 80)
	var tr := TextureRect.new()
	tr.texture = at
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _card(pick: int) -> Button:
	var i := pick % Game.SIDE
	var side := pick >= Game.SIDE
	var base: Dictionary = Game.tools_for(player.char_id)[i]
	var up := Game.pick_info(player.char_id, pick)
	var adds := player.has_up(i)
	var b := Button.new()
	b.theme_type_variation = "CardButton"
	b.size = CARD
	b.pressed.connect(_pick.bind(pick))
	b.mouse_entered.connect(b.grab_focus)
	add_child(b)
	var tr := _picture(int((up["set"] as Dictionary).get("icon", base["icon"])))
	tr.position = Vector2(CARD.x / 2.0 - 44, 8)
	tr.size = Vector2(88, 44)
	b.add_child(tr)
	_label(b, str(up["set"]["name"]), Vector2(6, 58), CARD.x - 12, 14, BLUE if side else Color.WHITE)
	_label(b, "%s  -  %s" % [str(base["name"]), "SIDE-GRADE" if side else "UPGRADE"], Vector2(6, 78), CARD.x - 12, 9, BLUE if side else GOLD)
	_label(b, str(up["desc"]), Vector2(10, 98), CARD.x - 20, 10, Color(0.8, 0.85, 0.9))
	if adds:  # goes on top of what the tool already has
		_label(b, "+ " + str(player.tool(i)["name"]), Vector2(6, 156), CARD.x - 12, 9, Color(0.5, 1.0, 0.6))
	return b


func _label(to: Control, text: String, pos: Vector2, width: float, font_size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = Vector2(width, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)


func _pick(pick: int) -> void:
	Sfx.play("online", -4.0, 0.0)
	Net.request_upgrade(pick)
	queue_free()
