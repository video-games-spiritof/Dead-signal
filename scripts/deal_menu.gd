class_name DealMenu
extends Control
## The merchant's offer: 3 deal cards, 4 with the Fourth card (Game.deal_offers), or walk away; with the Second offer, he
## can be asked for others once. Each card shows its malus, then the bonus that replaces it once a boss dies. With a devil coin (Game.coins), the bonus comes at once. Pauses the game while open (solo).

const CARD_H := 178.0
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.5, 1.0, 0.6)
const GOLD := Color(1.0, 0.82, 0.4)

var area := ""
var _coin := false  ## pay with one
var _cards: Array[Button] = []
var _quote: Label
var _card_w := 184.0
var _others: Button  ## Second offer
var _no: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.02, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var portrait := TextureRect.new()
	portrait.texture = preload("res://assets/icons/merchant.png")
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(288, 12)
	portrait.size = Vector2(64, 48)
	add_child(portrait)
	_quote = _label(self, "", Vector2(0, 62), 640, 13, GOLD)
	var n := Game.coins_of(Net.my_id)
	_coin = n > 0
	_show_cards()
	if n > 0:
		var pay := CheckButton.new()
		pay.text = "Pay with a devil coin: no curse  (you have %d)" % n
		pay.button_pressed = true
		pay.disabled = Game.deal_needs_coin(Net.my_id)
		pay.add_theme_font_size_override("font_size", 11)
		pay.position = Vector2(170, 278)
		pay.size = Vector2(300, 24)
		pay.toggled.connect(func(on: bool) -> void:
			_coin = on
			_show_cards(false))
		add_child(pay)
	var no := Button.new()
	_no = no
	no.text = "Walk away"
	no.position = Vector2(265, 310)
	if Game.can_redraw(Net.my_id, area):
		_others = Button.new()
		_others.text = "Other deals"
		_others.position = Vector2(205, 310)
		_others.size = Vector2(110, 24)
		_others.pressed.connect(_ask_others)
		add_child(_others)
		no.position.x = 325
	no.size = Vector2(110, 24)
	no.pressed.connect(_close)
	add_child(no)


func _ask_others() -> void:
	_others.disabled = true
	for b in _cards:
		b.disabled = true
	Sfx.play("beep", -2.0, -0.4)
	Net.request_redraw()
	while not Game.deal_redrawn(Net.my_id, area):  # online, the host answers
		await get_tree().process_frame
	_others.hide()
	_no.position.x = 265
	_show_cards()


func _show_cards(grab: bool = true) -> void:
	for b in _cards:
		b.queue_free()
	_cards.clear()
	_quote.text = "\"A guardian's coin. Then you owe me nothing.\"" if _coin else "\"Suffer first. Then I pay.\""
	var offers := Game.deal_offers(Net.my_id, area)
	var gap := 14.0 if offers.size() < 4 else 8.0
	_card_w = 184.0 if offers.size() < 4 else 150.0
	var x0 := (640.0 - offers.size() * _card_w - (offers.size() - 1) * gap) / 2.0
	for i in offers.size():
		var b := _card(offers[i])
		b.position = Vector2(x0 + i * (_card_w + gap), 92)
		_cards.append(b)
		if i == 0 and grab:
			b.grab_focus()


func _card(id: String) -> Button:
	var d: Dictionary = Game.DEALS[id]
	var b := Button.new()
	b.size = Vector2(_card_w, CARD_H)
	b.pressed.connect(_pick.bind(id))
	b.mouse_entered.connect(b.grab_focus)
	add_child(b)
	_label(b, str(d["name"]), Vector2(8, 10), _card_w - 16, 13, Color.WHITE)
	_label(b, str(d["type"]), Vector2(8, 28), _card_w - 16, 9, GOLD)
	if _coin:
		_label(b, "NO CURSE", Vector2(8, 60), _card_w - 16, 11, Color(0.5, 0.45, 0.45))
		_label(b, "NOW, FOR THE REST OF THE RUN", Vector2(8, 104), _card_w - 16, 8, Color(0.65, 0.7, 0.65))
		_label(b, str(d["bonus"]), Vector2(8, 116), _card_w - 16, 11, GREEN)
		return b
	var team := Net.online and bool(d.get("team", false))
	_label(b, "WHOLE TEAM, UNTIL A BOSS DIES" if team else "UNTIL A BOSS DIES", Vector2(8, 48), _card_w - 16, 8, Color(0.7, 0.65, 0.65))
	_label(b, str(d["malus"]), Vector2(8, 60), _card_w - 16, 11, RED)
	_label(b, "THEN, FOR THE REST OF THE RUN", Vector2(8, 104), _card_w - 16, 8, Color(0.65, 0.7, 0.65))
	_label(b, str(d["bonus"]), Vector2(8, 116), _card_w - 16, 11, GREEN)
	return b


func _label(to: Control, text: String, pos: Vector2, width: float, font_size: int, color: Color) -> Label:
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
	return l


func _pick(id: String) -> void:
	Sfx.play("online", -4.0, -0.4)
	Net.request_deal(id, _coin)
	_close()


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
