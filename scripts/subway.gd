extends Control
## The subway ride between two areas: a dark tunnel with passing lights. It also hides the loading: a new area
## is built meanwhile, and the ride lasts until it's ready.

const RIDE_TIME := 1.8

var from_area := ""
var to_area := ""
var _t := 0.0
var _first := 0  ## the frame it appeared
var _left := false
var _begun := false
var _ready_to_stop := false


func _ready() -> void:
	_first = Engine.get_process_frames()
	Sfx.set_tension(false)  # the Death's music never follows you out of an area
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Sfx.play("zip", -8.0, 0.0)
	var label := Label.new()
	label.text = "%s   →   %s" % [str(Game.AREAS.get(from_area, {}).get("name", "")), str(Game.AREAS[to_area]["name"])]
	label.position = Vector2(0, 300)
	label.size = Vector2(640, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	add_child(label)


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
	draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.01, 0.015))
	# tunnel lights rushing past the window
	for i in 6:
		var x := fposmod(i * 140.0 - _t * 900.0, 840.0) - 100.0
		draw_rect(Rect2(x, 90, 60, 6), Color(1.0, 0.85, 0.55, 0.8))
		draw_rect(Rect2(x - 20, 96, 100, 90), Color(1.0, 0.8, 0.5, 0.05))
	# the carriage window frame
	draw_rect(Rect2(60, 70, 520, 150), Color(0.15, 0.17, 0.2), false, 6.0)
	draw_line(Vector2(320, 70), Vector2(320, 220), Color(0.15, 0.17, 0.2), 6.0)
	# a gentle sway
	var sway := sin(_t * 9.0) * 2.0
	draw_rect(Rect2(0, 230 + sway, 640, 4), Color(0.2, 0.22, 0.26))
