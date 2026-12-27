class_name SubwayMenu
extends Control
## Subway map shown at a station console: a glowing network on the screen of an old terminal (Game.SUBWAY_LINES).
## Your station is red, the stations one ride away are green (the only ones you can pick), the ones further down
## the lines are grey. A small cyan square marks a computer already online. Pauses the game while open (solo).

const HERE := Color(1.0, 0.25, 0.2)
const NEXT := Color(0.35, 1.0, 0.5)
const FAR := Color(0.45, 0.62, 0.72)
const ONLINE := Color(0.4, 0.95, 1.0)
const GREEN := Color(0.25, 0.95, 0.72)
const PICKED := Color(1.0, 0.95, 0.5)
const R := 9.0  ## half the diagonal of a station
## where the lines bend between two stations
const BENDS: Dictionary = {
	"cantina prison": Vector2(236, 108), "junkyard city": Vector2(518, 108),
	"cantina laboratory": Vector2(236, 260), "crypt city": Vector2(518, 260),
}

var current_area := ""
var _links: Array[String] = []
var _buttons: Dictionary = {}  ## station id -> Button (green stations only)
var _stay: Button
var _ways: Array = []  ## each line as it is drawn, its corners rounded


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	_links = Game.subway_links(current_area)

	for line in Game.SUBWAY_LINES:
		_ways.append(_way(line["stops"]))
	_label("> SUBWAY NETWORK", Vector2(24, 16), 16, GREEN)
	_label("%d of %d computers online" % [Game.terminals_online.size(), Game.STATION_POS.size() - 1], Vector2(24, 38), 10, Color(GREEN, 0.7))
	_label("computer online", Vector2(508, 330), 10, Color(GREEN, 0.7))

	for id in Game.STATION_POS:
		var pos: Vector2 = Game.STATION_POS[id]
		var here: bool = id == current_area
		var near: bool = id in _links
		var color := HERE if here else (NEXT if near else FAR)
		var above := pos.y < 200.0
		var name_l := _label(str(Game.AREAS[id]["name"]).to_upper(), pos + Vector2(-60, -33 if above else 15), 11, color.lerp(Color.WHITE, 0.25))
		name_l.size = Vector2(120, 16)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if id == "cantina":  # ends where the line leaves
			name_l.position.x = pos.x - 122
			name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		elif id == "city":  # right of both lines
			name_l.text = name_l.text.replace(" ", "\n")
			name_l.position = pos + Vector2(-12, 22)
			name_l.size = Vector2(84, 30)
			name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_l.add_theme_constant_override("line_spacing", -3)
		if here or near:
			var tag := _label("YOU" if here else "[ RIDE ]", pos + Vector2(-60, 15 if above else 29), 9, Color(color, 0.9))
			tag.size = Vector2(120, 13)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if id == "cantina":
				tag.position.x = pos.x - 126
				tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			elif id == "city":
				tag.position = pos + Vector2(-12, 50)
				tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if near:  # an invisible button over the station and its name
			var b := Button.new()
			b.focus_mode = Control.FOCUS_ALL
			b.position = pos - Vector2(46, 34) if id != "city" else pos - Vector2(20, 20)
			b.size = Vector2(92, 78) if id != "city" else Vector2(92, 86)
			for state in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
				b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			b.pressed.connect(_go.bind(id))
			b.mouse_entered.connect(b.grab_focus)
			add_child(b)
			_buttons[id] = b

	_stay = Button.new()
	_stay.text = "Stay here"
	_stay.position = Vector2(270, 320)
	_stay.size = Vector2(100, 22)
	_stay.pressed.connect(_close)
	add_child(_stay)
	_link_choices()
	var first: Control = _buttons.values()[0] if not _buttons.is_empty() else _stay
	first.grab_focus()


## with the stick or the arrows: from station to station first, "Stay here" only below them
func _link_choices() -> void:
	for id: String in _buttons:
		var b: Button = _buttons[id]
		for side: Array in [[SIDE_LEFT, Vector2.LEFT], [SIDE_RIGHT, Vector2.RIGHT], [SIDE_TOP, Vector2.UP], [SIDE_BOTTOM, Vector2.DOWN]]:
			var best: Control = _stay if side[0] == SIDE_BOTTOM else b
			var nearest := INF
			for other: String in _buttons:
				var way: Vector2 = Game.STATION_POS[other] - Game.STATION_POS[id]
				if other != id and way.dot(side[1]) > 1.0 and way.length() < nearest:
					nearest = way.length()
					best = _buttons[other]
			b.set_focus_neighbor(side[0], b.get_path_to(best))


func _way(stops: Array) -> PackedVector2Array:
	var p: Array[Vector2] = []
	for i in stops.size():
		if i > 0 and BENDS.has("%s %s" % [stops[i - 1], stops[i]]):
			p.append(BENDS["%s %s" % [stops[i - 1], stops[i]]])
		p.append(Game.STATION_POS[stops[i]])
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size() - 1):
		var a := p[i].move_toward(p[i - 1], 6.0)
		var b := p[i].move_toward(p[i + 1], 6.0)
		for k in 7:
			var t := k / 6.0
			out.append(a.lerp(p[i], t).lerp(p[i].lerp(b, t), t))
	out.append(p[-1])
	return out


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
	queue_redraw()  # the pulse of your station, the brackets of the picked one


func _diamond(at: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.02, 0.022))
	for x in range(0, 640, 20):
		draw_line(Vector2(x, 0), Vector2(x, 360), Color(GREEN, 0.035))
	for y in range(0, 360, 20):
		draw_line(Vector2(0, y), Vector2(640, y), Color(GREEN, 0.035))
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
	for i in _ways.size():  # a neon tube: a wide faint glow, narrower and brighter towards the middle
		var c: Color = Game.SUBWAY_LINES[i]["color"]
		for glow: Vector2 in [Vector2(16, 0.06), Vector2(10, 0.12), Vector2(5, 0.35), Vector2(2, 1.0)]:
			draw_polyline(_ways[i], Color(c, glow.y), glow.x, true)
	for id in Game.STATION_POS:
		var pos: Vector2 = Game.STATION_POS[id]
		var here: bool = id == current_area
		var c := HERE if here else (NEXT if id in _links else FAR)
		draw_circle(pos, 15.0 + (pulse * 5.0 if here else 0.0), Color(c, 0.08 + (0.10 * pulse if here else 0.0)))
		draw_circle(pos, 11.0, Color(c, 0.15))
		var edge := _diamond(pos, R)
		draw_colored_polygon(edge, Color(0.01, 0.03, 0.03))
		edge.append(edge[0])
		draw_polyline(edge, c, 1.6, true)
		if here or id in _links:
			draw_colored_polygon(_diamond(pos, 4.5), c)
		if Game.terminals_online.has(id):
			draw_rect(Rect2(pos + Vector2(9, -14), Vector2(5, 5)), ONLINE)
		var b: Button = _buttons.get(id)
		if b and b.has_focus():  # brackets around the one that's picked
			for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := pos + v * (15.0 + pulse * 1.5)
				draw_line(corner, corner - Vector2(v.x * 7.0, 0), PICKED, 2.0)
				draw_line(corner, corner - Vector2(0, v.y * 7.0), PICKED, 2.0)
	draw_rect(Rect2(497, 335, 5, 5), ONLINE)
	for y in range(0, 360, 3):  # the lines of an old screen
		draw_line(Vector2(0, y), Vector2(640, y), Color(0, 0, 0, 0.14))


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
