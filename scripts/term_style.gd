class_name TermStyle
extends StyleBox
## How every button looks (Game.ui_theme): the screen of an old terminal. Green letters between corner brackets; the one
## selected lights up from left to right, dark on bright, with scan lines and a blinking arrow. The big ones that show
## a picture or several texts ("CardButton") keep a dark screen, only their frame lights up.

const GREEN := Color(0.30, 0.95, 0.78)
const TEXT := Color(0.52, 0.88, 0.78)
const DARK := Color(0.0, 0.10, 0.08)  ## letters on a lit button
const SCREEN := Color(0.008, 0.045, 0.045, 0.86)
const SWEEP := 0.10  ## s: how long the light takes to go across
const BLINK := 0.45

static var _lit_at := 0  ## ms: when the present one was selected

var state := "normal"  ## normal, hover, focus, pressed, disabled; "panel": what holds buttons, without brackets
var card := false


static func make(for_state: String, is_card: bool = false, left: float = 8.0) -> TermStyle:
	var s := TermStyle.new()
	s.state = for_state
	s.card = is_card
	s.content_margin_left = left
	s.content_margin_right = 8.0
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	return s


## the three kinds of buttons: plain ones, those of a vertical menu (words on the left, after the arrow), and cards
static func dress(theme: Theme) -> void:
	for kind in ["Button", "MenuItem", "CardButton"]:
		if kind != "Button":
			theme.set_type_variation(kind, "Button")
		var on_card: bool = kind == "CardButton"
		for s in ["normal", "hover", "focus", "pressed", "disabled"]:
			theme.set_stylebox(s, kind, make(s, on_card, 16.0 if kind == "MenuItem" else 8.0))
		theme.set_stylebox("hover_pressed", kind, make("pressed", on_card, 16.0 if kind == "MenuItem" else 8.0))
		theme.set_color("font_color", kind, TEXT)
		theme.set_color("font_disabled_color", kind, Color(0.27, 0.42, 0.38))
		for c in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(c, kind, Color.WHITE if on_card else DARK)
	theme.set_stylebox("panel", "Screen", make("panel"))
	theme.set_stylebox("normal", "LineEdit", make("normal"))
	theme.set_stylebox("focus", "LineEdit", make("focus", true))
	theme.set_color("font_color", "LineEdit", Color(0.80, 1.0, 0.93))
	theme.set_color("caret_color", "LineEdit", GREEN)
	theme.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.45))
	for bar in ["VScrollBar", "HScrollBar"]:
		for s in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(GREEN, 0.07) if s == "scroll" else Color(GREEN.darkened(0.45 if s == "grabber" else 0.15), 0.9)
			box.set_content_margin_all(3)
			theme.set_stylebox(s, bar, box)


## Game: another control was selected. A tick, and the light goes across it
static func selected(c: Control) -> void:
	if not c is Button or (c as Button).flat:
		return
	var now := Time.get_ticks_msec()
	if now - _lit_at > 60:  # not when a page has just been built
		Sfx.play("reel_tick", -16.0, 0.06)
	_lit_at = now


## Game, at every picture: the selected button is drawn again while something moves on it
static func animate(tree: SceneTree) -> void:
	var c := tree.root.gui_get_focus_owner()
	if c is Button:
		var ms := Time.get_ticks_msec() - _lit_at
		if ms < SWEEP * 1000.0 + 60.0 or ms % int(BLINK * 1000.0) < 40:
			c.queue_redraw()


func _draw(to: RID, r: Rect2) -> void:
	var lit := state in ["hover", "focus", "pressed"]
	var c := GREEN
	if state == "hover":
		c = GREEN.darkened(0.42)
	elif state == "pressed":
		c = GREEN.lightened(0.35)
	if lit and not card:
		var far := 1.0
		if state == "focus":
			far = clampf((Time.get_ticks_msec() - _lit_at) / (SWEEP * 1000.0), 0.12, 1.0)
			_rect(to, r, GREEN.darkened(0.55))
		_rect(to, Rect2(r.position, Vector2(r.size.x * far, r.size.y)), c)
		_scan(to, r, Color(0, 0.12, 0.10, 0.20))
		if state != "hover" and r.size.x > 44.0 and ((Time.get_ticks_msec() - _lit_at) / int(BLINK * 1000.0)) % 2 == 0:
			var a := r.position + Vector2(4.0, r.size.y / 2.0)
			RenderingServer.canvas_item_add_polygon(to, PackedVector2Array([a - Vector2(0, 3.5), a + Vector2(5, 0), a + Vector2(0, 3.5)]), PackedColorArray([DARK, DARK, DARK]))
		return
	if state == "panel":
		_rect(to, r, Color(0.02, 0.075, 0.072, 0.9))
		_rect(to, Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color(GREEN, 0.14))
		return
	_rect(to, r, Color(GREEN.darkened(0.80), 0.92) if lit else SCREEN)
	if card and lit:
		_scan(to, r, Color(GREEN, 0.045))
		for e: Rect2 in [Rect2(r.position, Vector2(r.size.x, 1)), Rect2(r.position, Vector2(1, r.size.y)),
				Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Rect2(r.end.x - 1, r.position.y, 1, r.size.y)]:
			_rect(to, e, c)
	# the brackets
	var thick := 2.0 if card and lit else 1.0
	var side := c if lit else Color(GREEN, 0.16 if state == "disabled" else 0.55)
	var w := minf(12.0 if card else 6.0, r.size.x / 3.0)
	var h := minf(12.0 if card else 5.0, r.size.y / 3.0)
	for x in [0.0, 1.0]:
		for y in [0.0, 1.0]:
			var corner := r.position + Vector2(x, y) * r.size
			_rect(to, Rect2(corner.x - w * x, corner.y - thick * y, w, thick), side)
			_rect(to, Rect2(corner.x - thick * x, corner.y - h * y + thick * (1.0 - y), thick, h - thick), side)


func _rect(to: RID, r: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_rect(to, r, c)


func _scan(to: RID, r: Rect2, c: Color) -> void:
	for y in range(1, int(r.size.y), 2):
		_rect(to, Rect2(r.position.x, r.position.y + y, r.size.x, 1.0), c)
