extends Control
## Title screen.

var _title: Label
var _press: Label
var _t := 0.0


func _ready() -> void:
	get_tree().paused = false
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var hero := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = preload("res://assets/sprites/player.png")
	at.region = Rect2(0, 0, 32, 32)
	hero.texture = at
	hero.stretch_mode = TextureRect.STRETCH_SCALE
	hero.size = Vector2(96, 96)
	hero.position = Vector2(272, 150)
	add_child(hero)
	for spec in [["res://assets/sprites/zombie.png", Vector2(120, 170), false],
			["res://assets/sprites/dog.png", Vector2(430, 176), true]]:
		var m := TextureRect.new()
		var mt := AtlasTexture.new()
		mt.atlas = load(spec[0])
		mt.region = Rect2(0, 0, 32, 32)
		m.texture = mt
		m.stretch_mode = TextureRect.STRETCH_SCALE
		m.size = Vector2(80, 80)
		m.position = spec[1]
		m.flip_h = spec[2]
		m.modulate = Color(0.35, 0.3, 0.3)
		add_child(m)

	_title = _label("DEAD SIGNAL", Vector2(0, 46), 44, Color(0.85, 0.15, 0.12))
	_label("The ship is dead. Reboot its 3 terminals. Survive.", Vector2(0, 104), 12, Color(0.7, 0.75, 0.8))
	_press = _label("", Vector2(0, 268), 14, Color(0.6, 0.95, 1.0))
	_label("Left stick move  ·  Right stick aim  ·  RT fire  ·  LT focus  ·  LB/RB weapons  ·  X reload  ·  A interact  ·  Y locator",
		Vector2(0, 312), 9, Color(0.5, 0.55, 0.6))
	_label("Keyboard: WASD  ·  mouse aim  ·  click fire  ·  Q/E weapons  ·  R reload  ·  F interact  ·  TAB locator  ·  ESC pause",
		Vector2(0, 328), 9, Color(0.5, 0.55, 0.6))


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(640, font_size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	# broken neon flicker
	var off := fmod(_t, 3.7) > 3.45 and fmod(_t * 17.0, 1.0) > 0.5
	_title.modulate.a = 0.25 if off else 1.0
	_press.text = "PRESS %s TO START" % Game.btn("A", "ENTER")
	_press.modulate.a = 0.5 + 0.5 * sin(_t * 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") or event.is_action_pressed("interact"):
		Game.reset_run()
		Sfx.play("online", -4.0, 0.0)
		get_tree().change_scene_to_file("res://scenes/world.tscn")
	elif event.is_action_pressed("back"):
		get_tree().quit()
