extends Control
## Character select: three cards (red / green / white). A or click picks, B goes back.

const CARD_SIZE := Vector2(180, 250)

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

	var red_hp := float(Game.CHARACTERS["red"]["hp"])
	var red_speed := float(Game.CHARACTERS["red"]["speed"])
	for i in Game.CHARACTER_ORDER.size():
		var id := Game.CHARACTER_ORDER[i]
		var data: Dictionary = Game.CHARACTERS[id]
		var card := Button.new()
		card.position = Vector2(30 + i * 200, 64)
		card.size = CARD_SIZE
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
		tr.size = Vector2(96, 96)
		tr.position = Vector2((CARD_SIZE.x - 96) / 2.0, 8)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tr)
		_sprites.append(tr)

		var name_l := _label(str(data["name"]), Vector2(0, 106), Vector2(CARD_SIZE.x, 20), 16, data["color"], card)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var stats := "HEALTH %s     SPEED %s" % [
			_bar(float(data["hp"]) / red_hp), _bar(float(data["speed"]) / red_speed)]
		var stats_l := _label(stats, Vector2(8, 130), Vector2(CARD_SIZE.x - 16, 16), 9, Color(0.8, 0.85, 0.9), card)
		stats_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var blurb := _label(str(data["blurb"]), Vector2(10, 152), Vector2(CARD_SIZE.x - 20, 90), 10,
			Color(0.7, 0.74, 0.78), card)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# left/right moves between cards
	for i in _cards.size():
		var prev := _cards[wrapi(i - 1, 0, _cards.size())]
		var next := _cards[wrapi(i + 1, 0, _cards.size())]
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(prev)
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(next)
	_cards[maxi(0, Game.CHARACTER_ORDER.find(Game.character))].grab_focus()


## "x0.5" style label relative to the red hero
func _bar(ratio: float) -> String:
	return "x%s" % (str(ratio) if ratio != int(ratio) else str(int(ratio)))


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
	Game.reset_run()
	Sfx.play("online", -4.0, 0.0)
	get_tree().change_scene_to_file("res://scenes/world.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
