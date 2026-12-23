class_name TitleScene
extends Node3D
## The scenery behind the title screen: the Dormitory's subway station, seen from the platform. A train
## that will never leave, the lights failing, something stepping out of it, and Red.
## The track runs away from the camera (-Z), the train on the left; the menu stands over that side.

const PLATFORM_X := -1.0  ## the platform's edge
const WALL_X := 4.4
const DEEP := -19.0
const HIGH := 3.9

var _red: Hero3D
var _zombie: Node3D
var _hound: Node3D
var _far: Node3D
var _cam: Camera3D
var _tubes: Array[OmniLight3D] = []
var _tube_glow: Array[MeshInstance3D] = []
var _tail: OmniLight3D
var _t := 0.0
var _dark := 0.0  ## seconds left without the failing lamp
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	var white := Image.create(4, 4, false, Image.FORMAT_R8)  # everything here can be seen
	white.fill(Color.WHITE)
	Bake.set_sight(ImageTexture.create_from_image(white), Vector2(400, 400))
	Bake.set_eye(Vector2(0, 999))
	position = Vector3(200, 0, 200)  # the shader looks that map up by position: stay inside it
	_air()
	_station()
	_train()
	_who()
	_cam = Camera3D.new()
	_cam.fov = 48
	_cam.far = 60
	add_child(_cam)
	_cam.make_current()
	_process(0.0)


func _air() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(.004, .005, .008)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.5, .6, .8)
	env.ambient_light_energy = .05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.2
	env.glow_enabled = true
	env.glow_intensity = .5
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(.02, .03, .045)
	env.fog_density = .045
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


func _station() -> void:
	var g := Bake.new()  # floors and walls: they show the shadows
	g.ground = true
	var b := Bake.new()
	for z in range(int(DEEP), 7):
		for x in 6:  # the platform's plates
			var x0 := PLATFORM_X + .35 + x * .9
			g.quad(x0 + .015, z + .015, minf(x0 + .885, WALL_X), z + .985, .55 - _rng.randf() * .012, Color(.23, .25, .29).lightened(_rng.randf() * .08).darkened(.25 if _rng.randf() < .08 else 0.0))
		g.quad(PLATFORM_X, z, WALL_X, z + 1, .52, Color(.03, .03, .035))
		g.quad(PLATFORM_X, z, PLATFORM_X + .16, z + 1, .56, Color(.30, .32, .35))
		g.quad(PLATFORM_X + .18, z, PLATFORM_X + .34, z + 1, .562, Color(.72, .55, .14) if _rng.randf() < .85 else Color(.35, .28, .12))
		g.quad(-6.4, z, PLATFORM_X, z + 1, -.35, Color(.06, .06, .065))
		for y in 5:  # tiled wall on the right
			for k in 2:
				if _rng.randf() < .05:
					continue  # fallen
				g.box(Vector3(.05, .56, .47), Color(.33, .38, .40).darkened(_rng.randf() * .14 + (.45 if y == 1 else 0.0)), Vector3(WALL_X, .87 + y * .6, z + .25 + k * .5))
	g.box(Vector3(.3, 6, 30), Color(.09, .10, .115), Vector3(WALL_X + .17, 2, DEEP + 13))
	g.box(Vector3(.3, 6, 30), Color(.085, .09, .10), Vector3(-6.4, 2, DEEP + 13))
	g.box(Vector3(.1, 1.0, 27), Color(.13, .14, .16), Vector3(PLATFORM_X - .05, .05, DEEP + 13))
	g.box(Vector3(11.5, .2, 30), Color(.075, .08, .095), Vector3(-1, HIGH + .1, DEEP + 13))
	g.box(Vector3(6.0, 5, .3), Color(.12, .135, .15), Vector3(2.2, 2.5, DEEP))  # the platform's end
	g.box(Vector3(6.0, 1.6, .3), Color(.12, .135, .15), Vector3(-3.6, 3.4, DEEP))  # over the tunnel
	g.node(self)
	for z in range(int(DEEP) * 2, 12):  # the track
		b.box(Vector3(2.5, .1, .24), Color(.20, .145, .10).darkened(_rng.randf() * .3), Vector3(-3.0, -.31, z * .5))
	for x in [-3.75, -2.25]:
		b.box(Vector3(.09, .14, 27), Color(.5, .52, .56), Vector3(x, -.2, DEEP + 13))
	for i in 3:  # pillars
		var z := -14.0 + i * 5.2
		b.box(Vector3(.42, 3.4, .42), Color(.24, .27, .31), Vector3(3.1, 2.25, z))
		b.box(Vector3(.5, .3, .5), Color(.62, .46, .12), Vector3(3.1, 1.05, z))
		b.box(Vector3(.5, .12, .5), Color(.14, .15, .17), Vector3(3.1, .6, z))
	for z in [-8.2, -3.1]:  # benches
		b.box(Vector3(.5, .08, 1.9), Color(.42, .26, .14), Vector3(4.0, .98, z))
		b.box(Vector3(.07, .5, 1.9), Color(.42, .26, .14), Vector3(4.27, 1.3, z))
		for k in [-.75, .75]:
			b.box(Vector3(.4, .42, .08), Color(.13, .14, .16), Vector3(4.0, .75, z + k))
	b.limb(Vector3(4.25, 3.45, DEEP), Vector3(4.25, 3.45, 6), .08, .08, Color(.40, .22, .12), 6)
	b.limb(Vector3(4.05, 3.65, DEEP), Vector3(4.05, 3.65, 6), .05, .05, Color(.25, .28, .32), 6)
	for q in [[1.4, -4.4, .62], [2.2, -9.0, .9], [.1, -7.0, .5], [2.5, -.6, .45]]:  # what happened here
		for k in 4:
			b.cyl(q[2] * _rng.randf_range(.3, .75), q[2] * .4, .008, Color(.20, .015, .015), Vector3(q[0] + _rng.randf_range(-.5, .5) * q[2], .566, q[1] + _rng.randf_range(-.5, .5) * q[2]), Vector3(0, _rng.randf() * 90, 0), 9)
	for i in 26:
		b.box(Vector3(.07, .05, .1) * _rng.randf_range(.6, 2.0), Color(.24, .26, .29), Vector3(_rng.randf_range(-.6, 4.0), .58, _rng.randf_range(-16, 2)), Vector3(0, _rng.randf() * 180, 0))
	b.box(Vector3(1.9, .5, .1), Color(.05, .09, .16), Vector3(1.2, 3.35, -8.0))  # the station's name, hanging
	for x in [.5, 1.9]:
		b.box(Vector3(.04, .35, .04), Color(.3, .32, .35), Vector3(x, 3.75, -8.0))
	b.node(self)
	var name_sign := Label3D.new()
	name_sign.text = "DORMITORY"
	name_sign.font_size = 64
	name_sign.pixel_size = .0042
	name_sign.outline_size = 0
	name_sign.modulate = Color(.75, .88, 1)
	name_sign.position = Vector3(1.2, 3.35, -7.94)
	add_child(name_sign)
	for z in [-1.5, -8.6, -14.8]:  # ceiling tubes
		var q := Bake.new()
		q.box(Vector3(.14, .06, 1.5), Color(.85, .95, 1), Vector3.ZERO, Vector3.ZERO, true)
		_tube_glow.append(q.node(self, Vector3(1.6, HIGH - .06, z)))
		_tubes.append(_omni(Vector3(1.6, HIGH - .5, z), Color(.66, .82, 1), 1.0, 6.5))
	_omni(Vector3(4.0, 3.0, -17.5), Color(1, .12, .08), 2.2, 6.0)
	var e := Bake.new()
	e.box(Vector3(.3, .14, .08), Color(1, .2, .12), Vector3(3.2, 3.2, DEEP + .2), Vector3.ZERO, true)
	e.node(self)


func _train() -> void:
	var b := Bake.new()
	var steel := Color(.34, .38, .45)
	var front := -.9  # the end of the train nearest to us
	var side := -1.55  # its wall along the platform
	for car in 2:
		var z1 := front - car * 9.6
		var z0 := z1 - 9.2
		var mid := (z0 + z1) / 2.0
		b.box(Vector3(.12, .85, 9.2), steel, Vector3(side, .85, mid))
		b.box(Vector3(.14, .16, 9.2), Color(.72, .50, .13), Vector3(side + .01, 1.12, mid))
		b.box(Vector3(.12, .55, 9.2), steel, Vector3(side, 2.75, mid))
		b.box(Vector3(2.9, .16, 9.2), steel.darkened(.25), Vector3(-3.0, 3.08, mid))
		b.box(Vector3(2.3, .16, 8.9), steel.darkened(.4), Vector3(-3.0, 3.22, mid))
		b.box(Vector3(2.8, .1, 9.2), Color(.13, .13, .15), Vector3(-3.0, .5, mid))
		b.box(Vector3(.1, 2.3, 9.2), Color(.30, .29, .27), Vector3(-4.4, 1.7, mid))
		b.box(Vector3(2.4, .45, 8.6), Color(.05, .05, .06), Vector3(-3.0, .2, mid))
		for k in 4:
			for x in [-3.75, -2.25]:
				b.cyl(.27, .27, .12, Color(.2, .21, .23), Vector3(x, .0, z0 + 1.0 + k * 1.1 + (3.9 if k > 1 else 0.0)), Vector3(0, 0, 90), 10)
		for k in 7:  # posts between the windows and the doors
			b.box(Vector3(.13, 1.3, .26), steel.lightened(.05), Vector3(side, 1.85, z0 + .13 + k * (9.2 - .26) / 6.0))
		b.box(Vector3(.45, .1, 7.6), Color(.45, .14, .12), Vector3(-4.05, 1.0, mid))  # seats
		b.box(Vector3(.1, .5, 7.6), Color(.45, .14, .12), Vector3(-4.28, 1.3, mid))
		for z in [z0 + .06, z1 - .06]:
			b.box(Vector3(2.9, .8, .12), steel, Vector3(-3.0, .9, z))
			b.box(Vector3(2.9, .4, .12), steel, Vector3(-3.0, 2.85, z))
			for x in [-4.35, -3.4, -2.6, -1.65]:
				b.box(Vector3(.2, 1.4, .12), steel, Vector3(x, 1.95, z))
	# the open doorway he comes out of: its two leaves pushed aside
	for q in [[-3.05, .30], [-4.85, .30]]:
		b.box(Vector3(.06, 2.3, .72), steel.darkened(.3), Vector3(side + .1, 1.62, q[0]))
		b.box(Vector3(.07, .8, .4), Color(.05, .07, .09), Vector3(side + .1, 2.0, q[0]))
	b.box(Vector3(.2, .3, .04), Color(1, .22, .14), Vector3(-4.0, 1.05, front + .02), Vector3.ZERO, true)
	b.box(Vector3(.2, .3, .04), Color(1, .22, .14), Vector3(-2.0, 1.05, front + .02), Vector3.ZERO, true)
	for z in [-8.0, -3.4]:
		b.box(Vector3(.3, .04, 2.2), Color(1, .74, .42), Vector3(-3.0, 2.98, z), Vector3.ZERO, true)
	b.node(self)
	_omni(Vector3(-3.0, 2.5, -4.4), Color(1, .66, .34), 2.4, 5.0)
	_omni(Vector3(-3.0, 2.4, -8.0), Color(1, .66, .34), 1.4, 3.8)
	_tail = _omni(Vector3(-3.0, 1.1, front + .6), Color(1, .14, .08), 1.2, 3.0)


func _who() -> void:
	_red = Hero3D.new()
	_red.pose_for_picture("red", 1, -2.02)
	add_child(_red)
	_red.settle()
	_red.position = Vector3(2.35, .56, -1.0)
	var beam := SpotLight3D.new()
	beam.light_color = Color(1, .95, .82)
	beam.light_energy = 9.0
	beam.spot_range = 13.0
	beam.spot_angle = 24.0
	beam.spot_angle_attenuation = .6
	beam.shadow_enabled = true
	beam.shadow_bias = .05
	add_child(beam)
	beam.position = Vector3(1.75, 1.45, -1.3)
	beam.look_at_from_position(global_position + beam.position, global_position + Vector3(-1.2, 1.3, -4.0))
	for m: MeshInstance3D in _red.find_children("*", "MeshInstance3D", true, false):  # never in his own light
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_omni(Vector3(3.2, 2.7, .9), Color(.62, .78, 1), 1.5, 3.6)
	_zombie = _monster("zombie", Vector3(-.75, .56, -3.95), 1.0)
	_hound = _monster("dog", Vector3(.95, .56, -9.6), -.15)
	_far = _monster("zombie", Vector3(2.0, .56, -13.6), -.1)


func _monster(kind: String, at: Vector3, yaw: float) -> Node3D:
	var m := Models.make(kind)
	for part in (Models.POSES.get(kind, {}) as Dictionary).get("rest", {}):
		(m.find_child(part, true, false) as Node3D).rotation = Models.POSES[kind]["rest"][part]
	m.position = at
	m.rotation.y = yaw
	add_child(m)
	return m


func _process(delta: float) -> void:
	_t += delta
	# a slow drift, as if someone were standing there
	_cam.position = Vector3(.75 + sin(_t * .13) * .22, 2.0 + sin(_t * .21) * .05, 4.4)
	_cam.look_at(global_position + Vector3(-1.75 + sin(_t * .09) * .1, 1.45, -6.0))
	_sway(_zombie, 1.3, .06)
	_sway(_far, .9, .08)
	(_hound.find_child("head", true, false) as Node3D).rotation.y = sin(_t * .7) * .35
	var top := _red.find_child("top", true, false) as Node3D
	top.scale.y = 1.0 + sin(_t * 1.6) * .008
	# the second tube is dying
	_dark -= delta
	if _dark < -.05 and randf() < delta * .9:
		_dark = randf_range(.04, .5)
	for i in _tubes.size():
		var on := 1.0 if i != 1 or _dark <= 0.0 else .06
		_tubes[i].light_energy = 1.0 * on
		_tube_glow[i].visible = on > .5
	_tail.light_energy = 1.0 + .35 * sin(_t * 2.4)


func _sway(m: Node3D, speed: float, by: float) -> void:
	var top := m.find_child("top", true, false) as Node3D
	top.rotation.z = sin(_t * speed) * by
	(m.find_child("head", true, false) as Node3D).rotation.z = sin(_t * speed * .7 + 1.0) * by * 2.0
