class_name RideScene
extends Node3D
## The subway ride: the inside of the carriage, seen from the side. The team stands there, the tunnel rushes past
## the windows, the handles swing and the lights fail now and then.

const SPEED := 21.0  ## of the tunnel, per second
const SPAN := 5.0  ## between two lamps of the tunnel
const BACK := -1.35  ## the wall with the windows
const HIGH := 2.55
## what each survivor holds (Models.tool)
const HOLDS := {"red": 1, "green": 4, "white": 14, "purple": 15, "gold": 21}
const PLACES := [Vector3(-1.15, 0, .15), Vector3(1.25, 0, -.05), Vector3(-2.45, 0, -.3), Vector3(2.5, 0, -.3)]

var to_name := ""
var team: Array = []  ## who rides, by character
var _t := 0.0
var _dark := 0.0
var _cam: Camera3D
var _tunnel: Node3D
var _rush: OmniLight3D
var _tubes: Array[OmniLight3D] = []
var _glow: MeshInstance3D
var _handles: Array[Node3D] = []
var _heroes: Array[Hero3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 11
	var white := Image.create(4, 4, false, Image.FORMAT_R8)  # everything here can be seen
	white.fill(Color.WHITE)
	Bake.set_sight(ImageTexture.create_from_image(white), Vector2(400, 400))
	Bake.set_shade(null, false)
	Bake.set_lit(0.0)
	position = Vector3(200, 0, 200)  # inside that map
	_air()
	_carriage()
	_dig_tunnel()
	for i in mini(team.size(), PLACES.size()):
		var h := Hero3D.new()
		var at: Vector3 = PLACES[i] if team.size() > 1 else Vector3(-1.05, 0, .1)
		h.pose_for_picture(team[i], HOLDS.get(team[i], 1), -.45 * signf(at.x))
		h.position = at
		add_child(h)
		h.settle()
		_heroes.append(h)
	_cam = Camera3D.new()
	_cam.fov = 38
	_cam.far = 40
	add_child(_cam)
	_cam.make_current()
	_process(0.0)


func _air() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(.004, .005, .007)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.5, .6, .8)
	env.ambient_light_energy = .12
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.2
	env.glow_enabled = true
	env.glow_intensity = .5
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _omni(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	return l


func _carriage() -> void:
	var g := Bake.new()
	g.ground = true
	for x in range(-6, 6):
		for z in range(-2, 4):
			g.quad(x * .9 + .01, z * .7 + .05, x * .9 + .89, z * .7 + .74, 0, Color(.17, .175, .19).darkened(_rng.randf() * .22))
	g.quad(-6, -1.4, 6, 3, -.02, Color(.03, .03, .035))
	g.node(self)
	var b := Bake.new()
	var wall := Color(.44, .42, .36)
	var steel := Color(.62, .65, .69)
	var seat := Color(.50, .13, .11)
	for s in [-1.0, 1.0]:  # either side of the doors
		var mid: float = s * 3.3
		b.box(Vector3(4.6, .95, .1), wall, Vector3(mid, .47, BACK))
		b.box(Vector3(4.6, .55, .1), wall, Vector3(mid, 2.27, BACK))
		b.box(Vector3(4.6, .07, .13), Color(.72, .50, .13), Vector3(mid, .98, BACK))
		for x in [.12, 2.22, 4.32]:  # posts between the windows, rounded corners
			b.box(Vector3(.2, 1.1, .1), wall, Vector3(s * (1.0 + x), 1.5, BACK))
		for x in [1.17, 3.27]:
			var c: float = s * (1.0 + x)
			for y in [1.02, 1.98]:
				b.box(Vector3(1.9, .05, .13), steel.darkened(.35), Vector3(c, y, BACK))
			b.box(Vector3(1.9, .025, .06), steel.darkened(.35), Vector3(c, 1.78, BACK))
			b.box(Vector3(1.5, .34, .03), [Color(.16, .34, .36), Color(.44, .36, .20), Color(.40, .16, .12), Color(.24, .26, .36)][_rng.randi() % 4], Vector3(c, 2.25, BACK + .07))  # adverts
			b.box(Vector3(.7, .06, .02), Color(.8, .78, .7), Vector3(c - .2, 2.31, BACK + .09))
			b.box(Vector3(.9, .03, .02), Color(.7, .68, .6), Vector3(c - .1, 2.21, BACK + .09))
		b.box(Vector3(3.7, .1, .5), seat, Vector3(s * 3.2, .46, BACK + .34))  # the long seat
		b.box(Vector3(3.7, .44, .09), seat, Vector3(s * 3.2, .74, BACK + .12), Vector3(-8, 0, 0))
		for k in 6:
			b.box(Vector3(.02, .012, .5), seat.darkened(.5), Vector3(s * (1.6 + k * .62), .516, BACK + .34))
		b.box(Vector3(3.6, .36, .3), Color(.16, .165, .18), Vector3(s * 3.2, .22, BACK + .22))
		b.limb(Vector3(s * 1.32, 0, BACK + .62), Vector3(s * 1.32, HIGH, BACK + .62), .026, .026, steel, 8)  # poles
		b.limb(Vector3(s * 1.32, .8, BACK + .62), Vector3(s * 1.32, .8, BACK + .1), .02, .02, steel, 6)
		b.limb(Vector3(s * 3.75, 0, .75), Vector3(s * 3.75, HIGH, .75), .026, .026, steel, 8)
		# one leaf of the doors, its window
		var leaf := Color(.42, .45, .50)
		b.box(Vector3(.9, 1.0, .07), leaf, Vector3(s * .47, .5, BACK - .02))
		b.box(Vector3(.9, .3, .07), leaf, Vector3(s * .47, 1.95, BACK - .02))
		for x in [.09, .85]:
			b.box(Vector3(.14, .9, .07), leaf, Vector3(s * x, 1.4, BACK - .02))
		b.box(Vector3(.03, 2.1, .09), Color(.05, .05, .06), Vector3(s * .012, 1.05, BACK - .02))
		b.box(Vector3(.12, 2.15, .16), steel.darkened(.25), Vector3(s * .97, 1.07, BACK))
	b.box(Vector3(2.06, .42, .14), wall, Vector3(0, 2.34, BACK))
	b.box(Vector3(12, .1, 4.6), Color(.30, .31, .32), Vector3(0, HIGH + .05, .6))
	b.box(Vector3(1.5, .3, .06), Color(.03, .035, .04), Vector3(0, 2.31, BACK + .1))  # what the next stop is
	for z in [-.35, .75]:
		b.limb(Vector3(-6, 2.46, z), Vector3(6, 2.46, z), .022, .022, steel, 6)
	b.box(Vector3(.5, .012, .36), Color(.22, .02, .02), Vector3(2.2, .006, .55), Vector3(0, 25, 0))  # it has seen worse rides
	b.box(Vector3(.3, .012, .16), Color(.22, .02, .02), Vector3(1.75, .006, .72), Vector3(0, -15, 0))
	for i in 5:
		b.box(Vector3(.045, .2 - i % 3 * .04, .01), Color(.30, .03, .02), Vector3(3.9 + i * .06, 1.66 - absf(i - 2) * .03, BACK + .01), Vector3(0, 0, 14 - i * 6))
	b.box(Vector3(.22, .16, .01), Color(.30, .03, .02), Vector3(4.0, 1.5, BACK + .01))
	b.node(self)
	var tubes := Bake.new()
	for x in [-3.4, 0.0, 3.4]:
		tubes.box(Vector3(1.7, .05, .16), Color(.9, .97, 1), Vector3(x, HIGH - .02, .2), Vector3.ZERO, true)
		_tubes.append(_omni(Vector3(x, 2.1, .7), Color(.78, .88, 1), 1.0, 4.4))
	_glow = tubes.node(self)
	var next := Label3D.new()
	next.text = "NEXT STOP  %s" % to_name.to_upper()
	next.font_size = 48
	next.outline_size = 0
	next.pixel_size = minf(.0028, 1.36 / (next.text.length() * 31.0))
	next.modulate = Color(1, .62, .15)
	next.position = Vector3(0, 2.31, BACK + .14)
	add_child(next)
	for i in 12:  # what one holds on to
		var h := Node3D.new()
		h.position = Vector3(-4.7 + i / 2 * 1.85 + (i % 2) * .5, 2.46, .75 if i % 2 else -.35)
		var q := Bake.new()
		q.box(Vector3(.035, .44, .012), Color(.30, .24, .16), Vector3(0, -.22, 0))
		for k in 6:
			var a := k * TAU / 6
			q.box(Vector3(.085, .022, .022), Color(.86, .83, .74), Vector3(sin(a) * .07, -.51 + cos(a) * .07, 0), Vector3(0, 0, -rad_to_deg(a)))
		q.node(h)
		add_child(h)
		_handles.append(h)


## a stretch of tunnel that comes back every SPAN
func _dig_tunnel() -> void:
	_tunnel = Node3D.new()
	add_child(_tunnel)
	var b := Bake.new()
	var e := Bake.new()
	for k in range(-3, 4):
		var x := k * SPAN
		b.box(Vector3(SPAN, 4, .1), Color(.13, .12, .115), Vector3(x, 1.2, -3.0))
		b.box(Vector3(.45, 4, .3), Color(.20, .19, .18), Vector3(x + 1.6, 1.2, -2.85))  # ribs
		b.box(Vector3(.12, 4, .2), Color(.10, .095, .09), Vector3(x - .9, 1.2, -2.9))
		b.box(Vector3(SPAN, .07, .07), Color(.38, .20, .11), Vector3(x, 1.18, -2.6))  # pipes
		b.box(Vector3(SPAN, .05, .05), Color(.22, .25, .30), Vector3(x, 1.32, -2.6))
		b.box(Vector3(.5, .34, .05), Color(.45, .42, .30), Vector3(x + .3, 1.62, -2.9))
		e.box(Vector3(1.1, .09, .06), Color(1, .80, .48), Vector3(x, 1.80, -2.66), Vector3.ZERO, true)
	b.node(_tunnel)
	e.node(_tunnel)
	_rush = _omni(Vector3(0, 1.75, -2.1), Color(1, .72, .40), 3.0, 4.2)


func _process(delta: float) -> void:
	_t += delta
	var gone := fposmod(_t * SPEED, SPAN)
	_tunnel.position.x = -gone
	# the light of one lamp crosses the carriage, over and over
	_rush.position.x = SPAN / 2 - gone
	_rush.light_energy = 5.5 * (1.0 - absf(_rush.position.x) / SPAN)
	_cam.position = Vector3(sin(_t * 1.1) * .05, 1.42 + sin(_t * 17.0) * .006 + sin(_t * 5.3) * .012, 5.0)
	_cam.rotation = Vector3(-.05, 0, sin(_t * 2.6) * .008)
	for i in _handles.size():
		_handles[i].rotation.z = sin(_t * 5.0 + i * .5) * .16 + sin(_t * 11.0 + i) * .04
	for h in _heroes:
		h._animate(delta, false, 0.0, false, false)
		h.rotation.z = sin(_t * 2.6 + h.position.x) * .012
	_dark -= delta
	if _dark < -.35 and randf() < delta * 1.6:
		_dark = randf_range(.05, .16)
	var on := .12 if _dark > 0.0 else 1.0
	_glow.visible = on > .5
	for l in _tubes:
		l.light_energy = .62 * on
