class_name Loading
extends CanvasLayer
## The loading screen. It also prepares the models while the main menu is on screen. It shows, from the moment a run is launched to the first picture of its area (View3D._warm_up
## fills the bar, then closes it). It's always there, only moved out of sight, so that it can be shown at
## once, even right before something that keeps the game busy.

const AWAY := Vector2(0, 100000)
const BAR := Rect2(220, 204, 200, 4)

var on := false
var _fill: ColorRect
var _k := 0.0
var _goal := 0.0
var _idle := 0  ## frames since the game started
var _preparing := true


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	offset = AWAY
	_rect(Rect2(-2000, -2000, 5000, 5000), Color(0.012, 0.014, 0.02), true)
	_label("DEAD SIGNAL", 132, 30, Color(0.85, 0.15, 0.12))
	_label("LOADING", 176, 12, Color(0.7, 0.75, 0.8))
	_rect(BAR, Color(0.14, 0.16, 0.2))
	_fill = _rect(Rect2(BAR.position, Vector2(0, BAR.size.y)), Color(0.35, 0.8, 0.9))


func _process(delta: float) -> void:
	_idle += 1
	if _idle > 20 and not on and _preparing:  # behind the menus, one model per frame
		_preparing = View3D.warm_step()
	if on:
		_k = move_toward(_k, _goal, delta * 3.0)
		_fill.size.x = BAR.size.x * _k


## drawn right now, before this even returns
func open() -> void:
	if on:
		return
	on = true
	_k = 0.0
	_goal = 0.08
	_fill.size.x = 0.0
	offset = Vector2.ZERO
	RenderingServer.force_draw()


## how far it got, 0..1
func reach(k: float) -> void:
	_goal = maxf(_goal, k)


func close() -> void:
	on = false
	offset = AWAY


## `everything`: catches the mouse too
func _rect(r: Rect2, color: Color, everything: bool = false) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_STOP if everything else Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _label(text: String, y: float, font_size: int, color: Color) -> void:
	var l := Label.new()
	l.theme = Game.ui_theme()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(640, font_size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
