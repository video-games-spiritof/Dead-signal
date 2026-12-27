extends Control
## The subway ride between two areas (RideScene): the team in the carriage, and the line it follows. It also hides
## the loading: a new area is built meanwhile, and the ride lasts until it's ready.

const RIDE_TIME := 2.2

var from_area := ""
var to_area := ""
var _t := 0.0
var _first := 0  ## the frame it appeared
var _left := false
var _begun := false
var _ready_to_stop := false
var _color := Color(0.6, 0.85, 1.0)  ## of the line it follows


func _ready() -> void:
	_first = Engine.get_process_frames()
	Sfx.set_tension(false)  # the Death's music never follows you out of an area
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Sfx.play("zip", -8.0, 0.0)
	var scene := RideScene.new()
	scene.to_name = str(Game.AREAS[to_area]["name"])
	if Net.online:
		for id in Net.players:
			if not bool(Net.players[id]["gone"]):
				scene.team.append(str(Net.players[id]["char"]))
	else:
		scene.team.append(Game.character)
	add_child(scene)
	for line in Game.SUBWAY_LINES:
		if from_area in line["stops"] and to_area in line["stops"]:
			_color = line["color"]
	for side in 2:
		var l := Label.new()
		l.text = str(Game.AREAS.get([from_area, to_area][side], {}).get("name", "")).to_upper()
		l.position = Vector2(40 if side == 0 else 440, 327)
		l.size = Vector2(160, 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 0 else HORIZONTAL_ALIGNMENT_LEFT
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(0.65, 0.7, 0.75) if side == 0 else Color.WHITE)
		add_child(l)


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	queue_redraw()
	if not _begun and _t > 0.0 and Engine.get_process_frames() > _first + 1:
		_begun = true
		_prepare()
	if _t >= RIDE_TIME and _ready_to_stop and not _left:
		_left = true
		Game.finish_ride(to_area)


func _prepare() -> void:
	await Game.prepare_area(to_area)
	_ready_to_stop = true


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 16), Color.BLACK)
	draw_rect(Rect2(0, 312, 640, 48), Color.BLACK)
	# the way from one station to the next, and where the train is
	var a := Vector2(214, 336)
	var b := Vector2(426, 336)
	var at := a.lerp(b, minf(ease(_t / RIDE_TIME, -1.6), 0.96))
	draw_line(a, b, Color(_color, 0.28), 4.0)
	draw_line(a, at, _color, 4.0)
	for p: Vector2 in [a, b]:
		draw_circle(p, 6.0, Color.BLACK)
		draw_arc(p, 5.0, 0.0, TAU, 24, _color, 2.0, true)
	draw_rect(Rect2(at - Vector2(9, 4), Vector2(18, 8)), Color.WHITE)
	for k in 3:
		draw_rect(Rect2(at + Vector2(-7 + k * 5, -2), Vector2(3, 3)), Color(0.1, 0.12, 0.15))
	# it starts and ends in the dark
	var dark := maxf(1.0 - _t / 0.25, (_t - RIDE_TIME + 0.2) / 0.2 if _ready_to_stop else 0.0)
	if dark > 0.0:
		draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, minf(dark, 1.0)))
