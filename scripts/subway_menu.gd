class_name SubwayMenu
extends Control
## Subway map shown at a station console, drawn like a metro map (Game.SUBWAY_LINES).
## Your station glows red, the stations one ride away are green (the only ones you can pick),
## the ones further down the lines are blue. A cyan dot marks a computer already online.
## Pauses the game while open (solo).

const HERE := Color(1.0, 0.22, 0.18)
const NEXT := Color(0.3, 0.95, 0.4)
const FAR := Color(0.3, 0.55, 1.0)
const ONLINE := Color(0.4, 0.95, 1.0)
const R := 8.0  ## station dot radius
## which side of the dot each name goes on (keeps names off the lines)
const LABEL_SIDE: Dictionary = {
	"laboratory": "up", "garage": "up", "prison": "right", "bridge": "right",
	"dormitory": "right", "asylum": "down", "cantina": "down", "crypt": "down",
}

var current_area := ""
var _links: Array[String] = []
var _buttons: Dictionary = {}  ## station id -> Button (green stations only)
var _stay: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	_links = Game.subway_links(current_area)

	var title := _label("SUBWAY MAP", Vector2(0, 22), 14, Color(0.5, 0.85, 1.0))
	title.size.x = 640
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label("Pick a green station", Vector2(0, 42), 10, Color(0.7, 0.75, 0.8))
	hint.size.x = 640
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for id in Game.STATION_POS:
		var pos: Vector2 = Game.STATION_POS[id]
		var color := HERE if id == current_area else (NEXT if id in _links else FAR)
		var name_l := _label(str(Game.AREAS[id]["name"]), Vector2.ZERO, 10, color.lerp(Color.WHITE, 0.35))
		name_l.size = Vector2(90, 14)
		match str(LABEL_SIDE.get(id, "down")):
			"up":
				name_l.position = pos + Vector2(-45, -R - 17)
				name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			"right":
				name_l.position = pos + Vector2(R + 5, -8)
			_:
				name_l.position = pos + Vector2(-45, R + 3)
				name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if id in _links:  # invisible button over the dot and its name
			var b := Button.new()
			b.flat = true
			b.focus_mode = Control.FOCUS_ALL
			var area := Rect2(pos - Vector2(R + 4, R + 4), Vector2(R + 4, R + 4) * 2).merge(name_l.get_rect())
			b.position = area.position
			b.size = area.size
			b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
			b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			b.pressed.connect(_go.bind(id))
			b.mouse_entered.connect(b.grab_focus)
			add_child(b)
			_buttons[id] = b

	_stay = Button.new()
	_stay.text = "Stay here"
	_stay.position = Vector2(270, 326)
	_stay.size = Vector2(100, 22)
	_stay.pressed.connect(_close)
	add_child(_stay)
	var first: Control = _buttons.values()[0] if not _buttons.is_empty() else _stay
	first.grab_focus()


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _process(_delta: float) -> void:
	queue_redraw()  # pulsing "you are here" and the focus ring


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.04, 0.95))
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
	# lines: a dark casing, then the line colour
	for line in Game.SUBWAY_LINES:
		var pts := PackedVector2Array()
		for id in line["stops"]:
			pts.append(Game.STATION_POS[id])
		draw_polyline(pts, Color(0, 0, 0, 0.8), 9.0, true)
		draw_polyline(pts, line["color"], 5.0, true)
	# stations
	for id in Game.STATION_POS:
		var pos: Vector2 = Game.STATION_POS[id]
		if id == current_area:
			draw_circle(pos, R + 6.0 + pulse * 4.0, Color(HERE, 0.15 + 0.15 * pulse))
			draw_circle(pos, R + 3.0, Color(HERE, 0.35))
			draw_circle(pos, R, HERE)
			draw_circle(pos, R * 0.45, Color(1.0, 0.85, 0.8))
		else:
			var c := NEXT if id in _links else FAR
			draw_circle(pos, R, Color(0.05, 0.06, 0.08))
			draw_arc(pos, R - 1.5, 0.0, TAU, 24, c, 3.0, true)
		if Game.terminals_online.has(id):
			draw_circle(pos + Vector2(R, -R), 2.5, ONLINE)
		var b: Button = _buttons.get(id)
		if b and b.has_focus():  # the selected destination
			draw_arc(pos, R + 5.0 + pulse * 1.5, 0.0, TAU, 28, Color(1.0, 0.95, 0.5), 2.0, true)
	# legend
	var y := 308.0
	var x := 150.0
	for item in [[HERE, "YOU ARE HERE"], [NEXT, "ONE RIDE AWAY"], [FAR, "FURTHER"], [ONLINE, "COMPUTER ONLINE"]]:
		draw_circle(Vector2(x, y), 4.0, item[0])
		draw_string(get_theme_default_font(), Vector2(x + 8, y + 4), item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
			Color(0.75, 0.8, 0.85))
		x += 92.0


func _go(id: String) -> void:
	if not (id in _links):
		return
	Sfx.play("online", -6.0, 0.0)
	get_tree().paused = false
	queue_free()  # the area is kept in memory: don't leave the menu open in it
	Game.request_travel(id)


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
