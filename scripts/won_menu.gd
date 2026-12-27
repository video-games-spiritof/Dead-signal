class_name WonMenu
extends Control
## A safe of the title screen (or the shop's chest) being opened: it shakes, its door flies open, and what it held is
## drawn on slot machine reels that stop one after the other, over a casino tune. Any button skips to the end.
## Everything is already his when it starts: closing the game changes nothing.

signal closed

const ITEMS := preload("res://assets/icons/items.png")
const MERCHANT := preload("res://assets/icons/merchant.png")
const TITLES := {"small": "SMALL SAFE", "weekly": "WEEKLY SAFE", "chest": "CHEST"}
const OPENS := 1.7  ## s: when the door gives way
const SPINS := 2.1  ## when the reels start
const FIRST := 1.7  ## how long the first one spins
const NEXT := 1.0  ## and each one after it
const REEL := Vector2(124, 78)
const REEL_Y := 76.0
const LOW := 264.0  ## where the open safe stands, under the reels
const GOLD := Color(1.0, 0.82, 0.32)
const RED := Color(0.82, 0.12, 0.16)
const PAPER := Color(0.95, 0.92, 0.82)

var kind := "small"
var items: Array[String] = []

var _t := 0.0
var _opened := false
var _done := false
var _stopped := 0  ## how many reels have
var _knocks := 0
var _reels: Array[Reel] = []
var _words: Array = []  ## per item: [its name, what it does]
var _coins: Array[Dictionary] = []
var _glow := 0.0  ## a flash of light, fading
var _title: Label
var _hint: Label
var _ok: Button
var _air: Control  ## what flies in front
var _view: TextureRect
var _box: Node3D
var _door: Node3D
var _wheel: Node3D
var _light: OmniLight3D


func _ready() -> void:
	theme = Game.ui_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_stage()
	_air = Control.new()  # over the reels, under the words
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.z_index = 1
	_air.draw.connect(_draw_air)
	add_child(_air)
	for i in items.size():
		var x := 320.0 + (i - (items.size() - 1) / 2.0) * 200.0
		var r := Reel.new()
		r.position = Vector2(x, REEL_Y) - Vector2(REEL.x / 2.0, 0)
		r.size = REEL
		r.fill(items[i], 16 + i * 7)
		r.visible = false
		add_child(r)
		_reels.append(r)
		var name_l := _line(Game.item_name(items[i]), Rect2(x - 97, REEL_Y + REEL.y + 12, 194, 34), 13, GOLD)
		var desc := _line(Game.item_desc(items[i]), Rect2(x - 97, REEL_Y + REEL.y + 46, 194, 60), 9, Color(0.78, 0.82, 0.88))
		if items.size() == 1:
			desc.position.x = 150
			desc.size.x = 340
		_words.append([name_l, desc])
		name_l.visible = false
		desc.visible = false
	_title = _line(TITLES[kind], Rect2(0, 18, 640, 34), 24, GOLD)
	_hint = _line("%s SKIP" % Game.btn("A", "ENTER"), Rect2(0, 336, 640, 16), 9, Color(1, 1, 1, 0.35))
	_ok = Button.new()
	_ok.text = "Take them" if items.size() > 1 else "Take it"
	_ok.position = Vector2(260, 326)
	_ok.size = Vector2(120, 26)
	_ok.visible = false
	_ok.pressed.connect(close)
	_ok.z_index = 2
	add_child(_ok)
	get_viewport().gui_release_focus()
	Sfx.casino(true)


func _exit_tree() -> void:
	Sfx.casino(false)


# ------------------------------------------------------------------ the safe, in 3D
func _stage() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(720, 720)
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	add_child(port)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(.8, .8, 1)
	we.environment.ambient_light_energy = .3
	port.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -32, 0)
	sun.light_color = Color(1, .92, .8)
	sun.light_energy = 1.2
	port.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.position = Vector3(0, 1.75, 5.2)
	port.add_child(cam)
	cam.look_at(Vector3(0, .8, 0))
	_box = Node3D.new()
	_box.scale = Vector3.ONE * (.78 if kind == "small" else 1.0)
	port.add_child(_box)
	_door = Node3D.new()
	if kind == "chest":
		var b := Bake.new()
		Models.crate(b, 0.0, false)
		b.box(Vector3(1.1, .02, .7), Color(1, .84, .42), Vector3(0, .625, 0), Vector3.ZERO, true)
		b.node(_box)
		var lid := Bake.new()
		Models.crate_lid(lid, 0.0, 0.0)
		lid.node(_door)
		_door.position = Vector3(0, .62, -.4)
	else:
		var parts := Props3D.safe_parts()
		for i in 3:
			var m := MeshInstance3D.new()
			m.mesh = parts[i]
			[_box, _door, _door][i].add_child(m)
			_wheel = m
		_wheel.position = Vector3(.58, .75, .2)
		_door.position = Vector3(-.7, 0, .4)
	_box.add_child(_door)
	_light = OmniLight3D.new()
	_light.light_color = Color(1, .8, .4)
	_light.omni_range = 4.0
	_light.light_energy = 0.0
	_light.position = Vector3(0, .9, .9)
	_box.add_child(_light)
	_view = TextureRect.new()
	_view.texture = port.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)


# ------------------------------------------------------------------ the show
func _process(delta: float) -> void:
	_t += delta
	_glow = maxf(0.0, _glow - delta * 1.8)
	_shake()
	if not _opened and _t >= OPENS:
		_open()
	for i in _reels.size():
		var r := _reels[i]
		r.visible = _t >= SPINS - .25
		r.scale = Vector2.ONE * clampf((_t - SPINS + .25) / .25, .01, 1.0)
		r.pivot_offset = Vector2(REEL.x / 2.0, 140)  # they come out of the safe
		if r.stopped:
			continue
		if r.spin((_t - SPINS) / (FIRST + NEXT * i)) and i == _stopped:
			Sfx.play("reel_tick", -8.0, 0.04)
		if r.stopped:
			_stop(i)
	if _opened and not _done and _stopped == _reels.size():
		_finish()
	_title.modulate = Color.WHITE.lerp(Color(1.6, 1.3, 1.0), .5 + .5 * sin(_t * 6.0)) if _done else Color.WHITE
	_hint.visible = not _done
	for k in range(_coins.size() - 1, -1, -1):
		var c := _coins[k]
		c["v"] += Vector2(0, 520) * delta
		c["p"] += c["v"] * delta
		c["a"] += c["w"] * delta
		if (c["p"] as Vector2).y > 380:
			_coins.remove_at(k)
	queue_redraw()
	_air.queue_redraw()


## it trembles harder and harder, jumping three times; then it's open, smaller, under the reels
func _shake() -> void:
	var at := Vector2(320, 190)
	var wide := 300.0
	if not _opened:
		var fall := clampf(_t / .3, 0, 1)
		at.y -= 260.0 * (1.0 - fall * fall)
		var beat := fmod(maxf(0.0, _t - .35), .45) / .45
		var knock := int(maxf(0.0, _t - .35) / .45) + int(_t >= .3)
		if knock > _knocks:
			_knocks = knock
			Sfx.play("clank" if knock > 1 else "slam", -8.0 + knock * 1.5, .06)
		var force := .5 + .35 * _knocks
		at.y -= absf(sin(beat * PI)) * 9.0 * force * float(_t > .35)
		at += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * force * float(_t > .35)
		_box.rotation.z = sin(_t * 46.0) * .035 * force * (1.0 - beat) * float(_t > .35)
		if _wheel:
			_wheel.rotation.z = -_t * _t * 5.0
	else:
		var k := clampf((_t - OPENS) / .45, 0, 1)
		k = k * k * (3.0 - 2.0 * k)
		var swing := clampf((_t - OPENS) / .28, 0, 1)
		swing = 1.0 - pow(1.0 - swing, 3.0) + sin(swing * PI) * .12
		if kind == "chest":
			_door.rotation.x = -1.95 * swing
		else:
			_door.rotation.y = -2.0 * swing
		_box.rotation.z = 0.0
		_light.light_energy = 2.6 + .5 * sin(_t * 7.0)
		at.y = lerpf(190, LOW, k)
		wide = lerpf(300, 150, k)
	_view.size = Vector2.ONE * wide
	_view.position = at - _view.size / 2.0


func _open() -> void:
	_opened = true
	_glow = 1.0
	_throw(Vector2(320, 190), 34, 330.0)
	Sfx.play("online", -2.0, 0.0)
	Sfx.play("explosion", -16.0, 0.0)


func _stop(i: int) -> void:
	_stopped += 1
	for l: Label in _words[i]:
		l.visible = true
	var l: Label = _words[i][0]
	l.pivot_offset = Vector2(l.size.x / 2.0, 9)
	l.scale = Vector2.ONE * 1.5
	create_tween().tween_property(l, "scale", Vector2.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_throw(_reels[i].position + REEL / 2.0, 10, 210.0)
	Sfx.play("reel_stop", 0.0, 0.0)


func _finish() -> void:
	_done = true
	_glow = .7
	_throw(Vector2(320, LOW), 46, 430.0)
	Sfx.play("jackpot", 0.0, 0.0)
	_ok.visible = true
	_ok.grab_focus()


func _skip() -> void:
	if not _opened:
		_open()
	_t = maxf(_t, SPINS + FIRST + NEXT * _reels.size())


func _throw(from: Vector2, n: int, force: float) -> void:
	for i in n:
		var a := randf_range(-PI * .95, -PI * .05)
		_coins.append({"p": from, "v": Vector2(cos(a) * .8, sin(a)) * force * randf_range(.5, 1.1), "a": randf() * TAU, "w": randf_range(6, 16), "r": randf_range(3.0, 5.5)})


# ------------------------------------------------------------------ the picture
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.012, 0.03))
	var mid := Vector2(320, 190)
	var lit := clampf((_t - OPENS) / .4, 0, 1)
	for i in 12:  # a dim spotlight on it
		draw_circle(mid, 260.0 - i * 20.0, Color(.55, .16, .12, .028))
	for i in 16:  # rays of light, once it's open
		var a := TAU * i / 16 + _t * .16
		var c := Color(GOLD, .13 * lit) if i % 2 == 0 else Color(RED, .22 * lit)
		draw_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a) * 460, mid + Vector2.from_angle(a + TAU / 16) * 460]),
			PackedColorArray([c, Color(c, 0), Color(c, 0)]))
	for r in _reels:
		if r.visible and r.scale.x >= 1.0:
			_marquee(Rect2(r.position, REEL).grow(9), r.stopped)


## a frame of light bulbs, chasing each other until its reel stops
func _marquee(r: Rect2, won: bool) -> void:
	draw_rect(r, Color(0.36, 0.05, 0.08))
	draw_rect(r, GOLD.darkened(.25), false, 1.5)
	var inside := r.grow(-4.5)
	var round := 2.0 * (inside.size.x + inside.size.y)
	var n := int(round / 11.0)
	for i in n:
		var d := round * i / n
		var p := inside.position
		if d < inside.size.x:
			p += Vector2(d, 0)
		elif d < inside.size.x + inside.size.y:
			p += Vector2(inside.size.x, d - inside.size.x)
		elif d < 2.0 * inside.size.x + inside.size.y:
			p += Vector2(2.0 * inside.size.x + inside.size.y - d, inside.size.y)
		else:
			p += Vector2(0, round - d)
		var on := int(_t * 6.0) % 2 == i % 2 if won else (i - int(_t * 14.0)) % 4 == 0
		if on:
			draw_circle(p, 3.6, Color(GOLD, .25))
		draw_circle(p, 2.0, Color(1, .95, .7) if on else Color(.45, .28, .12))


func _draw_air() -> void:
	for c in _coins:
		var p: Vector2 = c["p"]
		var r: float = c["r"]
		var w := absf(cos(c["a"]))
		_air.draw_set_transform(p, sin(c["a"] * .3) * .5, Vector2(maxf(.18, w), 1))
		_air.draw_circle(Vector2.ZERO, r, Color(.72, .46, .08))
		_air.draw_circle(Vector2.ZERO, r * .78, Color(1, .84, .34).lightened(.35 * w * w))
	_air.draw_set_transform(Vector2.ZERO)
	if _glow > 0.0:
		_air.draw_rect(Rect2(Vector2.ZERO, size), Color(1, .9, .6, _glow * _glow * .75))


func _line(text: String, r: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # before the text, or its width would be the whole line's
	l.text = text
	l.position = r.position
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.z_index = 2
	add_child(l)
	l.size = r.size
	return l


func _input(event: InputEvent) -> void:
	var back := event.is_action_pressed("back") or event.is_action_pressed("ui_cancel")
	if _done:
		if back:
			get_viewport().set_input_as_handled()
			close()
	elif back or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.is_pressed()):
		get_viewport().set_input_as_handled()
		if _t > .4:  # not the press that opened it
			_skip()


func close() -> void:
	closed.emit()
	queue_free()


## one reel: a strip of the shop's pictures that slows down onto the prize
class Reel extends Control:
	var stopped := false
	var _strip: Array[String] = []
	var _at := 0.0

	func _init() -> void:
		clip_contents = true

	func fill(prize: String, n: int) -> void:
		var all := Game.shop_items() + ["credits"]
		for i in n:
			_strip.append(all.pick_random())
		_strip.append(prize)
		_strip.append(all.pick_random())

	## `k`: 0 it starts .. 1 it stops. True each time a picture goes by
	func spin(k: float) -> bool:
		var was := floori(_at)
		k = clampf(k, 0, 1)
		var end := _strip.size() - 2.0
		_at = end * (1.0 - pow(1.0 - k, 2.3)) + sin(clampf((k - .86) / .14, 0, 1) * PI) * .12
		stopped = k >= 1.0
		queue_redraw()
		return floori(_at) != was

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), WonMenu.PAPER)
		for i in range(maxi(0, floori(_at) - 1), mini(_strip.size(), floori(_at) + 3)):
			_picture(_strip[i], Vector2(size.x / 2.0, size.y * (.5 + _at - i)))
		for q in [[0.0, .30], [1.0, .70]]:  # the reel is round
			var y0: float = size.y * float(q[0])
			var y1: float = size.y * float(q[1])
			draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]),
				PackedColorArray([Color(.12, .05, .02, .62), Color(.12, .05, .02, .62), Color(.12, .05, .02, 0), Color(.12, .05, .02, 0)]))

	func _picture(item: String, mid: Vector2) -> void:
		var q := item.split(":")
		if item == "credits":
			for i in 3:
				draw_circle(mid + Vector2(-16 + i * 16, 8 - (i % 2) * 14), 15, Color(.70, .44, .08))
				draw_circle(mid + Vector2(-16 + i * 16, 7 - (i % 2) * 14), 12, Color(1, .82, .32))
			return
		var sheet: Texture2D = WonMenu.ITEMS
		var from := Rect2(0, 0, 64, 64)
		var to := Vector2(62, 62)
		if q[0] == "side":
			var tool: Dictionary = Game.tools_for(q[1])[int(q[2]) % Game.SIDE].merged(Game.SIDE_GRADES[q[1]][int(q[2])]["set"], true)
			sheet = ShopMenu.TOOLS
			from = Rect2(int(tool["icon"]) * 160, 0, 160, 80)
			to = Vector2(116, 58)
		elif q[0] == "half":
			sheet = InventoryMenu.HALVES
			from = Rect2(InventoryMenu.half_frame(q[1], Game.HALF_SHOP) * 64, 0, 64, 40)
			to = Vector2(90, 56)
		elif Game.PERKS[item]["for"] == "deal":
			sheet = WonMenu.MERCHANT
			from = Rect2(Vector2.ZERO, sheet.get_size())
			to = Vector2(90, 90.0 * from.size.y / from.size.x)
		else:
			from.position.x = 64 * InventoryMenu.ITEM_ORDER.find({"kit": "medkit", "slot": "slots", "tape": "tape"}[Game.PERKS[item]["for"]])
		draw_texture_rect_region(sheet, Rect2(mid - to / 2.0, to), from)
