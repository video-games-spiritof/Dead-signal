extends Control
## Title screen: Start / Host / Join / Shop / Stats / Options / Quit.

var _title: Label
var _menu: VBoxContainer
var _options: OptionsMenu
var _options_btn: Button
var _shop_btn: Button
var _stats: StatsMenu
var _stats_btn: Button
var _t := 0.0


func _ready() -> void:
	Sfx.set_tension(false)  # the Death's music never follows you out of an area
	get_tree().paused = false
	theme = Game.ui_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_picture("zombie", Vector2(20, 128), 190, Color(0.42, 0.42, 0.5))
	_picture("dog", Vector2(430, 140), 190, Color(0.42, 0.42, 0.5))
	_picture("hero_red", Vector2(80, 150), 190, Color.WHITE)

	_title = _label("DEAD SIGNAL", Vector2(0, 34), 44, Color(0.85, 0.15, 0.12))
	_label("The ship is dead. Reboot its %d computers. Survive." % Game.AREA_ORDER.size(), Vector2(0, 92), 12,
		Color(0.7, 0.75, 0.8))

	if Game.mask_pieces > 0:  # pieces of the purple mask kept by won runs
		_label("MASK  %d / %d" % [Game.mask_pieces, Game.MASK_PIECES], Vector2(0, 110), 11,
			Color(0.75, 0.45, 1.0))

	_menu = VBoxContainer.new()
	_menu.position = Vector2(250, 152)
	_menu.size = Vector2(140, 120)
	_menu.add_theme_constant_override("separation", 3)
	add_child(_menu)
	var start := _button("SOLO", _on_start)
	if Game.has_save(false):  # a solo run saved at its last computer
		start = _button("CONTINUE SOLO", _on_continue)
		_menu.move_child(start, 0)
		_menu.position.y -= 24  # one more button: keep QUIT on screen
	_button("HOST GAME", _on_lobby.bind("host"))
	_button("JOIN GAME", _on_lobby.bind("join"))
	_shop_btn = _button("SHOP", _on_shop)
	_stats_btn = _button("STATS", _on_stats)
	_options_btn = _button("OPTIONS", _on_options)
	_button("QUIT", func() -> void: get_tree().quit())
	start.grab_focus()


func _picture(id: String, pos: Vector2, size_px: float, tint: Color) -> void:
	var tr := TextureRect.new()
	tr.texture = load("res://assets/icons/%s.png" % id)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.size = Vector2(size_px, size_px)
	tr.position = pos
	tr.modulate = tint
	add_child(tr)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(cb)
	_menu.add_child(b)
	return b


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(640, font_size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _on_start() -> void:
	Sfx.play("beep", -4.0, 0.0)
	get_tree().change_scene_to_file("res://scenes/charselect.tscn")


func _on_continue() -> void:
	Sfx.play("beep", -4.0, 0.0)
	var save := Game.load_save(false)
	if save.is_empty():
		return
	var c := Game.saved_char(save, "solo")
	if c != "":
		Game.character = c
	Game.start_run(int(save["seed"]), str(save["area"]), save)


func _on_lobby(mode: String) -> void:
	Sfx.play("beep", -4.0, 0.0)
	Game.lobby_mode = mode
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")


func _on_options() -> void:
	_options = OptionsMenu.new()
	_options.from_title = true
	add_child(_options)
	_options.closed.connect(_on_options_closed)


func _on_options_closed() -> void:
	if _options.erased:  # the saved run and the mask pieces shown here are gone
		get_tree().reload_current_scene()
	else:
		_options_btn.grab_focus()


func _on_shop() -> void:
	Sfx.play("beep", -4.0, 0.0)
	var shop := ShopMenu.new()
	add_child(shop)
	shop.closed.connect(_shop_btn.grab_focus)


## balance testing: every character's and monster's stats, kept across restarts (Balance)
func _on_stats() -> void:
	Sfx.play("beep", -4.0, 0.0)
	_stats = StatsMenu.new()
	add_child(_stats)
	_stats.closed.connect(_stats_btn.grab_focus)


func _process(delta: float) -> void:
	_t += delta
	var off := fmod(_t, 3.7) > 3.45 and fmod(_t * 17.0, 1.0) > 0.5  # broken neon
	_title.modulate.a = 0.25 if off else 1.0
