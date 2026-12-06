extends Control
## Character select: three cards showing only the survivors. A or click picks, B goes back.

const CARD_SIZE := Vector2(170, 200)

var _cards: Array[Button] = []
var _sprites: Array[TextureRect] = []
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

	var order := Game.playable_characters()
	var n := order.size()
	var card_w := minf(CARD_SIZE.x, (600.0 - 15.0 * (n - 1)) / n)  # four cards once Purple is unlocked
	var x0 := (640.0 - (card_w * n + 15.0 * (n - 1))) / 2.0
	var art := minf(144.0, card_w - 16.0)
	for i in n:
		var id := order[i]
		var data: Dictionary = Game.CHARACTERS[id]
		var card := Button.new()
		card.position = Vector2(x0 + i * (card_w + 15.0), 80)
		card.size = Vector2(card_w, CARD_SIZE.y)
		card.pressed.connect(_pick.bind(id))
		card.focus_entered.connect(Sfx.play.bind("beep", -10.0, 0.0))
		add_child(card)
		_cards.append(card)

		var at := AtlasTexture.new()
		at.atlas = load(str(data["texture"]))
		at.region = Rect2(0, 0, 32, 32)
		var tr := TextureRect.new()
		tr.texture = at
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = Vector2(art, art)
		tr.position = (Vector2(card_w, CARD_SIZE.y) - Vector2(art, art)) / 2.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tr)
		_sprites.append(tr)

	# left/right moves between cards
	for i in _cards.size():
		var prev := _cards[wrapi(i - 1, 0, _cards.size())]
		var next := _cards[wrapi(i + 1, 0, _cards.size())]
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(prev)
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(next)
	_cards[maxi(0, order.find(Game.character))].grab_focus()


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
	# the focused hero walks in place
	for i in _cards.size():
		var at := _sprites[i].texture as AtlasTexture
		var frame := int(_t * 8.0) % 4 if _cards[i].has_focus() else 0
		at.region = Rect2(frame * 32, 0, 32, 32)


func _pick(id: String) -> void:
	Game.character = id
	Sfx.play("online", -4.0, 0.0)
	Game.start_run()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
