extends Control
## Character select: a card per survivor; Green and White are dark shapes until they're beaten (Game.RIVALS). A or click picks, B goes back.

const CARD_SIZE := Vector2(170, 200)

var _cards: Array[Button] = []
var _sprites: Array[TextureRect] = []
var _ids: Array[String] = []  ## who each card in _cards picks
var _t := 0.0


func _ready() -> void:
	theme = Game.ui_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := _label("CHOOSE YOUR SURVIVOR", Vector2(0, 14), Vector2(640, 30), 22, Color(0.85, 0.15, 0.12))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label("%s choose     %s back" % [Game.btn("A", "ENTER"), Game.btn("B", "ESC")],
		Vector2(0, 334), Vector2(640, 16), 10, Color(0.5, 0.55, 0.6))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var order := Game.CHARACTER_ORDER.filter(func(c: String) -> bool: return c != "purple" or Game.is_unlocked(c))
	var n := order.size()
	var card_w := minf(CARD_SIZE.x, (600.0 - 15.0 * (n - 1)) / n)  # four cards once Purple is unlocked
	var x0 := (640.0 - (card_w * n + 15.0 * (n - 1))) / 2.0
	var art := minf(144.0, card_w - 16.0)
	for i in n:
		var id: String = order[i]
		var data: Dictionary = Game.CHARACTERS[id]
		var card := Button.new()
		card.position = Vector2(x0 + i * (card_w + 15.0), 80)
		card.size = Vector2(card_w, CARD_SIZE.y)
		var locked := not Game.is_unlocked(id)
		card.disabled = locked
		card.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
		card.pressed.connect(_pick.bind(id))
		card.focus_entered.connect(Sfx.play.bind("beep", -10.0, 0.0))
		add_child(card)
		if not locked:
			_cards.append(card)
			_ids.append(id)

		var tr := TextureRect.new()
		tr.texture = load(str(data["texture"]))
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(art, art)
		tr.position = (Vector2(card_w, CARD_SIZE.y) - Vector2(art, art)) / 2.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tr)
		if locked:
			tr.modulate = Color.BLACK
			var back := ColorRect.new()
			back.color = Color(0.13, 0.15, 0.19)
			back.position = Vector2(4, 4)
			back.size = Vector2(card_w - 8, CARD_SIZE.y - 8)
			back.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(back)
			card.move_child(back, 0)
			var l := _label("LOCKED IN A CELL", Vector2(0, CARD_SIZE.y - 24), Vector2(card_w, 16), 10, Color(0.5, 0.55, 0.6), card)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			_sprites.append(tr)

	# left/right moves between cards
	for i in _cards.size():
		var prev := _cards[wrapi(i - 1, 0, _cards.size())]
		var next := _cards[wrapi(i + 1, 0, _cards.size())]
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(prev)
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(next)
	_cards[maxi(0, _ids.find(Game.character))].grab_focus()


func _label(text: String, pos: Vector2, size_px: Vector2, font_size: int, color: Color,
		parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	(parent if parent else self).add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	# the focused hero steps forward
	for i in _cards.size():
		var on := _cards[i].has_focus()
		var pic := _sprites[i]
		pic.pivot_offset = pic.size * Vector2(0.5, 0.9)
		pic.scale = pic.scale.lerp(Vector2.ONE * (1.18 + 0.015 * sin(_t * 4.0) if on else 1.0), minf(1.0, delta * 10.0))
		pic.modulate = pic.modulate.lerp(Color.WHITE if on else Color(0.62, 0.62, 0.68), minf(1.0, delta * 10.0))


func _pick(id: String) -> void:
	Game.character = id
	Sfx.play("online", -4.0, 0.0)
	Game.start_run()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
