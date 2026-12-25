class_name MemorialMenu
extends Control
## Offering credits to the memorial: as much as you want, whenever you want. What was given stays given.
## Pauses the game while open (solo).

const GOLD := Color(1.0, 0.78, 0.36)
const GREY := Color(0.65, 0.66, 0.7)
const OFFERS: Array[int] = [100, 1000, 10000]

var _money: Label
var _given: Label
var _bar: ColorRect
var _buttons: Array[Button] = []
var _close: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.015, 0.01, 0.92))
	_label(Memorial.TEXT, Rect2(0, 70, 640, 30), 20, GOLD)
	_label("What you give here never comes back.", Rect2(0, 100, 640, 16), 11, GREY)
	_rect(Rect2(170, 140, 300, 8), Color(0.14, 0.12, 0.10))
	_bar = _rect(Rect2(170, 140, 0, 8), GOLD)
	_given = _label("", Rect2(0, 152, 640, 18), 13, Color.WHITE)
	_money = _label("", Rect2(0, 174, 640, 16), 11, GREY)
	for i in OFFERS.size() + 1:
		var b := Button.new()
		b.position = Vector2(60 + i * 132, 212)
		b.size = Vector2(124, 26)
		b.pressed.connect(_offer.bind(i))
		add_child(b)
		_buttons.append(b)
	_close = Button.new()
	_close.text = "Close"
	_close.position = Vector2(270, 268)
	_close.size = Vector2(100, 24)
	_close.pressed.connect(close)
	add_child(_close)
	_refresh()
	for b: Button in _buttons + [_close]:
		if not b.disabled:
			b.grab_focus()
			break


func _amount(i: int) -> int:
	return mini(Game.memorial_left(), Game.credits) if i >= OFFERS.size() else OFFERS[i]


func _refresh() -> void:
	var price := Balance.price("memorial")
	_bar.size.x = 300.0 * clampf(float(Game.gold_given) / maxf(1.0, price), 0.0, 1.0)
	_given.text = "%d / %d" % [mini(Game.gold_given, price), price]
	_money.text = "Your credits: %d" % Game.credits
	for i in _buttons.size():
		var n := _amount(i)
		_buttons[i].text = "Offer %d" % n if i < OFFERS.size() else "Offer all: %d" % n
		_buttons[i].disabled = n <= 0 or n > mini(Game.memorial_left(), Game.credits)


func _offer(i: int) -> void:
	Game.offer(_amount(i))
	Sfx.play("clank", -4.0, -0.3)
	if Game.memorial_left() <= 0:
		Sfx.play("online", 0.0, -0.4)
		Game.say("THE FALLEN ARE REMEMBERED  ·  SOMEONE WILL COME", GOLD)
		close()
		return
	_refresh()
	if _buttons[i].disabled:
		_close.grab_focus()


## online the game goes on
func _process(_delta: float) -> void:
	var w := Game.areas.get(Game.current_area) as World
	var p: Player = w.player_by_peer(Net.my_id) if w else null
	if p == null or p.dead or w.state != "play":
		close()


func _rect(r: Rect2, c: Color) -> ColorRect:
	var q := ColorRect.new()
	q.color = c
	q.position = r.position
	q.size = r.size
	add_child(q)
	return q


func _label(text: String, at: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = text
	l.position = at.position
	l.size = at.size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
