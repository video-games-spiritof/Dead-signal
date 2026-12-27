extends Control
## Title screen, over the subway station (TitleScene): Start / Host / Join / Shop / Stats / Options / Quit.

const GIFT_AT := Vector2(400, 300)
const LEFT := 34.0  ## the words stand on the left, the scene shows on the right

var _title: Label
var _menu: VBoxContainer
var _options: OptionsMenu
var _options_btn: Button
var _shop_btn: Button
var _stats: StatsMenu
var _stats_btn: Button
var _awards_btn: Button
var _t := 0.0
var _scene: TitleScene
var _gift: Button  ## the safe of the day
var _gift_t := 0.0


func _ready() -> void:
	Sfx.set_tension(false)  # the Death's music never follows you out of an area
	get_tree().paused = false
	theme = Game.ui_theme()
	_scene = TitleScene.new()
	add_child(_scene)
	_shade(Rect2(0, 0, 400, 360), Vector2(0, 0), Vector2(1, 0), .82)  # behind the words

	_title = _label("DEAD SIGNAL", Vector2(LEFT, 30), 44, Color(0.85, 0.15, 0.12))
	_label("The experiment went wrong. Reboot the computers. Survive.", Vector2(LEFT, 88), 12, Color(0.7, 0.75, 0.8))

	if Game.mask_pieces > 0:  # pieces of the purple mask kept by won runs
		_label("MASK  %d / %d" % [Game.mask_pieces, Game.MASK_PIECES], Vector2(LEFT, 106), 11,
			Color(0.75, 0.45, 1.0))

	_label("build " + Net.BUILD, Vector2(578, 4), 8, Color(0.4, 0.45, 0.5))
	_menu = VBoxContainer.new()
	_menu.position = Vector2(LEFT, 152)
	_menu.size = Vector2(150, 120)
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
	_awards_btn = _button("ACHIEVEMENTS  %d / %d" % [Awards.got.size(), Awards.LIST.size()], _on_awards)
	_stats_btn = _button("STATS", _on_stats)
	_options_btn = _button("OPTIONS", _on_options)
	var pair := HBoxContainer.new()  # side by side, or QUIT would be off the screen
	pair.add_theme_constant_override("separation", 3)
	_menu.add_child(pair)
	for b: Button in [_stats_btn, _options_btn]:
		b.reparent(pair)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("QUIT", func() -> void: get_tree().quit())
	start.grab_focus()
	_show_gift()


## the safe of the day, if it hasn't been opened yet: the button stands under it
func _show_gift() -> void:
	if _gift or not Game.gift_waiting():
		return
	var n := Game.gift_number()
	_scene.show_safe(n == Game.GIFT_WEEK)
	_gift = Button.new()
	_gift.text = "OPEN THE %s\nDAY %d / %d" % ["WEEKLY SAFE" if n == Game.GIFT_WEEK else "SMALL SAFE", n, Game.GIFT_WEEK]
	_gift.add_theme_font_size_override("font_size", 11)
	_gift.position = GIFT_AT
	_gift.size = Vector2(130, 0)
	_gift.pressed.connect(_open_gift)
	add_child(_gift)
	for b in _buttons():
		b.focus_neighbor_right = b.get_path_to(_gift)
	_gift.focus_neighbor_left = _gift.get_path_to(_shop_btn)


func _buttons() -> Array[Button]:
	var list: Array[Button] = []
	list.assign(_menu.find_children("*", "Button", true, false))
	list.erase(_stats_btn)  # OPTIONS is on its right
	return list


func _open_gift() -> void:
	_gift.queue_free()
	_gift = null
	for b in _buttons():
		b.focus_neighbor_right = NodePath()
	_shop_btn.grab_focus()
	var big := Game.gift_number() == Game.GIFT_WEEK
	var won := WonMenu.new()
	won.items = Game.open_gift()
	if won.items.is_empty():
		won.free()
		return
	_scene.open_safe()
	won.kind = "weekly" if big else "small"
	won.closed.connect(_shop_btn.grab_focus)
	add_child(won)


## darkens the scenery under the words
func _shade(r: Rect2, from: Vector2, to: Vector2, alpha: float) -> void:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0, 0, 0, alpha))
	g.gradient.set_color(1, Color(0, 0, 0, 0))
	g.fill_from = from
	g.fill_to = to
	var tr := TextureRect.new()
	tr.texture = g
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = r.position
	tr.size = r.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 12)
	b.theme_type_variation = "MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	_menu.add_child(b)
	return b


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(640, font_size + 10)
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
	Game.launch(int(save["seed"]), str(save["area"]), save)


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


func _on_awards() -> void:
	Sfx.play("beep", -4.0, 0.0)
	var list := AwardsMenu.new()
	add_child(list)
	list.closed.connect(_awards_btn.grab_focus)


## balance testing: every character's and monster's stats, kept across restarts (Balance)
func _on_stats() -> void:
	Sfx.play("beep", -4.0, 0.0)
	_stats = StatsMenu.new()
	add_child(_stats)
	_stats.closed.connect(_stats_btn.grab_focus)


func _process(delta: float) -> void:
	_gift_t += delta
	if _gift_t > 5.0:  # left open past the hour
		_gift_t = 0.0
		_show_gift()
	_t += delta
	var off := fmod(_t, 3.7) > 3.45 and fmod(_t * 17.0, 1.0) > 0.5  # broken neon
	_title.modulate.a = 0.25 if off else 1.0
