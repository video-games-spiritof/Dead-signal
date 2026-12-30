class_name Props3D
extends RefCounted
## Every piece of furniture and decor (World's Prop nodes), added to the area's big meshes.
## `p` is the middle of its solid part on the floor, `s` the size of that part in tiles.

const IRON := Color(.30, .33, .36)
const WOOD := Color(.36, .23, .13)
const BLOOD := Color(.36, .03, .03)
const POOL := Color(.25, .012, .014)  ## a lot of it
const FINISH: Array[Color] = [Color(.22, .34, .42), Color(.36, .23, .13), Color(.38, .22, .13)]  ## Prop.variant of lockers, drawers and desks: steel, wood, rust


static var _rng := RandomNumberGenerator.new()


static func r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


static func _worktop(b: Bake, p: Vector3, w: float) -> void:
	b.box(Vector3(w - .02, .85, .75), Color(.46, .48, .52), p + Vector3(0, .42, 0))
	b.box(Vector3(w, .07, .85), Color(.62, .64, .67), p + Vector3(0, .88, 0))
	b.box(Vector3(w - .04, .08, .7), Color(.12, .12, .14), p + Vector3(0, .04, .06))
	var doors := maxi(1, roundi(w))
	for k in doors:
		var x := (k + .5) * w / doors - w / 2
		b.box(Vector3(w / doors - .08, .62, .03), Color(.53, .55, .59), p + Vector3(x, .46, .38))
		b.box(Vector3(.2, .03, .04), Color(.25, .26, .29), p + Vector3(x, .70, .41))


## a long table and its two benches, meals left where they were
static func _mess_table(b: Bake, p: Vector3, w: float, laid: bool = true) -> void:
	var top := Color(.44, .46, .49)
	b.box(Vector3(w, .07, .78), top, p + Vector3(0, .72, 0))
	b.box(Vector3(w + .03, .035, .81), Color(.62, .30, .10), p + Vector3(0, .70, 0))
	for x in [-w * .34, w * .34]:
		b.box(Vector3(.1, .68, .5), IRON.darkened(.25), p + Vector3(x, .34, 0))
		b.box(Vector3(.12, .06, 1.5), IRON.darkened(.35), p + Vector3(x, .05, 0))
	for z in [-.62, .62]:
		b.box(Vector3(w - .1, .06, .3), Color(.36, .22, .13), p + Vector3(0, .42, z))
		for x in [-w * .34, w * .34]:
			b.box(Vector3(.08, .38, .22), IRON.darkened(.3), p + Vector3(x, .2, z))
	if not laid:
		return
	for k in 4:  # a place on either side
		for z in [-.2, .2]:
			if _rng.randf() < .55:
				continue
			var at := p + Vector3(-w / 2 + (k + .5) * w / 4, .77, z)
			b.box(Vector3(.46, .025, .3), Color(.50, .24, .12) if _rng.randf() < .5 else Color(.26, .36, .34), at, Vector3(0, r(-7, 7), 0))
			b.cyl(.1, .07, .04, Color(.74, .73, .68), at + Vector3(-.06, .03, 0), Vector3.ZERO, 8)
			if _rng.randf() < .6:
				b.cyl(.045, .04, .12, Color(.70, .68, .62), at + Vector3(.16, .07, -.06), Vector3(90, r(0, 180), 0) if _rng.randf() < .3 else Vector3.ZERO, 6)
	if _rng.randf() < .35:
		b.box(Vector3(.5, .012, .3), BLOOD, p + Vector3(r(-w * .35, w * .35), .762, 0), Vector3(0, r(-40, 40), 0))


## the counter where the meals were served: trays to slide along, dishes kept warm behind a glass
static func _serving(b: Bake, p: Vector3, w: float) -> void:
	_worktop(b, p, w)
	b.box(Vector3(w, .05, .02), Color(.62, .30, .10), p + Vector3(0, .80, .435))
	for z in [.50, .60]:  # the rail for the trays
		b.box(Vector3(w - .1, .03, .04), Color(.68, .70, .73), p + Vector3(0, .80, z))
	for k in 5:
		var x := -w / 2 + 1.9 + k * .92
		b.box(Vector3(.8, .03, .5), Color(.14, .14, .16), p + Vector3(x, .925, -.08))
		b.box(Vector3(.7, .03, .4), [Color(.55, .30, .12), Color(.30, .36, .14), Color(.66, .52, .22), Color(.42, .12, .08), Color(.60, .57, .48)][k], p + Vector3(x, .94, -.08))
		if k % 2 == 0:
			b.box(Vector3(.04, .03, .4), Color(.7, .72, .75), p + Vector3(x + .15, 1.02, .02), Vector3(25, 20, 0))
	var glass := p + Vector3(-w / 2 + 3.74, 1.32, .18)
	b.box(Vector3(4.7, .04, .34), Color(.36, .46, .50), glass, Vector3(24, 0, 0))
	for x in [-2.33, 0.0, 2.33]:
		b.box(Vector3(.05, .42, .05), Color(.68, .70, .73), glass + Vector3(x, -.2, 0))
	b.box(Vector3(4.6, .03, .05), Color(1, .72, .36), glass + Vector3(0, -.05, -.1), Vector3.ZERO, true)  # what keeps them warm
	for k in 7:  # clean trays, piled up at the start
		b.box(Vector3(.62, .03, .42), Color(.50, .24, .12) if k % 3 else Color(.26, .36, .34), p + Vector3(-w / 2 + .5 + r(-.02, .02), .94 + k * .035, r(-.02, .02)))
	b.box(Vector3(.4, .26, .34), Color(.20, .21, .24), p + Vector3(w / 2 - .42, 1.05, 0))  # the till
	b.box(Vector3(.3, .14, .02), Color(.3, .9, .5), p + Vector3(w / 2 - .42, 1.22, .18), Vector3(-20, 0, 0), true)


## `b`: what stands and casts shadows; `floor_b`: what lies flat on the floor or against a wall
static func add(b: Bake, floor_b: Bake, prop: Prop) -> void:
	var p := Vector3(prop.position.x / 16.0, 0, prop.position.y / 16.0)
	if prop.face != 0.0 and prop.what != "corpse":
		_at(b, p, func(q: Bake) -> void: _build(q, floor_b, prop, Vector3.ZERO), prop.face)
	else:
		_build(b, floor_b, prop, p)


static func _build(b: Bake, floor_b: Bake, prop: Prop, p: Vector3) -> void:
	var s := prop.size / 16.0
	_rng.seed = hash(prop.position)
	match prop.what:
		"bunk":
			_bed(b, p, -1.0 if prop.turned else 1.0, prop.size.y > 20.0)
		"locker":
			_locker(b, p, FINISH[prop.variant])
		"drawers":
			_drawers(b, p, .95, 3, 1.05, FINISH[prop.variant])
			if _rng.randf() < .6:  # something left on top
				b.box(Vector3(.3, .05, .22), Color(.68, .66, .58), p + Vector3(r(-.2, .2), 1.12, r(-.05, .05)), Vector3(0, r(-30, 30), 0))
		"desk", "computer_desk":
			var c: Color = FINISH[prop.variant]
			var made := Bake.WOOD if prop.variant == 1 else (Bake.STEEL if prop.variant == 2 else Bake.PAINT)
			b.stuff = made
			b.box(Vector3(1.74, .06, .76), c.lightened(.16), p + Vector3(0, .80, 0))
			b.box(Vector3(1.68, .04, .70), c.darkened(.2), p + Vector3(0, .755, 0))
			b.box(Vector3(1.5, .5, .04), c.darkened(.3), p + Vector3(0, .5, -.26))
			_drawers(b, p + Vector3(-.55, 0, 0), .5, 3, .74, c)
			_drawers(b, p + Vector3(.55, 0, 0), .5, 2, .74, c)
			b.stuff = Bake.RUBBER
			b.box(Vector3(.62, .008, .42), Color(.07, .10, .08), p + Vector3(-.02, .834, .08))  # its blotter
			match _rng.randi() % 3 if prop.what == "desk" else 0:
				0:  # a dead screen
					var turn := Vector3(-6, r(-15, 15), 0)
					b.box(Vector3(.50, .38, .07), Color(.10, .11, .13), p + Vector3(.1, 1.10, -.12), turn)
					b.box(Vector3(.40, .30, .10), Color(.09, .10, .115), p + Vector3(.1, 1.09, -.17), turn)
					b.stuff = Bake.GLAZE
					b.box(Vector3(.42, .29, .01), Color(.025, .035, .04), p + Vector3(.1, 1.11, -.082), turn)
					b.stuff = Bake.RUBBER
					b.cyl(.04, .11, .12, Color(.10, .11, .13), p + Vector3(.1, .88, -.14), Vector3.ZERO, 7)
					b.box(Vector3(.42, .025, .14), Color(.16, .165, .17), p + Vector3(.08, .85, .14), turn * Vector3(0, 1, 0))
					for i in 3:
						b.box(Vector3(.38, .01, .028), Color(.30, .30, .29), p + Vector3(.08, .866, .10 + i * .038), turn * Vector3(0, 1, 0))
				1:
					b.stuff = Bake.CLOTH
					for i in 5:
						b.box(Vector3(.23, .008, .31), Color(.66, .64, .55).darkened(r(0, .2)), p + Vector3(r(-.6, .5), .842 + i * .007, r(-.12, .12)), Vector3(0, r(-50, 50), 0))
					b.stuff = Bake.GLAZE
					b.cyl(.045, .04, .11, Color(.55, .52, .44), p + Vector3(.55, .89, -.1), Vector3.ZERO, 8)
					b.cyl(.036, .036, .006, Color(.06, .035, .02), p + Vector3(.55, .94, -.1), Vector3.ZERO, 8)
				2:  # a lamp
					b.stuff = Bake.STEEL
					b.cyl(.1, .12, .04, IRON, p + Vector3(-.5, .86, -.1), Vector3.ZERO, 8)
					b.limb(p + Vector3(-.5, .86, -.1), p + Vector3(-.58, 1.12, -.1), .014, .014, IRON.lightened(.2), 5)
					b.limb(p + Vector3(-.58, 1.12, -.1), p + Vector3(-.32, 1.28, -.06), .014, .014, IRON.lightened(.2), 5)
					b.stuff = Bake.PAINT
					b.cyl(.045, .13, .13, Color(.10, .26, .18), p + Vector3(-.28, 1.24, -.04), Vector3(0, 0, 25), 9)
			b.stuff = -1
		"table", "long_table":
			var w := maxf(s.x, 1.3)
			var top := Color(.40, .42, .45)
			b.stuff = Bake.STEEL
			b.box(Vector3(w, .05, .85), top, p + Vector3(0, .735, 0))
			b.box(Vector3(w - .08, .07, .77), top.darkened(.45), p + Vector3(0, .68, 0))
			for x in [-w / 2 + .1, w / 2 - .1]:
				for z in [-.32, .32]:
					b.limb(p + Vector3(x, 0, z), p + Vector3(x, .68, z), .030, .036, IRON.darkened(.2), 6)
					b.cyl(.045, .05, .03, Color(.05, .05, .055), p + Vector3(x, .015, z), Vector3.ZERO, 6)
				b.limb(p + Vector3(x, .22, -.32), p + Vector3(x, .22, .32), .02, .02, IRON.darkened(.2), 5)
			b.limb(p + Vector3(-w / 2 + .1, .22, 0), p + Vector3(w / 2 - .1, .22, 0), .02, .02, IRON.darkened(.2), 5)
			for i in _rng.randi_range(2, 4):  # trays, cups, what's left of a meal
				var at := p + Vector3(r(-w / 2 + .25, w / 2 - .25), .765, r(-.24, .24))
				b.stuff = Bake.GLAZE
				match _rng.randi() % 3:
					0:
						var turn := Vector3(0, r(-30, 30), 0)
						b.box(Vector3(.40, .015, .28), Color(.34, .20, .11), at + Vector3(0, .008, 0), turn)
						b.cyl(.105, .075, .025, Color(.70, .68, .60), at + Vector3(-.06, .03, 0), Vector3.ZERO, 9)
						b.stuff = Bake.EARTH
						b.ball(.06, Color(.30, .19, .08), at + Vector3(-.06, .035, 0), Vector3(1, .4, .8), 6)
					1:
						b.cyl(.05, .042, .12, Color(.62, .60, .52), at + Vector3(0, .06, 0), Vector3.ZERO, 8)
					2:
						b.stuff = Bake.STEEL
						b.cyl(.045, .045, .13, Color(.38, .30, .20), at + Vector3(0, .05, 0), Vector3(90, r(0, 180), 0), 8)
			b.stuff = -1
		"mess_table":
			_mess_table(b, p, s.x)
		"serving":
			_serving(b, p, s.x)
		"fridge":
			var c := Color(.56, .59, .62)
			b.box(Vector3(s.x, 2.05, .8), c, p + Vector3(0, 1.03, 0))
			b.box(Vector3(s.x + .04, .1, .84), c.darkened(.45), p + Vector3(0, .05, 0))
			for x in [-1.0, 1.0]:
				b.box(Vector3(s.x / 2 - .06, 1.8, .05), c.lightened(.14), p + Vector3(x * s.x / 4, 1.07, .42))
				b.box(Vector3(.05, .6, .06), IRON, p + Vector3(x * .1, 1.15, .47))
			b.box(Vector3(.34, .1, .02), Color(.35, .9, 1.0), p + Vector3(-.5, 1.75, .45), Vector3.ZERO, true)
			b.box(Vector3(.3, .5, .012), BLOOD, p + Vector3(.45, .8, .452), Vector3(0, 0, 14))
		"sink":
			_worktop(b, p, s.x)
			b.box(Vector3(.95, .02, .5), Color(.16, .17, .19), p + Vector3(-.2, .92, .02))
			b.box(Vector3(.05, .42, .05), Color(.72, .75, .78), p + Vector3(-.2, 1.1, -.26))
			b.box(Vector3(.05, .05, .3), Color(.72, .75, .78), p + Vector3(-.2, 1.3, -.13))
			for i in 6:  # the washing-up nobody will do
				b.cyl(.17, .13, .035, Color(.72, .72, .68).darkened(r(0, .15)), p + Vector3(.68 + r(-.03, .03), .94 + i * .04, r(-.03, .03)), Vector3.ZERO, 9)
			b.box(Vector3(1.7, .74, .06), Color(.06, .08, .07), p + Vector3(0, 1.95, -.36))  # the day's menu
			for i in 4:
				b.box(Vector3([1.0, .8, 1.15, .6][i], .06, .02), [Color(1, .8, .4), Color(.8, .85, .8), Color(.8, .85, .8), Color(.95, .4, .3)][i], p + Vector3([-.2, -.3, -.12, -.4][i], 2.18 - i * .15, -.32), Vector3.ZERO, true)
		"stove":
			var c := Color(.22, .23, .26)
			b.box(Vector3(s.x - .02, .88, .8), c, p + Vector3(0, .44, 0))
			b.box(Vector3(s.x, .05, .82), Color(.50, .52, .56), p + Vector3(0, .90, 0))
			for x in [-.5, .5]:
				b.box(Vector3(.8, .46, .03), c.darkened(.4), p + Vector3(x, .38, .41))
				b.box(Vector3(.7, .04, .05), Color(.65, .67, .7), p + Vector3(x, .67, .43))
				b.box(Vector3(.6, .26, .012), Color(.9, .32, .08) if x > 0 else Color(.05, .05, .06), p + Vector3(x, .38, .43), Vector3.ZERO, x > 0)
				for z in [-.2, .18]:
					b.cyl(.17, .17, .03, Color(.07, .07, .08), p + Vector3(x, .94, z), Vector3.ZERO, 9)
			for i in 5:
				b.box(Vector3(.06, .06, .04), Color(.75, .25, .15), p + Vector3(-.6 + i * .3, .80, .42))
			b.cyl(.23, .21, .36, Color(.55, .57, .60), p + Vector3(-.5, 1.13, -.16), Vector3.ZERO, 10)
			b.cyl(.2, .2, .02, Color(.35, .12, .06), p + Vector3(-.5, 1.32, -.16), Vector3.ZERO, 10)
			b.cyl(.2, .17, .07, Color(.10, .10, .11), p + Vector3(.5, .99, .16), Vector3.ZERO, 10)
			b.box(Vector3(.05, .04, .4), Color(.10, .10, .11), p + Vector3(.62, 1.02, .46), Vector3(0, 22, 0))
			var hood := Color(.48, .50, .54)  # over it, against the wall
			b.box(Vector3(s.x, .12, .62), hood, p + Vector3(0, 1.82, -.1))
			b.box(Vector3(s.x * .7, .3, .42), hood.darkened(.15), p + Vector3(0, 2.02, -.2))
			b.box(Vector3(.5, .3, .3), hood.darkened(.3), p + Vector3(0, 2.3, -.26))
			for x in [-.45, .45]:
				b.box(Vector3(.3, .02, .14), Color(1, .85, .55), p + Vector3(x, 1.75, .06), Vector3.ZERO, true)
		"counter":
			b.box(Vector3(s.x + .02, .85, .75), Color(.46, .48, .52), p + Vector3(0, .42, 0))
			b.box(Vector3(s.x + .04, .07, .85), Color(.62, .64, .67), p + Vector3(0, .88, 0))
			b.box(Vector3(.03, .6, .02), Color(.25, .26, .29), p + Vector3(0, .42, .38))
			for x in [-.1, .1]:
				b.box(Vector3(.03, .14, .03), Color(.25, .26, .29), p + Vector3(x, .5, .39))
			match _rng.randi() % 4:
				0:
					b.cyl(.2, .17, .24, Color(.25, .26, .28), p + Vector3(0, 1.03, 0), Vector3.ZERO, 8)
				1:
					b.box(Vector3(.4, .05, .3), Color(.60, .15, .10), p + Vector3(0, .94, 0), Vector3(0, r(-20, 20), 0))
				2:
					b.box(Vector3(.05, .3, .05), Color(.7, .72, .75), p + Vector3(0, 1.05, -.2))
					b.box(Vector3(.05, .05, .25), Color(.7, .72, .75), p + Vector3(0, 1.2, -.1))
		"shelf":
			var w := maxf(s.x, .95)
			b.stuff = Bake.STEEL
			b.box(Vector3(w, 1.75, .03), IRON.darkened(.5), p + Vector3(0, .9, -.28))
			for x in [-w / 2 + .02, w / 2 - .02]:
				for z in [-.27, .27]:
					b.box(Vector3(.045, 1.84, .045), IRON, p + Vector3(x, .92, z))
				b.limb(p + Vector3(x, .15, -.27), p + Vector3(x, 1.6, .27), .012, .012, IRON.lightened(.05), 4)
			for i in 4:
				var y := .12 + i * .5
				b.stuff = Bake.STEEL
				b.box(Vector3(w, .025, .58), IRON.lightened(.04), p + Vector3(0, y, 0))
				b.box(Vector3(w, .055, .02), IRON.darkened(.1), p + Vector3(0, y - .01, .29))
				var x := -w / 2 + .16
				while x < w / 2 - .1:
					if _rng.randf() < (.80 if i < 3 else .35):
						var at := p + Vector3(x, y + .013, r(-.06, .08))
						var c: Color = [Color(.16, .34, .26), Color(.42, .17, .12), Color(.46, .42, .26), Color(.20, .26, .42), Color(.50, .50, .50)][_rng.randi() % 5]
						match _rng.randi() % 5:
							0:  # a carton
								b.stuff = Bake.CLOTH
								var h := r(.16, .30)
								b.box(Vector3(.20, h, r(.22, .36)), Color(.38, .28, .17).darkened(r(0, .25)), at + Vector3(0, h / 2, 0), Vector3(0, r(-12, 12), 0))
								b.box(Vector3(.04, h + .004, .37), Color(.50, .42, .28), at + Vector3(0, h / 2, 0))
							1:  # a jar
								b.stuff = Bake.GLAZE
								b.cyl(.065, .07, .20, c, at + Vector3(0, .10, .04), Vector3.ZERO, 8)
								b.stuff = Bake.STEEL
								b.cyl(.06, .06, .03, Color(.40, .40, .38), at + Vector3(0, .215, .04), Vector3.ZERO, 8)
							2:  # tins, one on the other
								b.stuff = Bake.PAINT
								for k in _rng.randi_range(1, 3):
									b.cyl(.06, .06, .10, c.lerp(Color(.5, .5, .5), k * .2), at + Vector3(r(-.01, .01), .052 + k * .104, .05), Vector3.ZERO, 8)
							3:  # files, books
								b.stuff = Bake.CLOTH
								for k in 3:
									b.box(Vector3(.05, r(.22, .30), .24), c.darkened(r(0, .4)), at + Vector3(-.06 + k * .058, .14, 0), Vector3(0, 0, r(-4, 4)))
							4:  # a bottle
								b.stuff = Bake.GLAZE
								b.cyl(.05, .05, .20, c.darkened(.2), at + Vector3(0, .10, .02), Vector3.ZERO, 8)
								b.cyl(.018, .045, .08, c.darkened(.2), at + Vector3(0, .24, .02), Vector3.ZERO, 7)
					x += r(.19, .26)
			b.stuff = -1
		"pew":
			b.stuff = Bake.WOOD
			for x in [-s.x / 2 + .06, s.x / 2 - .06]:
				b.box(Vector3(.08, .8, .6), Color(.155, .085, .055).darkened(.2), p + Vector3(x, .4, 0))
			b.box(Vector3(s.x, .08, .5), Color(.155, .085, .055), p + Vector3(0, .42, .05))
			b.box(Vector3(s.x, .5, .07), Color(.155, .085, .055), p + Vector3(0, .65, .28), Vector3(-6, 0, 0))
		"pillar":
			var k := s.x / 2 / .82
			b.cyl(.76 * k, .80 * k, 2.3, Color(.36, .37, .39), p + Vector3(0, 1.15, 0), Vector3.ZERO, 10)
			for i in 10:  # fluted
				var a := TAU * i / 10
				b.limb(p + Vector3(cos(a) * .77 * k, .3, sin(a) * .77 * k), p + Vector3(cos(a) * .74 * k, 2.15, sin(a) * .74 * k), .085 * k, .08 * k, Color(.40, .41, .43), 6)
			for q in [[1.04, .16, .08], [.95, .14, .22], [.90, .10, .33], [.88, .10, 2.12], [.97, .12, 2.22], [1.06, .16, 2.35]]:
				b.cyl(q[0] * k, q[0] * k, q[1], Color(.34, .35, .37), p + Vector3(0, q[2], 0), Vector3.ZERO, 10)
		"console":
			_console(b, p, s)
		"chair":
			var c := Color(.27, .12, .11)
			var turn := r(-35, 35) if prop.variant == 0 else 0.0
			_at(b, p, func(q: Bake) -> void:
				q.stuff = Bake.STEEL
				for i in 5:
					var d := Vector3(cos(TAU * i / 5), 0, sin(TAU * i / 5)) * .27
					q.limb(Vector3(0, .09, 0), d + Vector3(0, .055, 0), .03, .02, IRON.darkened(.3), 5)
					q.stuff = Bake.RUBBER
					q.ball(.035, Color(.03, .03, .035), d + Vector3(0, .035, 0), Vector3.ONE, 5)
					q.stuff = Bake.STEEL
				q.cyl(.035, .045, .26, IRON.lightened(.1), Vector3(0, .21, 0), Vector3.ZERO, 7)
				q.stuff = Bake.RUBBER
				q.box(Vector3(.54, .05, .50), c.darkened(.6), Vector3(0, .345, 0))
				q.ball(.30, c, Vector3(0, .39, 0), Vector3(.92, .26, .86), 9)
				q.ball(.30, c.lightened(.04), Vector3(0, .80, .24), Vector3(.86, 1.12, .24), 9)
				q.stuff = Bake.STEEL
				q.box(Vector3(.07, .42, .03), IRON.darkened(.2), Vector3(0, .56, .31), Vector3(-8, 0, 0))
				for x in [-.31, .31]:
					q.limb(Vector3(x * .8, .35, .04), Vector3(x, .56, .04), .016, .016, IRON, 5)
					q.stuff = Bake.RUBBER
					q.box(Vector3(.07, .045, .30), Color(.05, .05, .055), Vector3(x, .58, 0))
					q.stuff = Bake.STEEL, turn)
		"crate":
			_at(b, p, func(q: Bake) -> void: Models.crate(q, 0.0))
		"crates":  # two, and one on top of them
			for q in [[-.66, 0.0, 3.0], [.66, 0.0, -4.0], [.05, .84, 7.0]]:
				_at(b, p + Vector3(q[0], q[1], 0), func(o: Bake) -> void: Models.crate(o, 0.0), q[2])
		"sofa":
			_sofa(b, p)
		"low_table":
			_low_table(b, p)
		"tv":
			_tv(b, p)
		"target_down":  # knocked over; each lies a little over the one before
			var o := Bake.new()
			_target(o, Vector3(0, -.95, 0))
			b.merge(o, Transform3D(Basis(Vector3.UP, deg_to_rad(prop.turn)) * Basis(Vector3.RIGHT, -PI / 2), p + Vector3(0, .03 + prop.variant * .045, 0)))
		"long_bench":
			for i in 3:
				b.box(Vector3(2.7, .05, .12), WOOD.lightened(.05), p + Vector3(0, .42, -.12 + i * .15))
			for i in 2:
				b.box(Vector3(2.7, .12, .04), WOOD, p + Vector3(0, .62 + i * .17, -.24), Vector3(-10, 0, 0))
			for x in [-1.25, 0.0, 1.25]:
				b.box(Vector3(.07, .75, .42), IRON.darkened(.3), p + Vector3(x, .38, -.05))
		"hall_table":
			_hall_table(b, p, prop.variant)
		"mess_chair":  # its back is to the south
			_at(b, p, func(q: Bake) -> void: _mess_chair(q, Vector3.ZERO), r(-14, 14))
		"chair_pile":  # put away for the night
			for k in [-1, 1]:
				var many := 7 if k < 0 else 5
				for i in many:
					_at(b, p + Vector3(k * .44 + r(-.02, .02), i * .13, .03 - i * .018), func(q: Bake) -> void: _mess_chair(q, Vector3.ZERO), 180.0 + r(-3, 3))
			var top := Bake.new()  # the last one, upside down on the others
			_mess_chair(top, Vector3(0, -.49, 0))
			b.merge(top, Transform3D(Basis(Vector3.UP, .5) * Basis(Vector3.RIGHT, PI), p + Vector3(.44, 1.05, -.02)))
		"meat":
			_meat(b, floor_b, p, prop.variant)
		"smoke_table":
			_smoke_table(b, p, s.x)
		"round_table":
			_rotten_table(b, p)
		"research_computer":
			_research_computer(b, p)
		"blood_trail":
			_blood_trail(floor_b, prop.path)
			_corpse(b, floor_b, p, 2, 90.0, DRY_BLOOD)
		"stone_angel":
			pass  # View3D: she moves
		"carpet":
			_carpet(floor_b, p, s)
		"stained_glass":
			_stained_glass(b, p + Vector3(0, 1.62, -.47), prop.variant)
		"banner":
			_banner(b, p + Vector3(0, 0, -.40))
		"candelabra":
			_candelabra(b, p)
		"tall_clock":
			_tall_clock(b, p)
		"burial_niche":
			_burial_niche(b, p + Vector3(0, 0, -.46))
		"throne":
			_throne(b, p)
		"treasure":
			_treasure(b, p)
		"blood_writing":
			_blood_writing(b, p + Vector3(0, 0, -.482), ["HE DOOMED", "US ALL"])
		"ward_window":
			_ward_window(b, p + Vector3(0, 1.98, -.42))
		"wall_wire":
			_wall_wire(b, p + Vector3(0, 1.95, -.36), s.x + 1.0)
		"restraint_chair":
			_restraint_chair(b, p)
		"bathtub":
			_bathtub(b, floor_b, p)
		"specimen_shelf":
			_specimen_shelf(b, p, s.x)
		"ward_table":
			_card_table(b, p, prop.variant, Color(.27, .155, .08), Bake.WOOD)
		"gramophone":
			_gramophone(b, p)
		"lab_table":
			_lab_table(b, p, prop.variant)
		"launch_row":
			_launch_row(b, p)
		"launch_desk":
			_launch_desk(b, p)
		"big_screen":
			_big_screen(b, p + Vector3(0, 2.02, -.24))
		"wall_screen":
			_wall_screen(b, p + Vector3(0, 2.02, -.24), prop.variant)
		"officer_bed":
			_officer_bed(b, p + Vector3(0, 0, .13))
		"coffee_bar":
			_coffee_bar(b, p)
		"loot_safe":
			pass  # View3D: it opens
		"officer_table":
			_officer_table(b, p)
		"portal":
			_portal(b, p + Vector3(0, 0, .5))
		"glass_shards":
			_glass_shards(floor_b, p)
		"welcome":
			_welcome(floor_b, p + Vector3(0, 0, -.30))
		"truck":
			_truck(b, p)
		"trash_pile":
			_trash_pile(b, p, s)
		"window":
			_window(b, p + Vector3(0, 1.62, -.34))
		"wood_stove":
			_wood_stove(b, p)
		"guard_table":
			_guard_table(b, p)
		"wood_chair":
			_at(b, p, func(q: Bake) -> void: _wood_chair(q, Vector3.ZERO), r(-16, 16))
		"wood_chair_pile":
			_wood_chair_pile(b, p)
		"dog_bed":
			_dog_bed(b, p)
		"pc_pile":
			_pc_pile(b, p)
		"tire_mound":
			_tire_mound(b, p)
		"spilled_drum":
			_spilled_drum(b, floor_b, p)
		"tool_wall":
			_tool_wall(b, p + Vector3(0, 1.72, -.36))
		"tool_chest":
			_tool_chest(b, p)
		"garage_car":
			_garage_car(b, floor_b, p)
		"engine_hoist":
			_engine_hoist(b, p)
		"loose_wheel":
			_wheel_flat(b, p)
		"tool_tray":
			_tool_tray(b, p)
		"card_table":
			_card_table(b, p, prop.variant)
		"interrogated":
			_interrogated(b, floor_b, p)
		"torture_table":
			_torture_table(b, p)
		"phones":
			_phones(b, p + Vector3(0, 1.30, -.40))
		"wait_seats":
			_wait_seats(b, p)
		"counter_desk":
			_counter_desk(b, p, prop.variant)
		"queue":
			_queue(b, p, s.x)
		"ticket":
			_ticket(b, p)
		"plant":
			_plant(b, p)
		"number_board":
			_number_board(b, p + Vector3(0, 1.95, -.40), prop.variant)
		"paper_desk":
			_paper_desk(b, p)
		"med_cabinet":
			_med_cabinet(b, p)
		"heart_monitor":
			_heart_monitor(b, p)
		"med_cart":
			_med_cart(b, p)
		"iv_stand":
			_iv_stand(b, p)
		"op_lamp":
			_op_lamp(b, p)
		"xray":
			_xray(b, p + Vector3(0, 1.45, -.40))
		"cradle":
			_cradle(b, p, prop.variant)
		"drawing":
			_drawing(floor_b, p + Vector3(0, 2.18 if prop.variant == 7 else 1.0, -.385), prop.variant)  # 7: above the pipes, with room for what's written over it
		"black_blood":
			_black_blood(floor_b, p, prop.variant)
		"poker_chair":
			_at(b, p, func(q: Bake) -> void: _poker_chair(q), r(-7, 7))
		"paper_table":
			_paper_table(b, p)
		"poker_table":
			_poker_table(b, p)
		"meat_rail":
			b.stuff = Bake.STEEL
			b.box(Vector3(s.x + 1.6, .09, .05), IRON.lightened(.12), p + Vector3(0, 3.02, 0))
			b.box(Vector3(s.x + 1.6, .03, .13), IRON.lightened(.05), p + Vector3(0, 2.97, 0))
			for i in 5:
				b.limb(p + Vector3((s.x + 1.2) * (i / 4.0 - .5), 3.02, 0), p + Vector3((s.x + 1.2) * (i / 4.0 - .5), 3.25, 0), .022, .022, IRON, 5)
		"meat_table":
			_meat_table(b, p)
		"cooler":  # on the wall, over everything: two fans and their ice
			var at := p + Vector3(0, 2.25, -.12)
			b.stuff = Bake.PAINT
			b.box(Vector3(2.3, .66, .44), Color(.46, .49, .51), at)
			b.stuff = Bake.STEEL
			for k in [-1, 1]:
				b.cyl(.27, .27, .03, Color(.05, .055, .06), at + Vector3(k * .52, 0, .22), Vector3(90, 0, 0), 14)
				for i in 4:
					b.box(Vector3(.46, .07, .015), Color(.30, .32, .34), at + Vector3(k * .52, 0, .242), Vector3(0, 0, i * 45.0 + 12.0 * k))
				b.cyl(.06, .06, .05, Color(.40, .42, .44), at + Vector3(k * .52, 0, .25), Vector3(90, 0, 0), 8)
			b.stuff = Bake.PLAIN
			for i in 13:
				var long := r(.10, .34)
				b.cyl(.004, r(.02, .035), long, Color(.60, .70, .76), at + Vector3(-1.05 + i * .175, -.33 - long / 2, .16 + r(-.05, .05)), Vector3(180, 0, 0), 5)
		"coffee_table":
			_coffee_table(b, p, prop.variant == 1)
		"papers":
			_papers(b, floor_b, p)
		"poster":
			pass  # View3D hangs it
		"sand_spill":
			_sand_spill(b, p)
		"bookshelf":
			_bookshelf(b, p)
		"inventory":
			_inventory(b, p)
		"tank":
			_tank(b, p, prop.variant == 1)
		"optable":
			var w := maxf(s.x, 1.5)
			b.stuff = Bake.STEEL
			b.box(Vector3(w * .5, .08, .56), IRON.darkened(.2), p + Vector3(0, .04, 0))
			b.cyl(.13, .17, .60, IRON.lightened(.08), p + Vector3(0, .38, 0), Vector3.ZERO, 9)
			b.box(Vector3(w, .06, .72), Color(.55, .58, .61), p + Vector3(0, .72, 0))
			for z in [-.38, .38]:
				b.limb(p + Vector3(-w / 2, .74, z), p + Vector3(w / 2, .74, z), .018, .018, Color(.62, .64, .66), 5)
			b.stuff = Bake.RUBBER
			for q in [[-w * .36, w * .24], [w * .0, w * .44], [w * .37, w * .24]]:
				b.box(Vector3(q[1], .08, .64), Color(.20, .36, .33), p + Vector3(q[0], .79, 0))
			for x in [-w * .28, w * .3]:
				b.box(Vector3(.06, .02, .70), Color(.20, .11, .06), p + Vector3(x, .84, 0))
				b.box(Vector3(.09, .03, .06), Color(.45, .45, .42), p + Vector3(x, .85, .16))
			for i in 4:
				b.cyl(.17 - i * .03, .17 - i * .03, .006, BLOOD.darkened(.1 * i), p + Vector3(.05 + r(-.2, .2), .834 + i * .001, r(-.16, .16)), Vector3.ZERO, 9)
			b.stuff = -1
		"tray":
			b.box(Vector3(.5, .04, .42), Color(.66, .69, .72), p + Vector3(0, .72, 0))
			b.limb(p, p + Vector3(0, .7, 0), .03, .03, IRON, 5)
			b.cyl(.2, .22, .05, IRON, p + Vector3(0, .03, 0))
			for i in 3:
				b.box(Vector3(.03, .02, .26), Color(.85, .88, .9), p + Vector3(-.14 + i * .13, .75, 0), Vector3(0, r(-14, 14), 0))
		"hbed":
			var sheet := Color(.62, .61, .52)
			b.stuff = Bake.STEEL
			b.box(Vector3(1.7, .06, .70), IRON, p + Vector3(0, .42, 0))
			for x in [-.86, .86]:
				var tall := .92 if x < 0 else .74
				for z in [-.33, .33]:
					b.limb(p + Vector3(x, .10, z), p + Vector3(x, tall, z), .025, .025, Color(.50, .52, .52), 6)
					b.cyl(.06, .06, .04, Color(.06, .06, .065), p + Vector3(x, .06, z), Vector3(90, 0, 0), 8)
				for y in [tall, tall - .2]:
					b.limb(p + Vector3(x, y, -.33), p + Vector3(x, y, .33), .022, .022, Color(.50, .52, .52), 5)
			b.limb(p + Vector3(-.2, .64, .37), p + Vector3(.5, .64, .37), .016, .016, Color(.50, .52, .52), 5)  # its rail
			for x in [-.2, .15, .5]:
				b.limb(p + Vector3(x, .44, .37), p + Vector3(x, .64, .37), .013, .013, Color(.50, .52, .52), 4)
			b.stuff = Bake.CLOTH
			b.box(Vector3(1.62, .14, .66), sheet.darkened(.14), p + Vector3(0, .52, 0))
			b.box(Vector3(1.10, .05, .70), sheet, p + Vector3(.24, .60, 0), Vector3(0, r(-3, 3), 0))
			b.ball(.22, sheet.lightened(.18), p + Vector3(-.62, .63, 0), Vector3(.72, .36, 1.15), 8)
			b.stuff = Bake.RUBBER
			for x in [-.2, .2, .55]:
				b.box(Vector3(.07, .02, .72), Color(.19, .10, .055), p + Vector3(x, .632, 0))
				b.box(Vector3(.09, .03, .07), Color(.40, .39, .35), p + Vector3(x, .64, .2))
			for i in 3:
				b.cyl(.14 - i * .035, .14 - i * .035, .006, BLOOD.darkened(.12 * i), p + Vector3(.05 + r(-.14, .14), .628 + i * .001, .08 + r(-.1, .1)), Vector3.ZERO, 9)
			b.stuff = -1
		"wheelchair":
			var a := r(-50, 50)
			_at(b, p, func(q: Bake) -> void:
				q.box(Vector3(.5, .07, .48), Color(.22, .15, .14), Vector3(0, .46, 0))
				q.box(Vector3(.5, .55, .07), Color(.24, .16, .15), Vector3(0, .75, .25), Vector3(-6, 0, 0))
				for x in [-.31, .31]:
					q.add(_wheel(), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, .32, .1)), IRON.lightened(.1))
					q.box(Vector3(.04, .04, .4), IRON, Vector3(x * .9, .66, .02))
					q.cyl(.09, .09, .04, Color(.1, .1, .1), Vector3(x * .8, .09, -.3), Vector3(0, 0, 90), 7)
				q.box(Vector3(.34, .03, .16), IRON, Vector3(0, .13, -.42)), a)
		"sarcophagus":
			var w := maxf(s.x, 1.5)
			var c := Color(.40, .37, .33)
			b.box(Vector3(w + .14, .10, .99), c.darkened(.3), p + Vector3(0, .05, 0))
			b.box(Vector3(w + .06, .08, .90), c.darkened(.1), p + Vector3(0, .14, 0))
			b.box(Vector3(w - .06, .52, .76), c, p + Vector3(0, .43, 0))
			b.box(Vector3(w + .02, .07, .84), c.lightened(.05), p + Vector3(0, .70, 0))
			for i in 5:  # carved all along
				var x := -w / 2 + .1 + i * (w - .2) / 4
				b.box(Vector3(.10, .50, .05), c.lightened(.06), p + Vector3(x, .43, .385))
				if i < 4:
					b.box(Vector3((w - .2) / 4 - .16, .30, .02), c.darkened(.35), p + Vector3(x + (w - .2) / 8, .42, .378))
			var open := _rng.randf() < .4
			var lid := p + Vector3(0, 0, .18 if open else 0.0)
			var turn := Vector3(0, 9 if open else 0, 0)
			b.box(Vector3(w + .08, .08, .92), c.lightened(.08), lid + Vector3(0, .78, 0), turn)
			b.box(Vector3(w - .10, .07, .74), c.lightened(.12), lid + Vector3(0, .85, 0), turn)
			b.ball(.12, c.lightened(.16), lid + Vector3(-w * .36, .92, 0), Vector3(1, .7, .9), 8)  # who lies there
			b.ball(.24, c.lightened(.14), lid + Vector3(-w * .12, .89, 0), Vector3(1.5, .42, .95), 9)
			b.ball(.20, c.lightened(.14), lid + Vector3(w * .20, .88, 0), Vector3(2.0, .35, .8), 9)
			b.box(Vector3(.05, .05, .5), c.darkened(.1), lid + Vector3(-w * .06, .985, 0))
			if open:
				b.stuff = Bake.RUBBER
				b.box(Vector3(w - .2, .02, .2), Color(.012, .012, .012), p + Vector3(0, .745, -.30))
				b.stuff = Bake.STONE
		"tomb":
			_tomb(b, p, prop.variant)
		"grave":
			b.ball(.5, Color(.17, .135, .095), p + Vector3(0, -.05, 0), Vector3(.86, .42, 1.5), 8)
			for i in 5:
				b.box(Vector3(.12, .07, .1), Color(.21, .17, .12).darkened(r(0, .3)), p + Vector3(r(-.35, .35), .1, r(-.6, .6)), Vector3(r(-20, 20), r(0, 90), 0))
			if _rng.randf() < .3:  # flowers, long dead
				for i in 3:
					b.limb(p + Vector3(.05 * i, .15, .3), p + Vector3(.2 - .15 * i, .28, .55), .012, .02, Color(.30, .22, .12), 4)
		"open_grave":
			b.box(Vector3(.8, .02, 1.3), Color(.008, .007, .006), p + Vector3(0, .02, 0))
			for x in [-.47, .47]:
				b.box(Vector3(.16, .16, 1.45), Color(.17, .135, .095), p + Vector3(x, .05, 0), Vector3(0, r(-3, 3), r(-14, 14)))
			b.box(Vector3(1.0, .14, .15), Color(.15, .12, .085), p + Vector3(0, .05, .7), Vector3(r(-10, 10), 0, 0))
			b.ball(.4, Color(.18, .145, .10), p + Vector3(.72, 0, .1), Vector3(.7, .8, 1.3), 7)
			b.box(Vector3(.7, .06, 1.1), WOOD.darkened(.25), p + Vector3(-.5, .22, .25), Vector3(0, r(-25, 25), 24))  # the lid
		"dead_tree":
			_dead_tree(b, p)
		"palm":
			_palm(b, p)
		"lantern":
			b.box(Vector3(.3, .16, .3), Color(.26, .26, .28), p + Vector3(0, .08, 0))
			b.box(Vector3(.08, 1.3, .08), IRON.darkened(.4), p + Vector3(0, .75, 0))
			b.box(Vector3(.24, .3, .24), Color(.62, .85, 1), p + Vector3(0, 1.5, 0), Vector3.ZERO, true)
			for x in [-.13, .13]:
				for z in [-.13, .13]:
					b.box(Vector3(.035, .34, .035), IRON.darkened(.4), p + Vector3(x, 1.5, z))
			b.cyl(.02, .24, .18, IRON.darkened(.4), p + Vector3(0, 1.75, 0), Vector3(0, 45, 0), 4)
		"mausoleum":
			_mausoleum(b, p, s)
		"candles":
			candles(b, p)
		"bones":
			b.merge(Models.figure("skeleton", {}, Color.WHITE.darkened(r(0, .2)), "pile"), Transform3D(Basis(Vector3.UP, r(0, TAU)).scaled(Vector3.ONE * r(.75, 1.05)), p))
		"shackles":
			for x in [-.14, .14]:
				for i in 7:
					var a := TAU * i / 7
					b.limb(p + Vector3(x + cos(a) * .1, .03, sin(a) * .1), p + Vector3(x + cos(a + .9) * .1, .03, sin(a + .9) * .1), .025, .025, IRON, 4)
			b.limb(p + Vector3(-.05, .03, 0), p + Vector3(.05, .03, 0), .02, .02, IRON, 4)
		"bars":  # on the wall's face: its cell is the wall's own
			floor_b.wall = true
			for i in 4:
				floor_b.box(Vector3(.06, 2.3, .06), IRON.lightened(.1), p + Vector3(-.375 + i * .25, 1.15, .62))
			for y in [.35, 1.95]:
				floor_b.box(Vector3(1, .07, .05), IRON, p + Vector3(0, y, .6))
			floor_b.box(Vector3(1, 2.3, .03), Color(.02, .02, .025), p + Vector3(0, 1.15, .515))
			floor_b.wall = false
		"corpse":
			_corpse(b, floor_b, p, prop.variant, prop.face if prop.placed else INF)
		"vent":
			_vent(b, floor_b, p)
		"car":
			_car(b, p, [Color(.32, .10, .09), Color(.16, .24, .34), Color(.40, .39, .36), Color(.12, .13, .14), Color(.42, .34, .12)][prop.variant])
		"bus":
			_bus(b, p)
		"dumpster":
			var c := Color(.12, .26, .18).darkened(r(0, .2))
			b.box(Vector3(1.5, .85, .8), c, p + Vector3(0, .5, 0))
			for x in [-.5, 0, .5]:
				b.box(Vector3(.06, .8, .84), c.darkened(.25), p + Vector3(x, .5, 0))
			var ajar := _rng.randf() < .5
			b.box(Vector3(1.54, .06, .86), c.darkened(.4), p + Vector3(0, 1.14 if ajar else .96, -.12 if ajar else 0.0), Vector3(-26 if ajar else 0, 0, 0))
			for x in [-.6, .6]:
				b.cyl(.08, .08, .08, Color(.06, .06, .06), p + Vector3(x, .08, .3), Vector3(0, 0, 90), 6)
			if ajar:
				b.ball(.24, Color(.05, .05, .055), p + Vector3(r(-.3, .3), .98, .08), Vector3(1.2, .7, 1), 7)
		"kiosk":
			b.box(Vector3(1.25, 1.3, .7), Color(.17, .22, .20), p + Vector3(0, .65, 0))
			b.box(Vector3(1.05, .6, .04), Color(.05, .05, .05), p + Vector3(0, .85, .35))
			for i in 4:
				b.box(Vector3(.2, .28, .03), [Color(.62, .60, .52), Color(.45, .16, .13), Color(.55, .52, .44), Color(.16, .28, .40)][i], p + Vector3(-.37 + i * .245, .82, .38), Vector3(-8, 0, r(-6, 6)))
			b.box(Vector3(1.45, .1, .95), Color(.40, .13, .11), p + Vector3(0, 1.4, .08), Vector3(9, 0, 0))
		"barrier":
			b.box(Vector3(1.7, .16, .5), Color(.42, .41, .39), p + Vector3(0, .08, 0))
			b.box(Vector3(1.66, .5, .26), Color(.46, .45, .42), p + Vector3(0, .4, 0))
			for i in 3:
				b.box(Vector3(.24, .18, .275), Color(.66, .18, .12), p + Vector3(-.55 + i * .55, .46, 0), Vector3(0, 0, 18))
		"streetlamp":
			var way := -1.0 if prop.turned else 1.0  # over the road
			var c := Color(.16, .18, .19)
			b.cyl(.09, .14, .3, c, p + Vector3(0, .15, 0), Vector3.ZERO, 7)
			b.limb(p, p + Vector3(0, 2.9, 0), .06, .045, c, 6)
			b.limb(p + Vector3(0, 2.86, 0), p + Vector3(0, 3.0, .75 * way), .04, .035, c, 5)
			b.box(Vector3(.2, .08, .42), c.lightened(.1), p + Vector3(0, 2.99, .8 * way))
			b.box(Vector3(.14, .03, .32), Color(1, .84, .55), p + Vector3(0, 2.94, .8 * way), Vector3.ZERO, true)
		"floodlight":
			b.box(Vector3(.5, .12, .5), IRON.darkened(.3), p + Vector3(0, .06, 0))
			b.limb(p, p + Vector3(0, 2.7, 0), .07, .06, IRON.darkened(.2), 6)
			b.box(Vector3(1.0, .34, .16), IRON.darkened(.4), p + Vector3(0, 2.8, 0))
			for x in [-.3, 0, .3]:
				b.box(Vector3(.24, .24, .04), Color(.85, .93, 1), p + Vector3(x, 2.8, .09), Vector3(12, 0, 0), true)
		"bench":
			for i in 3:
				b.box(Vector3(1.3, .05, .12), WOOD.lightened(.05), p + Vector3(0, .42, -.12 + i * .15))
			for i in 2:
				b.box(Vector3(1.3, .12, .04), WOOD, p + Vector3(0, .62 + i * .17, -.24), Vector3(-10, 0, 0))
			for x in [-.55, .55]:
				b.box(Vector3(.07, .75, .42), IRON.darkened(.3), p + Vector3(x, .38, -.05))
		"fountain":
			var c := Color(.42, .37, .29)
			b.cyl(1.35, 1.42, .45, c, p + Vector3(0, .22, 0), Vector3.ZERO, 12)
			b.cyl(.5, 1.2, .2, Color(.47, .36, .22), p + Vector3(0, .5, 0), Vector3.ZERO, 12)  # no water: sand
			b.cyl(.16, .26, 1.0, c.lightened(.05), p + Vector3(0, .8, 0), Vector3.ZERO, 8)
			b.cyl(.6, .2, .22, c.lightened(.08), p + Vector3(0, 1.3, 0), Vector3.ZERO, 10)
			b.cyl(.1, .14, .4, c, p + Vector3(0, 1.55, 0), Vector3.ZERO, 7)
		"rust_drum":
			var c: Color = [Color(.42, .21, .10), Color(.15, .24, .30), Color(.40, .31, .10)][_rng.randi() % 3].darkened(r(0, .25))
			b.stuff = Bake.PAINT if c.r < .3 else Bake.STEEL
			b.cyl(.33, .33, .95, c, p + Vector3(0, .48, 0), Vector3.ZERO, 11)
			for y in [.03, .33, .63, .93]:
				b.cyl(.352, .352, .045, c.lightened(.05), p + Vector3(0, y, 0), Vector3.ZERO, 11)
			b.stuff = Bake.STEEL
			b.cyl(.31, .31, .02, c.darkened(.35), p + Vector3(0, .925, 0), Vector3.ZERO, 11)
			b.cyl(.05, .05, .04, Color(.30, .30, .30), p + Vector3(.17, .945, .06), Vector3.ZERO, 7)
			b.stuff = Bake.CLOTH
			b.box(Vector3(.20, .20, .012), Color(.62, .48, .10), p + Vector3(0, .50, .335), Vector3(0, 0, 45))
			b.stuff = -1
		"workbench":
			var w := maxf(s.x, 1.2)
			b.stuff = Bake.WOOD
			for i in 4:
				b.box(Vector3(w, .08, .195), WOOD.lightened(.06).darkened(r(0, .15)), p + Vector3(0, .79, -.30 + i * .2))
			for x in [-w / 2 + .1, w / 2 - .1]:
				for z in [-.30, .30]:
					b.box(Vector3(.10, .75, .10), WOOD.darkened(.15), p + Vector3(x, .375, z))
				b.box(Vector3(.07, .09, .56), WOOD.darkened(.25), p + Vector3(x, .22, 0))
			b.box(Vector3(w - .2, .04, .60), WOOD.darkened(.3), p + Vector3(0, .26, 0))
			b.stuff = Bake.PAINT  # a toolbox
			var turn := Vector3(0, r(-15, 15), 0)
			b.box(Vector3(.42, .16, .22), Color(.42, .07, .055), p + Vector3(w * .22, .91, -.1), turn)
			b.box(Vector3(.44, .05, .24), Color(.36, .06, .05), p + Vector3(w * .22, 1.01, -.1), turn)
			b.stuff = Bake.STEEL
			b.limb(p + Vector3(w * .22 - .1, 1.07, -.1), p + Vector3(w * .22 + .1, 1.07, -.1), .014, .014, Color(.5, .5, .5), 5)
			b.box(Vector3(.12, .10, .22), Color(.16, .20, .26), p + Vector3(-w * .33, .88, -.2))  # a vice
			b.box(Vector3(.20, .09, .05), Color(.24, .27, .31), p + Vector3(-w * .33, .96, -.12))
			b.box(Vector3(.20, .09, .05), Color(.24, .27, .31), p + Vector3(-w * .33, .96, -.24))
			b.limb(p + Vector3(-w * .33, .94, -.10), p + Vector3(-w * .33, .94, .08), .016, .016, Color(.45, .45, .45), 5)
			b.limb(p + Vector3(-w * .12, .845, .16), p + Vector3(w * .06, .845, .04), .017, .014, Color(.42, .43, .45), 5)
			b.box(Vector3(.07, .03, .05), Color(.42, .43, .45), p + Vector3(w * .07, .85, .035), Vector3(0, 30, 0))
			b.stuff = -1
		"train" when prop.variant == 1:
			_last_train(b, p)
		"train":
			var steel := Color(.32, .36, .43)
			b.box(Vector3(3.4, 1.5, 1.0), steel, p + Vector3(0, .95, 0))
			b.box(Vector3(3.2, .2, .85), steel.lightened(.1), p + Vector3(0, 1.78, 0))
			b.box(Vector3(3.42, .18, 1.02), Color(.72, .52, .14), p + Vector3(0, .62, 0))
			b.box(Vector3(3.3, .25, .9), Color(.06, .06, .08), p + Vector3(0, .12, 0))
			for x in [-1.3, -.8, .8, 1.3]:
				b.box(Vector3(.4, .45, .04), Color(.12, .32, .38), p + Vector3(x, 1.25, .5), Vector3.ZERO, true)
			for x in [-.26, .26]:
				b.box(Vector3(.48, 1.35, .05), steel.darkened(.25), p + Vector3(x, .92, .5))
		"checkout":
			_checkout(b, p)
		"pub_counter":
			_pub_counter(b, p, 9.0)
		"skid_marks":
			_skid_marks(floor_b, prop.path)
		"cart":
			_cart_big(b, p, Basis.IDENTITY)
		"cart_down":  # on its side
			_cart_big(b, p + Vector3(0, .36, .55), Basis.from_euler(Vector3(deg_to_rad(-96), deg_to_rad(r(-18, 18)), 0)))
		"cell_bars":
			_cell_bars(b, p, prop.size / 16.0, prop.variant == 1)
		"slide":
			_slide(b, p)
		"roundabout":
			_roundabout(b, p)
		"spring_horse":
			_spring_horse(b, p)
		"body_bag":
			_body_bag(b, p, prop.variant)
		"ward_screen":
			_ward_screen(b, p)
		"army_truck":
			_army_truck(b, p)
		"sandbags":
			_sandbags(b, p)
		"beacon":  # on a barrier
			b.stuff = Bake.STEEL
			b.cyl(.09, .11, .08, IRON.darkened(.3), p + Vector3(0, .69, 0), Vector3.ZERO, 9)
			b.ball(.095, Color(1.0, .50, .10), p + Vector3(0, .77, 0), Vector3(1, 1.15, 1), 8, true)
			b.stuff = -1
		"swing", "jukebox", "cocoon":  # they move, or shine: View3D's things
			pass
		"rug":
			floor_b.quad(p.x - 3.0, p.z - 2.0, p.x + 3.0, p.z + 2.0, .007, Color(.26, .05, .07))
			floor_b.quad(p.x - 2.7, p.z - 1.7, p.x + 2.7, p.z + 1.7, .010, Color(.42, .30, .12))
			floor_b.quad(p.x - 2.6, p.z - 1.6, p.x + 2.6, p.z + 1.6, .013, Color(.34, .07, .08))


## draws around the origin, then puts it at p, turned by `deg`
static func _at(b: Bake, p: Vector3, draw: Callable, deg: float = 0.0) -> void:
	var q := Bake.new()
	draw.call(q)
	b.merge(q, Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), p))


static func _wheel() -> PackedVector3Array:
	var q := Bake.new()
	q.hoop(.29, .025, Color.WHITE, Vector3.ZERO, Vector2.ONE, 10)
	q.limb(Vector3(-.28, 0, 0), Vector3(.28, 0, 0), .01, .01, Color.WHITE, 3)
	q.limb(Vector3(0, -.28, 0), Vector3(0, .28, 0), .01, .01, Color.WHITE, 3)
	return q._v[0]


static func candles(b: Bake, p: Vector3) -> void:
	b.cyl(.3, .34, .06, Color(.4, .38, .32), p + Vector3(0, .03, 0), Vector3.ZERO, 7)
	for q in [[-.12, .5, 0.0], [.06, .7, -.08], [.12, .38, .12]]:
		b.cyl(.06, .07, q[1], Color(.90, .86, .72), p + Vector3(q[0], q[1] / 2.0, q[2]), Vector3.ZERO, 6)
		b.cyl(0, .035, .13, Color(1, .72, .25), p + Vector3(q[0], q[1] + .08, q[2]), Vector3.ZERO, 5, true)


static func _tomb(b: Bake, p: Vector3, look: int) -> void:
	var c := Color(.36, .37, .37).darkened(r(0, .3))
	var lean := Vector3(r(-7, 7), r(-6, 6), r(-8, 8))
	b.box(Vector3(.86, .14, .4), c.darkened(.3), p + Vector3(0, .06, 0), Vector3(0, lean.y, 0))
	match look:
		0:  # a rounded slab
			b.box(Vector3(.66, .7, .16), c, p + Vector3(0, .45, 0), lean)
			b.cyl(.33, .33, .16, c, p + Vector3(0, .8, 0), Vector3(90, 0, 0) + lean, 12)
			b.box(Vector3(.36, .04, .02), c.darkened(.5), p + Vector3(0, .72, .09), lean)
			b.box(Vector3(.26, .03, .02), c.darkened(.5), p + Vector3(0, .6, .09), lean)
		1:  # a cross
			b.box(Vector3(.16, 1.15, .14), c, p + Vector3(0, .65, 0), Vector3(0, lean.y, 0))
			b.box(Vector3(.62, .16, .14), c, p + Vector3(0, .9, 0), Vector3(0, lean.y, 0))
		2:  # an obelisk
			b.box(Vector3(.46, .3, .36), c.darkened(.12), p + Vector3(0, .26, 0))
			b.cyl(.13, .24, 1.0, c, p + Vector3(0, .9, 0), Vector3(0, 45, 0), 4)
			b.cyl(0, .13, .16, c.lightened(.08), p + Vector3(0, 1.48, 0), Vector3(0, 45, 0), 4)
		_:  # broken in two
			b.box(Vector3(.66, .4, .16), c, p + Vector3(0, .3, 0), lean)
			b.prism(Vector3(.66, .2, .16), c, p + Vector3(0, .58, 0), lean)
			b.box(Vector3(.6, .12, .42), c.lightened(.04), p + Vector3(.3, .08, .5), Vector3(0, 28, 5))


## dried up, like everything else
static func _palm(b: Bake, p: Vector3) -> void:
	var c := Color(.31, .23, .14)
	var lean := Vector3(r(-.4, .4), 0, r(-.25, .25))
	var from := p
	for i in 6:
		var to := p + lean * pow((i + 1) / 6.0, 2.0) + Vector3(0, (i + 1) * .48, 0)
		b.limb(from, to, .17 - i * .012, .125 - i * .012, c.darkened(.12 * (i % 2)), 6)
		from = to
	for i in 9:
		var a := TAU * i / 9 + r(-.2, .2)
		var d := Vector3(cos(a), 0, sin(a))
		var leaf := Color(.34, .33, .15).lerp(Color(.42, .31, .16), r(0, 1))
		var mid := from + d * .62 + Vector3(0, r(.12, .34), 0)
		var end := from + d * r(1.05, 1.35) + Vector3(0, r(-.75, -.2), 0)
		var side := Vector3(-d.z, 0, d.x) * .15
		b.face([from - side * .3, mid - side, mid + side, from + side * .3], Vector3.UP, leaf)
		b.face([mid - side, end - side * .15, end + side * .15, mid + side], Vector3.UP, leaf.darkened(.12))
		b.face([mid - side, end - side * .15, end + side * .15, mid + side], Vector3.DOWN, leaf.darkened(.3))


static func _dead_tree(b: Bake, p: Vector3) -> void:
	var c := Color(.17, .13, .10)
	var top := p + Vector3(r(-.15, .15), 1.5, r(-.1, .1))
	b.limb(p, top, .2, .12, c, 6)
	for i in 5:
		var a := TAU * i / 5 + r(-.4, .4)
		b.limb(p + Vector3(0, .05, 0), p + Vector3(cos(a) * .45, 0, sin(a) * .4), .09, .02, c, 5)
	for i in 4:
		var a := TAU * i / 4 + r(-.5, .5)
		var from := p.lerp(top, r(.65, 1.0))
		var mid := from + Vector3(cos(a) * .5, r(.3, .5), sin(a) * .4)
		b.limb(from, mid, .08, .045, c, 5)
		b.limb(mid, mid + Vector3(cos(a + .7) * .35, r(.1, .4), sin(a + .7) * .3), .045, .008, c, 4)
		b.limb(mid, mid + Vector3(cos(a - .8) * .3, r(.05, .35), sin(a - .8) * .25), .04, .008, c, 4)


static func _mausoleum(b: Bake, p: Vector3, s: Vector2) -> void:  # its door faces the way in, on the left
	var c := Color(.33, .33, .35)
	b.box(Vector3(s.x + .3, .16, s.y + .3), c.darkened(.3), p + Vector3(0, .08, 0))
	b.box(Vector3(s.x - .3, 1.7, s.y - .3), c, p + Vector3(0, 1.0, 0))
	b.box(Vector3(s.x + .1, .2, s.y + .1), c.lightened(.08), p + Vector3(0, 1.95, 0))
	b.prism(Vector3(s.y + .1, .7, s.x), c.darkened(.12), p + Vector3(0, 2.4, 0), Vector3(0, 90, 0))
	var f := -s.x / 2
	for z in [-s.y / 2 + .18, s.y / 2 - .18]:
		b.cyl(.13, .15, 1.75, c.lightened(.12), p + Vector3(f + .02, 1.0, z), Vector3.ZERO, 8)
	b.box(Vector3(.06, 1.35, .8), Color(.015, .015, .02), p + Vector3(f + .14, .84, 0))
	b.box(Vector3(.05, 1.3, .36), IRON.darkened(.35), p + Vector3(f - .05, .8, .52), Vector3(0, 35, 0))  # its gate, forced open
	b.box(Vector3(.06, .5, .1), c.lightened(.25), p + Vector3(f + .1, 2.45, 0))
	b.box(Vector3(.06, .1, .32), c.lightened(.25), p + Vector3(f + .1, 2.52, 0))


static func _bed(b: Bake, p: Vector3, f: float, long: bool) -> void:
	var h := .85 if long else .5
	var tube := Color(.34, .36, .38)
	b.stuff = Bake.STEEL
	for dx in [-.4, .4]:
		for q in [[-h * f, .92], [h * f, .62]]:
			b.limb(p + Vector3(dx, 0, q[0]), p + Vector3(dx, q[1], q[0]), .034, .034, tube, 6)
			b.ball(.045, tube.lightened(.1), p + Vector3(dx, q[1], q[0]), Vector3.ONE, 5)
		b.box(Vector3(.05, .09, h * 2), tube.darkened(.15), p + Vector3(dx, .30, 0))
	for q in [[-h * f, .88], [-h * f, .62], [h * f, .58], [h * f, .40]]:
		b.limb(p + Vector3(-.4, q[1], q[0]), p + Vector3(.4, q[1], q[0]), .024, .024, tube, 5)
	for i in 3:
		b.limb(p + Vector3(-.2 + i * .2, .62, -h * f), p + Vector3(-.2 + i * .2, .88, -h * f), .016, .016, tube, 4)
	b.stuff = Bake.CLOTH
	var sheet := Color(.60, .59, .50)
	b.box(Vector3(.76, .15, h * 2 - .12), sheet.darkened(.12), p + Vector3(0, .41, 0))
	b.box(Vector3(.72, .05, h * 2 - .18), sheet, p + Vector3(0, .50, 0))
	var wool: Color = [Color(.24, .30, .21), Color(.22, .25, .33), Color(.33, .24, .18)][_rng.randi() % 3]
	var way := r(-4, 4)
	b.box(Vector3(.80, .06, h * 1.15), wool, p + Vector3(.01, .525, h * .36 * f), Vector3(0, way, 0))
	b.box(Vector3(.80, .05, .16), wool.lightened(.16), p + Vector3(.01, .565, (h * .36 - h * .50) * f), Vector3(0, way, 0))  # folded back
	for dx in [-.405, .405]:
		b.box(Vector3(.03, r(.18, .30), h * r(.85, 1.1)), wool.darkened(.12), p + Vector3(dx, .42, h * .36 * f), Vector3(0, way, 0))
	b.ball(.26, Color(.70, .68, .58), p + Vector3(r(-.04, .04), .56, -(h - .25) * f), Vector3(1.05, .30, .62), 8)
	b.stuff = -1


## `n` drawers one above the other, one of them left ajar now and then
static func _drawers(b: Bake, p: Vector3, w: float, n: int, tall: float, c: Color) -> void:
	b.stuff = Bake.WOOD if c == FINISH[1] else (Bake.STEEL if c == FINISH[2] else Bake.PAINT)
	var made := b.stuff
	b.box(Vector3(w, tall - .06, .48), c.darkened(.10), p + Vector3(0, tall / 2 + .03, -.01))
	b.box(Vector3(w - .06, .08, .44), c.darkened(.6), p + Vector3(0, .04, -.01))
	b.box(Vector3(w + .06, .05, .57), c.lightened(.12), p + Vector3(0, tall, 0))
	var h := (tall - .14) / n
	var ajar := _rng.randi() % (n * 2)
	for i in n:
		var out := .16 if i == ajar else 0.0
		var y := .10 + h * (i + .5)
		b.stuff = made
		b.box(Vector3(w - .07, h - .02, .012), c.darkened(.75), p + Vector3(0, y, .232))
		b.box(Vector3(w - .10, h - .05, .04 + out), c.lightened(.07), p + Vector3(0, y, .25 + out / 2))
		b.box(Vector3(w - .24, h - .17, .015), c.darkened(.04), p + Vector3(0, y, .275 + out))
		if out > 0.0:  # something in it
			b.stuff = Bake.CLOTH
			b.box(Vector3(w - .2, .04, .10), Color(.50, .47, .38), p + Vector3(0, y + h / 2 - .03, .32))
		b.stuff = Bake.STEEL
		var half := minf(.12, w * .2)
		for x in [-half, half]:
			b.box(Vector3(.022, .03, .05), Color(.40, .40, .38), p + Vector3(x, y + h * .10, .30 + out))
		b.limb(p + Vector3(-half - .02, y + h * .10, .325 + out), p + Vector3(half + .02, y + h * .10, .325 + out), .014, .014, Color(.58, .57, .52), 5)
	b.stuff = -1


## `made`: what it's made of
static func _locker(b: Bake, p: Vector3, c: Color) -> void:
	var made := Bake.WOOD if c == FINISH[1] else (Bake.STEEL if c == FINISH[2] else Bake.PAINT)
	b.stuff = made
	var dark := c.darkened(.55)
	b.box(Vector3(.78, 1.62, .44), c.darkened(.12), p + Vector3(0, .89, -.02))
	b.box(Vector3(.84, .07, .52), c.lightened(.10), p + Vector3(0, 1.72, 0))
	b.box(Vector3(.80, .09, .48), dark, p + Vector3(0, .05, 0))
	b.box(Vector3(.70, 1.52, .02), dark.darkened(.4), p + Vector3(0, .89, .205))
	for k in [-1, 1]:
		var x: float = k * .187
		b.stuff = made
		b.box(Vector3(.352, 1.52, .045), c.lightened(.05), p + Vector3(x, .89, .232))
		b.box(Vector3(.26, .40, .02), c.darkened(.06), p + Vector3(x, .42, .258))  # pressed in
		for i in 5:
			b.box(Vector3(.21, .022, .03), dark.darkened(.3), p + Vector3(x, 1.50 - i * .055, .250), Vector3(28, 0, 0))
		b.stuff = Bake.STEEL
		b.box(Vector3(.035, .17, .035), Color(.52, .53, .54), p + Vector3(k * .055, .93, .272))
		for y in [.30, 1.42]:
			b.cyl(.018, .018, .11, Color(.34, .35, .36), p + Vector3(k * .372, y, .245), Vector3.ZERO, 5)
	b.stuff = Bake.CLOTH
	b.box(Vector3(.12, .07, .008), Color(.62, .60, .50), p + Vector3(-.187, 1.12, .258), Vector3(0, 0, r(-5, 5)))
	if _rng.randf() < .35:  # what was left on top
		b.box(Vector3(.36, .20, .28), Color(.40, .29, .17), p + Vector3(r(-.12, .12), 1.85, 0), Vector3(0, r(-25, 25), 0))
	b.stuff = -1


static func _console(b: Bake, p: Vector3, s: Vector2) -> void:
	var w := maxf(s.x, 1.1)
	var c := Color(.17, .21, .31)
	b.stuff = Bake.PAINT
	b.box(Vector3(w - .06, .10, .48), c.darkened(.6), p + Vector3(0, .05, 0))
	b.box(Vector3(w, .64, .54), c, p + Vector3(0, .42, 0))
	b.box(Vector3(w + .02, .09, .66), c.lightened(.14), p + Vector3(0, .80, .03), Vector3(14, 0, 0))
	var many := maxi(1, roundi(w / .62))
	for i in many:  # doors with their vents
		var x := (i + .5) * w / many - w / 2
		b.box(Vector3(w / many - .07, .52, .03), c.lightened(.06), p + Vector3(x, .42, .275))
		for k in 4:
			b.box(Vector3(w / many - .24, .022, .03), c.darkened(.7), p + Vector3(x, .28 + k * .05, .285), Vector3(28, 0, 0))
		# a screen in its frame
		b.box(Vector3(w / many - .03, .60, .14), c.darkened(.25), p + Vector3(x, 1.13, -.25), Vector3(-10, 0, 0))
		b.stuff = Bake.RUBBER
		b.box(Vector3(w / many - .09, .50, .03), Color(.03, .035, .045), p + Vector3(x, 1.135, -.178), Vector3(-10, 0, 0))
		b.stuff = Bake.PAINT
		b.box(Vector3(w / many - .16, .40, .02), Color(.03, .10, .15), p + Vector3(x, 1.14, -.165), Vector3(-10, 0, 0), true)
		for k in 4:
			var long := r(.08, w / many - .30)
			b.box(Vector3(long, .02, .02), [Color(.18, .42, .52), Color(.18, .42, .52), Color(.50, .36, .12)][_rng.randi() % 3], p + Vector3(x - (w / many - .24) / 2 + long / 2, 1.02 + k * .075, -.146 - k * .013), Vector3(-10, 0, 0), true)
		# its keys
		b.stuff = Bake.RUBBER
		b.box(Vector3(w / many - .20, .02, .20), Color(.05, .055, .07), p + Vector3(x, .855, .10), Vector3(14, 0, 0))
		for k in 5:
			for j in 2:
				b.box(Vector3(.05, .022, .05), Color(.30, .32, .35), p + Vector3(x - .16 + k * .08, .872 - j * .018, .06 + j * .075), Vector3(14, 0, 0))
		b.stuff = Bake.PAINT
	for i in int(w / .16):
		var lamp: Color = [Color(.12, .4, .45), Color(.45, .3, .1), Color(.15, .42, .2), Color(.05, .06, .09)][_rng.randi() % 4]
		b.box(Vector3(.05, .03, .04), lamp, p + Vector3(-w / 2 + .12 + i * .16, .822, .27), Vector3(14, 0, 0), lamp.b < .9 or lamp.r < .2)
	for x in [-w / 2, w / 2]:
		b.box(Vector3(.05, .72, .60), c.lightened(.04), p + Vector3(x, .40, .01))
	b.stuff = -1


static func _tank(b: Bake, p: Vector3, broken: bool) -> void:
	b.stuff = Bake.STEEL
	b.cyl(.50, .54, .12, IRON.darkened(.3), p + Vector3(0, .06, 0), Vector3.ZERO, 10)
	b.cyl(.44, .48, .18, IRON, p + Vector3(0, .20, 0), Vector3.ZERO, 10)
	for i in 8:
		var a := TAU * i / 8
		b.cyl(.025, .025, .04, IRON.lightened(.2), p + Vector3(cos(a) * .48, .14, sin(a) * .48), Vector3.ZERO, 5)
	if broken:
		b.stuff = Bake.GLAZE
		for i in 9:
			var a := TAU * i / 9
			b.prism(Vector3(.26, r(.2, .8), .025), Color(.38, .62, .58), p + Vector3(cos(a) * .38, .46, sin(a) * .38), Vector3(0, 90 - rad_to_deg(a), 0))
		b.cyl(.37, .37, .06, Color(.20, .55, .30), p + Vector3(0, .28, 0), Vector3.ZERO, 9)
	else:
		b.cyl(.39, .39, 1.3, Color(.12, .50, .27), p + Vector3(0, .9, 0), Vector3.ZERO, 10, true)
		b.merge(Models.figure("baby", {"up": -60}, Color(.25, .75, .45)), Transform3D(Basis.from_euler(Vector3(0, r(-.6, .6), r(-.4, .4))).scaled(Vector3(.75, .75, .5)), p + Vector3(0, .68, .42)))
		for y in [.34, .85, 1.48]:
			b.cyl(.415, .415, .055, IRON.lightened(.2), p + Vector3(0, y, 0), Vector3.ZERO, 10)
		b.cyl(.44, .46, .16, IRON.lightened(.08), p + Vector3(0, 1.62, 0), Vector3.ZERO, 10)
		b.cyl(.26, .40, .12, IRON, p + Vector3(0, 1.76, 0), Vector3.ZERO, 10)
		b.limb(p + Vector3(.1, 1.8, -.1), p + Vector3(.1, 2.3, -.36), .05, .05, IRON.darkened(.3), 6)
	b.stuff = Bake.STEEL
	for x in [-.44, .44]:
		b.box(Vector3(.07, 1.8, .07), IRON.darkened(.2), p + Vector3(x, .9, -.12))
	b.stuff = Bake.PAINT
	b.box(Vector3(.24, .26, .10), Color(.26, .30, .32), p + Vector3(.30, .52, .40), Vector3(0, 30, 0))  # its gauges
	b.box(Vector3(.14, .07, .02), Color(.35, .95, .55), p + Vector3(.33, .56, .455), Vector3(0, 30, 0), true)
	b.stuff = -1


static func _bus(b: Bake, p: Vector3) -> void:
	var c := Color(.46, .33, .12).lerp(Color(.30, .26, .22), r(.2, .6))
	b.box(Vector3(5.7, .7, 1.5), c, p + Vector3(0, .72, 0))
	b.box(Vector3(5.6, .7, 1.42), Color(.05, .06, .075), p + Vector3(0, 1.4, 0))
	b.box(Vector3(5.7, .16, 1.5), c.lightened(.06), p + Vector3(0, 1.8, 0))
	b.box(Vector3(5.74, .1, 1.54), c.darkened(.45), p + Vector3(0, .62, 0))
	for i in 7:
		b.box(Vector3(.12, .7, 1.5), c.darkened(.05), p + Vector3(-2.7 + i * .9, 1.4, 0))
	for i in 3:  # rust, and a panel hanging off
		b.box(Vector3(r(.4, .9), r(.2, .4), .02), Color(.30, .16, .09), p + Vector3(r(-2.3, 2.3), r(.6, .9), .76), Vector3(0, 0, r(-8, 8)))
	b.box(Vector3(.8, 1.15, .05), c.darkened(.3), p + Vector3(2.0, .95, .78), Vector3(0, -14, 0))
	for x in [-1.9, 1.7]:
		for z in [-.66, .66]:
			b.cyl(.3, .3, .16, Color(.06, .06, .06), p + Vector3(x, .3, z), Vector3(90, 0, 0), 9)


## The extraction pod: a one-man-wide drop pod on end, armour plates over a dark pressure hull, burnt from below.
## "shut", "lit" (warming up) or "open" (its hatch is up)
static func pod(state: String) -> ArrayMesh:
	var b := Bake.new()
	var plate := Color(.285, .295, .285)
	var light := plate.lightened(.13)
	var hull := Color(.105, .11, .115)
	var burnt := Color(.07, .062, .058)
	var mark := Color(.52, .37, .10)
	var turn := Vector3(0, 22.5, 0)  # eight sides, one of them to the front
	# the heat shield and the engines
	b.cyl(.80, .52, .42, burnt, Vector3(0, .62, 0), turn, 8)
	b.cyl(.86, .80, .14, hull, Vector3(0, .90, 0), turn, 8)
	for i in 4:
		var d := Vector3(cos(TAU * i / 4 + PI / 4), 0, sin(TAU * i / 4 + PI / 4))
		b.cyl(.12, .19, .26, burnt.lightened(.06), d * .34 + Vector3(0, .34, 0), Vector3.ZERO, 8)
		# its legs: a strut, its piston, a flat foot
		b.limb(d * .74 + Vector3(0, 1.15, 0), d * 1.06 + Vector3(0, .42, 0), .085, .07, hull.lightened(.08), 5)
		b.limb(d * 1.06 + Vector3(0, .42, 0), d * 1.14 + Vector3(0, .08, 0), .045, .045, Color(.42, .43, .43), 5)
		b.limb(d * .60 + Vector3(0, .72, 0), d * 1.07 + Vector3(0, .36, 0), .04, .04, hull, 4)
		b.box(Vector3(.42, .07, .34), hull.lightened(.1), d * 1.15 + Vector3(0, .05, 0), Vector3(0, -rad_to_deg(TAU * i / 4 + PI / 4), 0))
	# the pressure hull, then the armour over it: a gap between two plates
	b.cyl(.76, .84, 2.3, hull, Vector3(0, 2.10, 0), turn, 8)
	b.cyl(.44, .76, .62, hull, Vector3(0, 3.55, 0), turn, 8)
	for i in 8:
		var a := TAU * i / 8
		var out := Vector3(sin(a), 0, cos(a))
		var rot := Vector3(0, rad_to_deg(a), 0)
		if i == 0:
			continue  # the hatch
		var thick := i % 2 == 1  # the corners are heavier
		var w := .50 if thick else .54
		var c := plate if thick else light.darkened(.06)
		var tilt := Basis(Vector3.UP, a)
		b.box(Vector3(w, .98, .12), c, out * .80 + Vector3(0, 1.52, 0), rot + Vector3(-2, 0, 0))
		b.box(Vector3(w - .04, 1.06, .12), c.lightened(.05), out * .765 + Vector3(0, 2.62, 0), rot + Vector3(-2, 0, 0))
		b.box(Vector3(w * .74, .60, .10), c.darkened(.08), out * .60 + Vector3(0, 3.52, 0), rot + Vector3(-28, 0, 0))
		b.box(Vector3(w, .16, .05), burnt.lightened(.03), out * .872 + Vector3(0, 1.12, 0), rot)  # scorched
		if thick:  # a spine up each corner, with its air brake folded on top
			b.box(Vector3(.13, 2.35, .16), hull.lightened(.09), out * .86 + Vector3(0, 2.05, 0), rot + Vector3(-2, 0, 0))
			b.box(Vector3(.34, .72, .06), plate.darkened(.22), out * .80 + Vector3(0, 3.46, 0), rot + Vector3(-17, 0, 0))
			b.box(Vector3(.07, .30, .09), hull, out * .78 + Vector3(0, 3.14, 0), rot + Vector3(-17, 0, 0))
		else:  # bolts, a vent
			for k in 3:
				b.box(Vector3(.30, .035, .03), hull, out * .868 + tilt * Vector3(0, 1.70 + k * .09, 0), rot)
			b.box(Vector3(.10, .10, .03), mark, out * .835 + tilt * Vector3(-.15, 2.92, 0), rot)
	# the nose: a docking collar, folded aerials
	b.cyl(.40, .46, .16, plate.darkened(.15), Vector3(0, 3.92, 0), turn, 8)
	b.cyl(.27, .31, .14, hull.lightened(.05), Vector3(0, 4.05, 0), turn, 8)
	b.limb(Vector3(-.22, 3.95, -.18), Vector3(-.24, 4.75, -.2), .016, .008, hull.lightened(.1), 4)
	b.limb(Vector3(.2, 3.95, -.2), Vector3(.21, 4.42, -.21), .014, .008, hull.lightened(.1), 4)
	# the hatch, in its frame
	for x in [-1, 1]:
		b.box(Vector3(.12, 2.12, .30), plate.darkened(.12), Vector3(x * .37, 2.02, .80))
		b.box(Vector3(.035, 1.5, .02), mark.darkened(.25), Vector3(x * .37, 2.0, .96))
	b.box(Vector3(.86, .16, .34), plate.darkened(.12), Vector3(0, 3.12, .78))
	b.box(Vector3(.86, .14, .36), plate.darkened(.2), Vector3(0, .98, .80))
	b.box(Vector3(.58, .06, .46), hull.lightened(.14), Vector3(0, .80, 1.02), Vector3(8, 0, 0))  # a step
	var lamp := Color(.95, .25, .12) if state == "shut" else (Color(1.0, .62, .18) if state == "lit" else Color(.45, .95, .65))
	for x in [-.30, .30]:
		b.box(Vector3(.10, .05, .03), lamp, Vector3(x, 3.12, .96), Vector3.ZERO, true)
	if state == "open":  # one seat, its harness, and the light over it
		b.box(Vector3(.62, 1.96, .05), Color(.05, .055, .06), Vector3(0, 2.04, .80))
		b.box(Vector3(.40, .92, .08), Color(.17, .16, .15), Vector3(0, 2.12, .85), Vector3(-5, 0, 0))
		b.box(Vector3(.26, .22, .08), Color(.20, .19, .18), Vector3(0, 2.68, .84))
		b.box(Vector3(.44, .12, .26), Color(.19, .18, .17), Vector3(0, 1.62, .92))
		for x in [-1, 1]:
			b.box(Vector3(.05, .72, .03), mark, Vector3(x * .10, 2.16, .91), Vector3(0, 0, x * 7))
			b.box(Vector3(.03, 1.7, .03), Color(.80, .90, .86), Vector3(x * .29, 2.05, .85), Vector3.ZERO, true)
		b.box(Vector3(.64, .10, 1.02), plate, Vector3(0, 3.26, 1.24), Vector3(-14, 0, 0))  # the door, swung up
		b.box(Vector3(.40, .02, .20), Color(.06, .08, .09), Vector3(0, 3.20, 1.42), Vector3(-14, 0, 0))
		for x in [-.27, .27]:
			b.limb(Vector3(x, 2.72, .92), Vector3(x, 3.28, 1.42), .022, .022, Color(.42, .43, .43), 4)
	else:
		b.box(Vector3(.62, 1.02, .12), light, Vector3(0, 1.57, .85))
		b.box(Vector3(.62, .92, .12), light.darkened(.05), Vector3(0, 2.57, .83), Vector3(-3, 0, 0))
		b.box(Vector3(.50, .30, .04), hull, Vector3(0, 2.66, .895), Vector3(-3, 0, 0))  # a slit to look through
		b.box(Vector3(.42, .17, .03), Color(.10, .15, .17) if state == "shut" else Color(.55, .40, .20), Vector3(0, 2.66, .915), Vector3(-3, 0, 0), state == "lit")
		b.box(Vector3(.36, .05, .06), hull, Vector3(0, 2.08, .92))  # its handle
		for x in [-.2, 0, .2]:
			b.box(Vector3(.09, .22, .02), mark, Vector3(x, 1.24, .915), Vector3(0, 0, -32))
		b.box(Vector3(.40, .025, .02), hull, Vector3(0, 1.80, .915))
	return b.mesh()


static func _car(b: Bake, p: Vector3, c: Color, way: float = 0.0) -> void:
	c = c.lerp(Color(.35, .32, .28), r(0, .4))
	var f := way if way != 0.0 else (1.0 if _rng.randf() < .5 else -1.0)  # which way its bonnet is
	var at := func(x: float, y: float, z: float) -> Vector3: return p + Vector3(x * f, y, z)
	var low := -.10
	var glass := Color(.045, .055, .065)
	b.stuff = Bake.PAINT
	b.box(Vector3(2.44, .30, .98), c, at.call(0, .53 + low, 0))
	b.box(Vector3(2.50, .12, .94), c.darkened(.5), at.call(0, .38 + low, 0))
	b.box(Vector3(.80, .10, .90), c.lightened(.05), at.call(.80, .72 + low, 0), Vector3(0, 0, -5 * f))  # bonnet
	b.box(Vector3(.42, .10, .90), c.lightened(.03), at.call(-1.0, .73 + low, 0), Vector3(0, 0, 3 * f))
	b.box(Vector3(.94, .07, .80), c.lightened(.06), at.call(-.22, 1.13 + low, 0))  # roof
	b.stuff = Bake.GLAZE
	b.box(Vector3(1.10, .36, .84), glass, at.call(-.20, .92 + low, 0))
	b.box(Vector3(.05, .46, .80), glass, at.call(.40, .92 + low, 0), Vector3(0, 0, 38 * f))
	b.box(Vector3(.05, .42, .80), glass, at.call(-.80, .92 + low, 0), Vector3(0, 0, -28 * f))
	b.stuff = Bake.PAINT
	for z in [-.41, .41]:
		b.limb(at.call(.54, .74 + low, z), at.call(.25, 1.13 + low, z), .032, .028, c, 5)
		b.limb(at.call(-.92, .76 + low, z), at.call(-.68, 1.13 + low, z), .036, .030, c, 5)
		b.box(Vector3(.06, .40, .05), c, at.call(-.18, .93 + low, z * 1.02))
	for q in [-.46, .12]:  # its doors, their handles
		b.box(Vector3(.55, .34, .02), c.lightened(.03), at.call(q, .58 + low, .49))
		b.stuff = Bake.STEEL
		b.box(Vector3(.12, .025, .03), Color(.45, .45, .44), at.call(q - .14, .68 + low, .51))
		b.stuff = Bake.PAINT
	b.stuff = Bake.STEEL
	b.box(Vector3(.10, .13, 1.0), Color(.33, .33, .33), at.call(1.24, .43 + low, 0))
	b.box(Vector3(.10, .13, 1.0), Color(.33, .33, .33), at.call(-1.24, .43 + low, 0))
	b.box(Vector3(.05, .12, .46), Color(.10, .10, .11), at.call(1.225, .58 + low, 0))
	b.stuff = Bake.GLAZE
	for z in [-.36, .36]:
		b.cyl(.075, .075, .05, Color(.72, .70, .58), at.call(1.23, .60 + low, z), Vector3(0, 0, 90), 8)
		b.box(Vector3(.04, .08, .14), Color(.40, .05, .04), at.call(-1.225, .60 + low, z))
	for x in [-.80, .80]:
		for z in [-.44, .44]:
			b.stuff = Bake.RUBBER
			b.cyl(.27, .27, .05, Color(.02, .02, .022), p + Vector3(x, .40 + low, z * 1.09), Vector3(90, 0, 0), 9)  # the arch
			b.cyl(.22, .22, .16, Color(.055, .055, .06), p + Vector3(x, .22, z * 1.04), Vector3(90, 0, 0), 10)
			b.stuff = Bake.STEEL
			b.cyl(.12, .12, .17, Color(.36, .36, .36), p + Vector3(x, .22, z * 1.04), Vector3(90, 0, 0), 8)
	b.stuff = -1


## who died there: Prop.variant
const DEAD := [["zombie", "zombie_big", "zombie_medic"], ["zombie_medic"], ["patient", "patient", "zombie_medic"], ["skeleton", "zombie_big"]]


static func _sofa(b: Bake, p: Vector3) -> void:
	var c := Color(.27, .20, .13)
	b.stuff = Bake.CLOTH
	b.box(Vector3(2.1, .26, .70), c.darkened(.25), p + Vector3(0, .24, .01))
	b.box(Vector3(2.1, .62, .20), c.darkened(.08), p + Vector3(0, .58, -.27), Vector3(-6, 0, 0))
	for k in [-1, 1]:
		b.box(Vector3(.22, .42, .74), c, p + Vector3(k * 1.05, .40, .02))
		b.box(Vector3(.26, .10, .78), c.lightened(.07), p + Vector3(k * 1.05, .64, .02))
		b.box(Vector3(.90, .17, .56), c.lightened(.05).darkened(r(0, .1)), p + Vector3(k * .465, .44, .07), Vector3(r(-2, 2), r(-2, 2), 0))
		b.box(Vector3(.88, .44, .15), c.lightened(.03).darkened(r(0, .1)), p + Vector3(k * .465, .68, -.15), Vector3(-12, 0, r(-2, 2)))
	b.box(Vector3(.40, .34, .13), Color(.34, .10, .08), p + Vector3(-.70, .66, .02), Vector3(-24, 14, 9))  # a cushion
	b.stuff = Bake.WOOD
	for x in [-1.0, 1.0]:
		for z in [-.28, .30]:
			b.box(Vector3(.08, .11, .08), WOOD.darkened(.4), p + Vector3(x, .055, z))
	b.stuff = -1


static func _low_table(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.WOOD
	b.box(Vector3(1.25, .06, .62), WOOD.lightened(.05), p + Vector3(0, .40, 0))
	b.box(Vector3(1.05, .04, .46), WOOD.darkened(.2), p + Vector3(0, .15, 0))
	for x in [-.56, .56]:
		for z in [-.25, .25]:
			b.box(Vector3(.07, .38, .07), WOOD.darkened(.2), p + Vector3(x, .19, z))
	b.stuff = Bake.CLOTH  # magazines, cards
	b.box(Vector3(.24, .014, .32), Color(.42, .12, .10), p + Vector3(-.32, .437, .02), Vector3(0, 17, 0))
	b.box(Vector3(.24, .014, .32), Color(.18, .28, .40), p + Vector3(-.27, .451, -.02), Vector3(0, -21, 0))
	for i in 5:
		b.box(Vector3(.075, .006, .11), Color(.66, .65, .60), p + Vector3(.08 + r(-.10, .10), .434 + i * .002, r(-.17, .17)), Vector3(0, r(0, 180), 0))
	b.stuff = Bake.GLAZE
	for q in [[.42, -.12, Color(.55, .52, .44)], [.50, .12, Color(.14, .26, .34)]]:
		b.cyl(.05, .045, .12, q[2], p + Vector3(q[0], .49, q[1]), Vector3.ZERO, 8)
		b.cyl(.04, .04, .006, Color(.06, .035, .02), p + Vector3(q[0], .548, q[1]), Vector3.ZERO, 8)
	b.stuff = -1


## an old set on its cabinet, still on, with nothing left to show
static func _tv(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.WOOD
	b.box(Vector3(1.5, .44, .54), WOOD.darkened(.05), p + Vector3(0, .28, 0))
	b.box(Vector3(1.56, .05, .60), WOOD.lightened(.06), p + Vector3(0, .52, 0))
	for k in [-1, 1]:
		b.box(Vector3(.68, .34, .03), WOOD.lightened(.02), p + Vector3(k * .37, .28, .28))
		b.box(Vector3(.05, .05, .03), IRON.lightened(.2), p + Vector3(k * .08, .30, .305))
	b.stuff = Bake.PAINT
	var c := Color(.10, .105, .115)
	b.box(Vector3(1.02, .76, .34), c, p + Vector3(0, .94, .06))
	b.box(Vector3(.70, .56, .24), c.darkened(.2), p + Vector3(0, .92, -.18))
	b.box(Vector3(.80, .62, .02), c.darkened(.6), p + Vector3(-.08, .95, .235))
	b.box(Vector3(.72, .54, .02), Color(.10, .15, .18), p + Vector3(-.08, .95, .245), Vector3.ZERO, true)
	for i in 34:  # snow
		var g := r(.16, .42)
		b.box(Vector3(r(.03, .12), .018, .01), Color(g * .85, g, g * 1.08), p + Vector3(-.08 + r(-.29, .29), .95 + r(-.24, .24), .254), Vector3.ZERO, true)
	b.stuff = Bake.STEEL
	for y in [1.14, 1.0]:
		b.cyl(.038, .038, .04, IRON.lightened(.15), p + Vector3(.42, y, .24), Vector3(90, 0, 0), 8)
	for k in [-1, 1]:  # its aerial
		b.limb(p + Vector3(0, 1.32, .02), p + Vector3(k * .30, 1.78, -.02), .010, .008, IRON.lightened(.25), 4)
	b.stuff = -1


## a man of plywood to shoot at
static func _target(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	b.box(Vector3(.74, .06, .10), IRON.darkened(.3), p + Vector3(0, .03, 0))
	for k in [-1, 1]:
		b.box(Vector3(.05, .72, .05), IRON.darkened(.1), p + Vector3(k * .22, .38, -.02))
	b.stuff = Bake.CLOTH
	b.box(Vector3(.80, 1.10, .035), Color(.60, .57, .47), p + Vector3(0, 1.22, .02), Vector3(-3, 0, 0))
	var ink := Color(.035, .04, .045)
	b.box(Vector3(.52, .56, .012), ink, p + Vector3(0, .99, .05), Vector3(-3, 0, 0))  # chest, shoulders, neck, head
	b.box(Vector3(.42, .12, .012), ink, p + Vector3(0, 1.31, .034), Vector3(-3, 0, 0))
	b.box(Vector3(.12, .10, .012), ink, p + Vector3(0, 1.41, .030), Vector3(-3, 0, 0))
	b.cyl(.125, .125, .012, ink, p + Vector3(0, 1.54, .026), Vector3(87, 0, 0), 12)
	b.cyl(.17, .17, .012, Color(.60, .57, .47), p + Vector3(0, 1.05, .054), Vector3(87, 0, 0), 14)
	b.cyl(.13, .13, .012, ink, p + Vector3(0, 1.05, .058), Vector3(87, 0, 0), 14)
	b.cyl(.05, .05, .012, Color(.55, .10, .07), p + Vector3(0, 1.05, .062), Vector3(87, 0, 0), 10)
	for i in _rng.randi_range(4, 8):
		b.cyl(.017, .017, .012, Color(.72, .60, .40), p + Vector3(r(-.24, .24), r(.80, 1.60), .060), Vector3(87, 0, 0), 5)
	b.stuff = -1


static func _plank_table(b: Bake, p: Vector3, wide: float, deep: float) -> void:
	b.stuff = Bake.WOOD
	var n := roundi(deep / .27)
	for i in n:
		b.box(Vector3(wide, .06, deep / n - .008), WOOD.lightened(.06).darkened(r(0, .12)), p + Vector3(0, .76, (i - (n - 1) / 2.0) * deep / n))
	b.stuff = Bake.STEEL
	b.box(Vector3(wide - .2, .06, deep - .2), IRON.darkened(.2), p + Vector3(0, .70, 0))
	for x in [-1, 1]:
		for z in [-1, 1]:
			b.box(Vector3(.07, .72, .07), IRON.darkened(.1), p + Vector3(x * (wide / 2 - .14), .36, z * (deep / 2 - .14)))
	b.stuff = -1


## `at`: on the table's top
static func _jam(b: Bake, at: Vector3, c: Color) -> void:
	b.stuff = Bake.GLAZE
	b.cyl(.085, .085, .15, c, at + Vector3(0, .078, 0), Vector3.ZERO, 10)
	b.cyl(.075, .085, .03, Color(.42, .46, .47), at + Vector3(0, .166, 0), Vector3.ZERO, 10)
	b.stuff = Bake.CLOTH
	b.box(Vector3(.11, .08, .012), Color(.66, .62, .50), at + Vector3(0, .08, .082))
	b.box(Vector3(.05, .035, .004), c, at + Vector3(0, .08, .090))
	b.stuff = Bake.PAINT
	b.cyl(.09, .09, .035, Color(.60, .14, .10), at + Vector3(0, .195, 0), Vector3.ZERO, 10)
	b.stuff = -1


static func _mug(b: Bake, at: Vector3, c: Color) -> void:
	b.stuff = Bake.GLAZE
	b.cyl(.062, .055, .13, c, at + Vector3(0, .066, 0), Vector3.ZERO, 10)
	b.cyl(.050, .050, .006, Color(.06, .035, .02), at + Vector3(0, .130, 0), Vector3.ZERO, 10)
	b.limb(at + Vector3(.06, .10, 0), at + Vector3(.105, .085, 0), .011, .011, c, 5)
	b.limb(at + Vector3(.105, .085, 0), at + Vector3(.06, .035, 0), .011, .011, c, 5)
	b.stuff = -1


## one of the four in the main hall. `which`: 1 has the bread, 1 and 3 a mug
static func _hall_table(b: Bake, p: Vector3, which: int) -> void:
	_plank_table(b, p, 2.0, 1.05)
	var top := p + Vector3(0, .79, 0)
	var jams: Array[Color] = [Color(.36, .03, .05), Color(.50, .22, .03), Color(.20, .04, .16), Color(.40, .05, .04)]
	_jam(b, top + Vector3([.42, -.20, .15, -.48][which - 1], 0, [-.12, .10, -.16, .05][which - 1]), jams[which - 1])
	if which == 1 or which == 3:
		_mug(b, top + Vector3(-.62 if which == 1 else .60, 0, .22 if which == 1 else .16), Color(.56, .54, .47) if which == 1 else Color(.16, .30, .40))
	if which != 1:
		if which == 2:  # a knife, left there
			b.stuff = Bake.STEEL
			b.box(Vector3(.20, .008, .025), Color(.50, .52, .54), top + Vector3(.12, .006, .16), Vector3(0, 24, 0))
			b.box(Vector3(.10, .016, .03), Color(.16, .12, .10), top + Vector3(-.015, .008, .222), Vector3(0, 24, 0))
			b.stuff = -1
		return
	# the bread: half of it is gone, what's left has turned
	var crust := Color(.42, .25, .11)
	var mould := Color(.24, .33, .22)
	b.stuff = Bake.WOOD
	b.box(Vector3(.78, .03, .44), WOOD.lightened(.18), top + Vector3(-.10, .015, .08), Vector3(0, 6, 0))
	b.stuff = Bake.EARTH
	b.ball(.20, crust, top + Vector3(-.26, .12, .06), Vector3(1.0, .72, .82), 10)
	b.ball(.20, crust.darkened(.06), top + Vector3(-.10, .13, .07), Vector3(.95, .78, .86), 10)
	for i in 5:  # bitten off: the crumb shows
		var way := Vector3(.075 + r(-.01, .02), .09 + r(-.05, .09), .07 + (i - 2) * .055)
		b.ball(.062, Color(.58, .50, .34).darkened(r(0, .15)), top + way, Vector3(.7, 1, 1), 7)
	for q in [[-.30, .235, .02, .070], [-.17, .27, .09, .085], [-.05, .25, .14, .060], [.085, .15, .05, .055], [.09, .09, .13, .045], [-.36, .15, .16, .050]]:
		b.ball(q[3], mould.lerp(Color(.50, .54, .46), r(0, .5)), top + Vector3(q[0], q[1], q[2]), Vector3(1, .35, 1), 7)
	b.box(Vector3(.045, .20, .24), Color(.56, .49, .33), top + Vector3(.21, .045, .05), Vector3(0, 12, 82))  # a slice
	b.ball(.055, mould, top + Vector3(.20, .075, .02), Vector3(1.2, .25, 1), 7)
	for i in 14:
		b.ball(r(.008, .02), crust.lightened(r(0, .25)), top + Vector3(r(.05, .50), .008 if i % 2 else .036, r(-.12, .34)), Vector3.ONE, 4)
	b.stuff = -1


static func _mess_chair(q: Bake, at: Vector3) -> void:
	q.stuff = Bake.STEEL
	for x in [-.19, .19]:
		q.limb(at + Vector3(x, 0, -.19), at + Vector3(x, .46, -.17), .018, .018, IRON.lightened(.12), 5)
		q.limb(at + Vector3(x, 0, .21), at + Vector3(x, .92, .20), .018, .018, IRON.lightened(.12), 5)
	q.stuff = Bake.PAINT
	q.box(Vector3(.44, .035, .42), Color(.34, .36, .33), at + Vector3(0, .47, 0))
	q.box(Vector3(.42, .22, .03), Color(.34, .36, .33), at + Vector3(0, .80, .19))


const FLESH := Color(.40, .085, .075)
const FAT := Color(.66, .55, .46)
const RIB := Color(.70, .63, .50)


## a carcass of the cool room, wrapped up and hung by a rope: the hind legs tied together, the loins, the ribs, and what's
## left of the neck and the forelegs. `which`: how big it is, and how much came through the cloth
static func _meat(b: Bake, floor_b: Bake, p: Vector3, which: int) -> void:
	var o := Bake.new()
	var cloth := Color(.62, .59, .52)
	var rope := Color(.33, .23, .12)
	var fat := 1.12 + .07 * (which - 1)
	# [height, half width, half depth, how far to the front]
	var body: Array = [[2.02, .20, .17, .0], [1.90, .33, .27, .0], [1.72, .38, .31, .0], [1.52, .33, .27, .02], [1.34, .31, .26, .03], [1.12, .38, .33, .05],
		[.90, .43, .38, .06], [.70, .41, .35, .05], [.54, .31, .27, .03], [.42, .19, .18, .03], [.27, .16, .15, .04], [.21, .06, .06, .04]]
	o.stuff = Bake.CLOTH
	_wrapped(o, body, 0.0, fat, cloth, which)
	for x in [-1, 1]:  # hind legs, up to the rope; forelegs, folded under the wrapping
		_wrapped(o, [[2.62, .045, .045, .0], [2.50, .075, .07, .0], [2.30, .085, .08, .0], [2.10, .14, .13, .0], [1.86, .19, .18, .0], [1.70, .10, .10, .0]], x, fat, cloth.lightened(.03), which + x)
		o.limb(Vector3(x * .30, .82, .20) * fat, Vector3(x * .23, .46, .30), .115, .070, cloth.darkened(.04), 9)
		o.ball(.075, cloth.darkened(.02), Vector3(x * .23, .45, .30), Vector3(1, .9, 1), 8)
	o.stuff = Bake.RUBBER  # what came through the cloth: flat stains, darker in their middle
	for i in 4 + which * 2:
		var k := i % 7
		var row: Array = body[[7, 8, 5, 9, 6, 2, 7][k]]
		var a: float = PI * ([.36, .62, .44, .52, .70, .58, .28][k] + r(-.05, .05))
		var h: float = row[0] + r(-.06, .06)
		var out := Vector3(cos(a), 0, sin(a))
		var at := Vector3(out.x * row[1] * fat, h, out.z * row[2] * fat + row[3])
		var size := r(.06, .115)
		var turn := Basis(Vector3.UP, atan2(out.x, out.z))
		for q in [[1.0, .62, .000], [.62, .15, .010]]:
			var c := Color(.25, .035, .03).lerp(cloth, q[1])
			var fan: Array[Vector3] = []
			for j in 9:
				var e := j * TAU / 8
				var far: float = size * q[0] * (1.0 + .25 * sin(e * 3.0 + i))
				fan.append(at + out * (.022 + q[2]) + turn * Vector3(cos(e) * far, sin(e) * far * 1.45, 0))
			for j in range(0, 8, 2):
				var part: Array[Vector3] = [at + out * (.022 + q[2]), fan[j], fan[j + 1], fan[j + 2]]
				o.face(part, out, c)
	o.stuff = Bake.CLOTH  # tied all along
	for i in [1, 3, 4, 5, 7, 8]:
		var row: Array = body[i]
		_flat_hoop(o, row[1] * fat * 1.035, row[2] / row[1], .017, rope, Vector3(0, row[0], row[3]), 16)
	for i in range(1, 8):  # and from one turn to the next
		var hi: Array = body[i]
		var lo: Array = body[i + 1]
		o.limb(Vector3(0, hi[0], hi[2] * fat * 1.035 + hi[3]), Vector3(0, lo[0], lo[2] * fat * 1.035 + lo[3]), .017, .017, rope, 5)
	for i in 4:  # round both feet, and up to the ceiling
		_flat_hoop(o, .125, .62, .026, rope.darkened(i % 2 * .15), Vector3(0, 2.44 + i * .045, 0), 10)
	for x in [-1, 1]:
		o.limb(Vector3(x * .10, 2.58, 0), Vector3(0, 2.76, 0), .024, .024, rope, 6)
	o.ball(.055, rope.darkened(.1), Vector3(0, 2.77, 0), Vector3(1, 1.1, 1), 7)
	for i in 8:  # its strands
		o.limb(Vector3(.012 if i % 2 else -.012, 2.76 + i * .055, 0), Vector3(-.012 if i % 2 else .012, 2.82 + i * .055, 0), .030, .030, rope.darkened(i % 2 * .18), 6)
	b.merge(o, Transform3D(Basis(Vector3.UP, deg_to_rad(r(-22, 22))), p))
	if which == 2:  # that one drips
		floor_b.stuff = Bake.GLAZE
		for i in 3:
			var k := r(.03, .08) if i else .11
			floor_b.cyl(k, k, .004, POOL, p + Vector3(r(-.14, .14) if i else 0.0, .011, r(-.10, .18)), Vector3(0, r(0, 360), 0), 9)
		floor_b.stuff = -1


## cloth drawn tight over `rows` of [height, half width, half depth, to the front]. `leg`: -1 or 1, one of the two hind legs
static func _wrapped(o: Bake, rows: Array, leg: float, fat: float, c: Color, seed_: int) -> void:
	var n := 14 if leg == 0.0 else 9
	var at := func(i: int, k: int) -> Vector3:
		var a := float(k % n) / n * TAU
		var fold := 1.0 + .035 * sin(a * 5.0 + i * 1.3 + seed_) + .02 * sin(a * 8.0 - i * 2.1)
		var off: float = leg * lerpf(.18, .055, clampf((rows[i][0] - 1.9) / .6, 0, 1))
		return Vector3(cos(a) * rows[i][1] * fat * fold + off, rows[i][0], sin(a) * rows[i][2] * fat * fold + rows[i][3])
	for i in rows.size() - 1:
		for k in n:
			var quad: Array[Vector3] = [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)]
			var a := (k + .5) / n * TAU
			var slope: float = (rows[i + 1][1] - rows[i][1]) / maxf(.05, rows[i][0] - rows[i + 1][0])
			o.face(quad, Vector3(cos(a), slope, sin(a)).normalized(), c.darkened(.08 * absf(sin(i * 1.7 + k * 2.3))))


## a long table of the smokers room: cups, ashtrays, packs
static func _smoke_table(b: Bake, p: Vector3, w: float) -> void:
	_mess_table(b, p, w, false)
	var top := p + Vector3(0, .757, 0)
	var cups: Array[Color] = [Color(.60, .58, .52), Color(.42, .14, .10), Color(.18, .28, .36), Color(.60, .58, .52)]
	for i in 3:
		_ashtray(b, top + Vector3((i - 1) * w * .30 + r(-.08, .08), 0, r(-.08, .08)))
	for i in 5:
		var at := top + Vector3((i - 2) * w * .205 + r(-.09, .09), 0, .25 if i % 2 else -.24)
		if _rng.randf() < .15:  # knocked over
			_at(b, at + Vector3(0, .06, 0), func(q: Bake) -> void: q.stuff = Bake.GLAZE; q.cyl(.062, .055, .13, cups[i % 4], Vector3.ZERO, Vector3(90, 0, 0), 10), r(0, 360))
			b.stuff = Bake.GLAZE
			b.cyl(.13, .13, .004, Color(.08, .045, .02), at + Vector3(.12, .003, .02), Vector3.ZERO, 10)
		else:
			_mug(b, at, cups[i % 4])
	b.stuff = Bake.PAINT
	for i in 2:  # a pack, its lid open
		var at := top + Vector3(r(-w * .4, w * .4), .015, (.12 if i else -.10))
		var turn := r(0, 180)
		b.box(Vector3(.12, .03, .17), Color(.58, .55, .48) if i else Color(.44, .08, .07), at, Vector3(0, turn, 0))
		b.box(Vector3(.122, .032, .05), Color(.44, .08, .07) if i else Color(.60, .57, .50), at, Vector3(0, turn, 0))
	b.stuff = -1


static func _ashtray(b: Bake, at: Vector3) -> void:
	b.stuff = Bake.GLAZE
	b.cyl(.155, .12, .05, Color(.22, .27, .28), at + Vector3(0, .025, 0), Vector3.ZERO, 12)
	b.cyl(.125, .125, .006, Color(.10, .10, .10), at + Vector3(0, .051, 0), Vector3.ZERO, 12)
	b.stuff = Bake.CLOTH
	for i in 4:
		b.ball(r(.025, .045), Color(.30, .29, .28).darkened(r(0, .4)), at + Vector3(r(-.06, .06), .055, r(-.06, .06)), Vector3(1.2, .5, 1), 6)
	for i in 6:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.05 + r(-.3, .3))
		var from := at + way * r(.02, .05) + Vector3(0, .062, 0)
		var to := at + way * r(.13, .18) + Vector3(0, .078, 0)
		b.limb(from, from.lerp(to, .55), .012, .012, Color(.66, .64, .58), 5)
		b.limb(from.lerp(to, .55), to, .0125, .0125, Color(.60, .36, .14), 5)
	b.stuff = -1


static func _round_top(b: Bake, p: Vector3, wide: float, c: Color) -> void:
	b.stuff = Bake.STEEL
	b.cyl(.42, .46, .06, IRON.darkened(.2), p + Vector3(0, .03, 0), Vector3.ZERO, 14)
	b.cyl(.08, .10, .70, IRON.darkened(.1), p + Vector3(0, .36, 0), Vector3.ZERO, 9)
	b.stuff = Bake.WOOD
	b.cyl(wide, wide - .03, .07, c, p + Vector3(0, .745, 0), Vector3.ZERO, 24)
	b.stuff = -1


## the hall's round table: a cheese board and a bowl of fruit that nobody cleared away
static func _rotten_table(b: Bake, p: Vector3) -> void:
	_round_top(b, p, 1.02, WOOD.lightened(.10))
	var top := p + Vector3(0, .782, 0)
	var mould := Color(.27, .38, .27)
	var grey := Color(.48, .52, .45)
	b.stuff = Bake.WOOD
	b.cyl(.50, .50, .035, WOOD.lightened(.26), top + Vector3(-.38, .018, .12), Vector3.ZERO, 18)
	b.stuff = Bake.RUBBER
	var rind := Color(.50, .30, .08)
	var paste := Color(.62, .48, .17)
	var wheel := top + Vector3(-.50, .115, .02)  # a wheel, a quarter of it gone
	for i in 9:
		var a := (i + .5) * PI / 6.0 + .5
		_slice(b, wheel, a, PI / 6.0, .27, .16, rind, paste)
	for q in [[-.12, -.10, .075], [.02, -.17, .055], [-.17, .06, .06], [-.03, .02, .045]]:
		b.ball(q[2], mould.lerp(grey, r(0, .6)), wheel + Vector3(q[0], .082, q[1]), Vector3(1, .28, 1), 8)
	_slice(b, top + Vector3(-.22, .10, .30), 2.2, .75, .34, .13, Color(.60, .57, .48), Color(.62, .60, .50))  # a blue one
	for i in 6:
		b.ball(r(.012, .024), Color(.12, .22, .30), top + Vector3(-.31 + r(-.09, .06), .167, .43 + r(-.10, .04)), Vector3(1, .4, 1), 5)
	b.cyl(.13, .14, .07, Color(.66, .63, .54), top + Vector3(-.12, .07, -.10), Vector3.ZERO, 12)  # one that ran
	b.cyl(.17, .20, .012, Color(.62, .56, .38), top + Vector3(-.09, .042, -.06), Vector3.ZERO, 12)
	b.ball(.07, grey, top + Vector3(-.13, .107, -.11), Vector3(1, .3, 1), 7)
	b.stuff = Bake.STEEL
	b.box(Vector3(.24, .008, .035), Color(.52, .54, .56), top + Vector3(-.46, .042, .46), Vector3(0, 18, 0))
	b.box(Vector3(.13, .022, .032), Color(.16, .10, .07), top + Vector3(-.64, .045, .515), Vector3(0, 18, 0))
	b.stuff = Bake.GLAZE  # the bowl
	var bowl := top + Vector3(.42, 0, -.20)
	b.cyl(.36, .20, .15, Color(.46, .47, .44), bowl + Vector3(0, .075, 0), Vector3.ZERO, 16)
	b.stuff = Bake.RUBBER
	for q in [[-.15, .17, .04, .115, Color(.30, .13, .05)], [.09, .18, .13, .11, Color(.24, .20, .06)], [.15, .17, -.10, .11, Color(.42, .20, .05)],
			[-.06, .18, -.16, .105, Color(.26, .06, .05)], [.01, .27, .0, .11, Color(.34, .10, .06)]]:
		var at := bowl + Vector3(q[0], q[1], q[2])
		b.ball(q[3], q[4], at, Vector3(1, .86, 1), 9)
		b.ball(q[3] * .62, mould.lerp(grey, r(0, .8)), at + Vector3(r(-.03, .03), q[3] * .52, r(0, .05)), Vector3(1, .5, 1), 7)
		b.limb(at + Vector3(0, q[3] * .8, 0), at + Vector3(.02, q[3] * 1.15, 0), .009, .007, Color(.10, .07, .04), 4)
	for k in 3:  # bananas gone black
		var o := top + Vector3(.30 + k * .075, .045, .42 - k * .02)
		for i in 5:
			var a0 := i / 5.0
			var a1 := (i + 1) / 5.0
			b.limb(o + Vector3(sin(a0 * PI) * .10, 0, a0 * .38 - .19), o + Vector3(sin(a1 * PI) * .10, 0, a1 * .38 - .19), .042 if i else .02, .042 if i < 4 else .014, Color(.13, .09, .035) if (i + k) % 3 else Color(.40, .29, .06), 7)
	for i in 13:  # grapes, some of them on the wood
		b.ball(.032, Color(.17, .08, .17).lerp(grey, r(0, .45)), top + Vector3(.70 + r(-.11, .11), .03 + (.045 if i % 3 == 0 else 0.0), .16 + r(-.12, .12)), Vector3.ONE, 6)
	b.stuff = Bake.GLAZE
	for q in [[.36, .10, .13], [.62, .30, .10], [-.02, -.06, .09]]:  # what ran out of it all
		b.cyl(q[2], q[2], .003, Color(.10, .07, .03), top + Vector3(q[0], .002, q[1]), Vector3.ZERO, 10)
	b.stuff = Bake.PLAIN
	for i in 12:  # flies
		b.ball(.011, Color(.02, .02, .025), top + Vector3(r(-.7, .8), r(.02, .42), r(-.5, .5)), Vector3(1.4, .8, 1), 4)
	b.stuff = -1


## a piece of a round cheese: `a` the middle of its angle
static func _slice(b: Bake, at: Vector3, a: float, wide: float, far: float, tall: float, rind: Color, paste: Color) -> void:
	var up := Vector3(0, tall / 2, 0)
	var l := Vector3(cos(a - wide / 2), 0, sin(a - wide / 2)) * far
	var m := Vector3(cos(a), 0, sin(a)) * far * 1.02
	var q := Vector3(cos(a + wide / 2), 0, sin(a + wide / 2)) * far
	b.face([at + up, at + l + up, at + m + up, at + q + up], Vector3.UP, paste.lerp(rind, .35))
	b.face([at + l - up, at + m - up, at + m + up, at + l + up], (l + m).normalized(), rind)
	b.face([at + m - up, at + q - up, at + q + up, at + m + up], (q + m).normalized(), rind)
	b.face([at - up, at + l - up, at + l + up, at + up], Vector3(l.z, 0, -l.x).normalized(), paste)
	b.face([at - up, at + q - up, at + q + up, at + up], Vector3(-q.z, 0, q.x).normalized(), paste)


## the poker room: a hand nobody finished
static func _poker_table(b: Bake, p: Vector3) -> void:
	_round_top(b, p, 1.22, Color(.20, .10, .05))
	var top := p + Vector3(0, .782, 0)
	b.stuff = Bake.WOOD
	_flat_hoop(b, 1.14, 1.0, .065, Color(.24, .12, .06), top + Vector3(0, .005, 0), 26)
	b.stuff = Bake.CLOTH
	b.cyl(1.08, 1.08, .012, Color(.035, .20, .10), top + Vector3(0, .006, 0), Vector3.ZERO, 26)
	_flat_hoop(b, .62, 1.0, .006, Color(.45, .40, .20), top + Vector3(0, .012, 0), 26)
	for i in 5:  # on the table: three turned up, two to come
		_card(b, top + Vector3((i - 2) * .185, .016, -.06), r(-5, 5), i < 3, i)
	var chips: Array[Color] = [Color(.48, .07, .06), Color(.08, .15, .42), Color(.62, .60, .54), Color(.06, .06, .07)]
	for i in 26:  # the pot: chips and coins, thrown in
		var at := top + Vector3(r(-.34, .34), .018 + (i % 5) * .008, .25 + r(-.11, .13))
		_coin(b, at, i % 2 == 0, chips[i % 4], Vector3(r(-10, 10), 0, r(-10, 10)))
	for s in 6:  # each seat: two cards, a few piles
		var a := (s + .5) * TAU / 6.0
		var way := Vector3(sin(a), 0, cos(a))
		var side := Vector3(way.z, 0, -way.x)
		var shown := s == 1 or s == 4
		for k in 2:
			_card(b, top + way * .88 + side * (k * .15 - .19) + Vector3(0, .016 + k * .002, 0), rad_to_deg(a) + r(-9, 9), shown, s + k)
		for k in 2 + s % 2:
			var high: int = [6, 3, 8, 4, 2, 5][(s + k * 2) % 6]
			for i in high:
				_coin(b, top + way * (.84 - .10 * (k % 2)) + side * (.13 + k * .10) + Vector3(r(-.006, .006), .020 + i * .017, r(-.006, .006)), (s + k) % 3 == 0, chips[(s + k) % 4], Vector3.ZERO)
	b.stuff = Bake.GLAZE  # two glasses, a bottle
	for q in [Vector3(-.70, 0, -.42), Vector3(.45, 0, .80)]:
		b.cyl(.055, .048, .12, Color(.30, .36, .37), top + q + Vector3(0, .07, 0), Vector3.ZERO, 10)
		b.cyl(.047, .047, .006, Color(.38, .17, .03), top + q + Vector3(0, .131, 0), Vector3.ZERO, 10)
	var bottle := top + Vector3(.16, 0, -.62)
	b.cyl(.075, .075, .26, Color(.16, .075, .02), bottle + Vector3(0, .13, 0), Vector3.ZERO, 11)
	b.cyl(.026, .070, .08, Color(.16, .075, .02), bottle + Vector3(0, .30, 0), Vector3.ZERO, 11)
	b.cyl(.026, .026, .10, Color(.05, .04, .03), bottle + Vector3(0, .38, 0), Vector3.ZERO, 8)
	b.cyl(.077, .077, .12, Color(.55, .48, .32), bottle + Vector3(0, .14, 0), Vector3.ZERO, 11)
	b.stuff = -1
	_ashtray(b, top + Vector3(-.42, .012, -.52))


## the carpet at the way in, worn by everyone who came to eat
const LETTERS := {"W": ["#...#", "#...#", "#.#.#", "##.##", "#...#"], "E": ["####", "#...", "###.", "#...", "####"], "L": ["#...", "#...", "#...", "#...", "####"],
	"C": [".###", "#...", "#...", "#...", ".###"], "O": [".##.", "#..#", "#..#", "#..#", ".##."], "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"]}

static func _welcome(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.CLOTH
	var gold := Color(.58, .43, .16)
	var pile := Color(.10, .15, .13)
	b.box(Vector3(2.74, .022, 1.50), pile.darkened(.35), p + Vector3(0, .011, 0))
	b.box(Vector3(2.62, .026, 1.38), gold.darkened(.12), p + Vector3(0, .012, 0))
	b.box(Vector3(2.52, .030, 1.28), pile, p + Vector3(0, .013, 0))
	b.box(Vector3(1.50, .032, .74), pile.lightened(.03), p + Vector3(0, .013, 0))
	for side in [-1, 1]:  # the fringe
		for i in 30:
			b.box(Vector3(.10, .010, .022), Color(.52, .47, .34).darkened(r(0, .3)), p + Vector3(side * 1.40, .008, -.70 + i * .0483), Vector3(0, r(-14, 14), 0))
	var x := -1.08
	for ch in "WELCOME":
		var rows: Array = LETTERS[ch]
		for j in 5:
			var from := -1
			for i in str(rows[j]).length() + 1:  # one box for each run along a row
				var on: bool = i < str(rows[j]).length() and rows[j][i] == "#"
				if on and from < 0:
					from = i
				elif not on and from >= 0:
					b.box(Vector3((i - from) * .06, .034, .121), gold.darkened(r(0, .14)), p + Vector3(x + (from + i) * .03, .0135, (j - 2) * .12))
					from = -1
		x += (str(rows[0]).length() + 1) * .06
	for side in [-1, 1]:  # a line over the word, one under
		b.box(Vector3(1.7, .034, .022), gold.darkened(.1), p + Vector3(0, .0135, side * .45))
	b.stuff = -1


# ------------------------------------------------------------------ the Laboratory's front office

## five seats on a beam. Their backs are to the south
static func _wait_seats(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	b.box(Vector3(3.30, .06, .08), IRON.lightened(.10), p + Vector3(0, .36, .02))
	for x in [-1.25, 1.25]:
		b.box(Vector3(.06, .36, .06), IRON.lightened(.05), p + Vector3(x, .18, .02))
		b.box(Vector3(.07, .04, .56), IRON.lightened(.05), p + Vector3(x, .02, .02))
	var shell := Color(.11, .25, .35)
	for i in 5:
		var at := p + Vector3((i - 2) * .66, 0, 0)
		var c := shell.darkened(r(0, .12))
		b.stuff = Bake.PAINT
		b.box(Vector3(.56, .045, .48), c, at + Vector3(0, .43, -.05), Vector3(4, 0, 0))
		b.box(Vector3(.56, .05, .06), c.lightened(.05), at + Vector3(0, .425, -.28))
		b.box(Vector3(.54, .46, .045), c, at + Vector3(0, .68, .22), Vector3(12, 0, 0))
		for x in [-.27, .27]:
			b.box(Vector3(.035, .09, .44), c.darkened(.12), at + Vector3(x, .47, -.04))
	b.stuff = Bake.CLOTH
	if _rng.randf() < .4:  # a form left behind
		_at(b, p + Vector3((_rng.randi() % 5 - 2) * .66, .462, -.05), func(q: Bake) -> void: _sheet(q, _rng.randi() % 7, Color(.14, .15, .20)), r(-40, 40))
	b.stuff = -1


const SEGMENTS := {0: "abcdef", 1: "bc", 2: "abged", 3: "abgcd", 4: "fgbc", 5: "afgcd", 6: "afgedc", 7: "abc", 8: "abcdefg", 9: "abcdfg"}


## glowing digits, facing the south; `h`: how tall
static func _digits(b: Bake, text: String, at: Vector3, h: float, c: Color) -> void:
	var w := h * .5
	var t := h * .12
	for i in text.length():
		var o := at + Vector3((i - (text.length() - 1) / 2.0) * h * .78, 0, 0)
		for k: String in SEGMENTS[int(text[i])]:
			var flat := k in "agd"
			var way: Vector3 = {"a": Vector3(0, h / 2, 0), "g": Vector3.ZERO, "d": Vector3(0, -h / 2, 0), "b": Vector3(w / 2, h / 4, 0), "c": Vector3(w / 2, -h / 4, 0),
				"e": Vector3(-w / 2, -h / 4, 0), "f": Vector3(-w / 2, h / 4, 0)}[k]
			b.box(Vector3(w - t if flat else t, t if flat else h / 2 - t * .6, .012), c, o + way, Vector3.ZERO, true)


## who's next, and at which counter
static func _number_board(b: Bake, p: Vector3, number: int) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(1.70, .66, .10), Color(.16, .18, .19), p)
	b.box(Vector3(1.58, .54, .11), Color(.02, .022, .025), p)
	_digits(b, "%03d" % number, p + Vector3(-.36, 0, .065), .32, Color(1, .22, .12))
	b.box(Vector3(.10, .04, .012), Color(1, .22, .12), p + Vector3(.22, 0, .065), Vector3.ZERO, true)
	_digits(b, str(number % 4 + 1), p + Vector3(.52, 0, .065), .32, Color(.35, 1, .45))
	b.stuff = -1


## a counter of the front office: the clerk's side is north
static func _counter_desk(b: Bake, p: Vector3, number: int) -> void:
	var wood := Color(.30, .19, .10)
	b.stuff = Bake.WOOD
	b.box(Vector3(3.98, .98, .10), wood, p + Vector3(0, .49, .30))
	for i in 5:
		b.box(Vector3(.70, .66, .03), wood.lightened(.05), p + Vector3((i - 2) * .79, .52, .36))
	b.stuff = Bake.PAINT
	b.box(Vector3(3.98, .12, .14), Color(.10, .22, .17), p + Vector3(0, .06, .31))
	b.box(Vector3(3.98, .06, .86), Color(.50, .52, .50), p + Vector3(0, 1.0, .02))  # the top
	for x in [-1.95, 1.95]:
		b.box(Vector3(.08, .98, .70), wood.darkened(.15), p + Vector3(x, .49, -.03))
	b.stuff = Bake.STEEL  # its glass, open at the bottom
	for x in [-1.93, -.66, .66, 1.93]:
		b.box(Vector3(.045, .82, .045), Color(.45, .47, .48), p + Vector3(x, 1.44, .22))
	b.box(Vector3(3.92, .05, .06), Color(.45, .47, .48), p + Vector3(0, 1.86, .22))
	b.stuff = Bake.GLAZE
	for x in [-1.30, 0.0, 1.30]:
		b.box(Vector3(1.22, .035, .02), Color(.42, .55, .56), p + Vector3(x, 1.27, .22))  # only its edges show
		b.box(Vector3(.05, .5, .012), Color(.34, .44, .46), p + Vector3(x + .36, 1.56, .22), Vector3(0, 0, -28))
	b.stuff = Bake.PAINT
	b.box(Vector3(.62, .42, .10), Color(.08, .20, .15), p + Vector3(0, 2.10, .22))  # its number
	_digits(b, str(number), p + Vector3(0, 2.10, .278), .26, Color(.85, 1, .90))
	var top := p + Vector3(0, 1.035, 0)
	_at(b, top + Vector3(-.95, 0, -.10), func(q: Bake) -> void:  # the clerk's screen, seen from behind
		q.stuff = Bake.PLAIN
		q.box(Vector3(.50, .36, .05), Color(.11, .12, .13), Vector3(0, .30, 0))
		q.box(Vector3(.20, .12, .06), Color(.17, .18, .19), Vector3(0, .28, .02))
		q.cyl(.03, .10, .12, Color(.11, .12, .13), Vector3(0, .06, 0), Vector3.ZERO, 8), r(-18, 18))
	var ink := Color(.14, .15, .20)
	for i in 5:
		_at(b, top + Vector3(r(-.35, 1.6), .006 + i * .003, r(-.22, .08)), func(q: Bake) -> void: _sheet(q, i + number * 3, ink), r(-35, 35))
	b.stuff = Bake.WOOD  # a stamp on its pad
	b.box(Vector3(.20, .03, .14), Color(.10, .03, .04), top + Vector3(.45, .015, -.12))
	b.cyl(.022, .04, .11, Color(.30, .15, .07), top + Vector3(.50, .08, -.10), Vector3(0, 0, r(-8, 8)), 8)
	if number == 3:  # closed
		b.stuff = Bake.PAINT
		b.box(Vector3(.60, .22, .03), Color(.60, .10, .08), top + Vector3(.05, .14, .32), Vector3(-10, 0, 0))
		b.box(Vector3(.44, .05, .032), Color(.72, .70, .64), top + Vector3(.05, .142, .322), Vector3(-10, 0, 0))
	b.stuff = -1


## posts and the belts between them
static func _queue(b: Bake, p: Vector3, w: float) -> void:
	var n := maxi(1, roundi(w / 1.75))
	for i in n + 1:
		var at := p + Vector3(-w / 2 + w * i / n, 0, 0)
		b.stuff = Bake.STEEL
		b.cyl(.13, .17, .05, Color(.36, .37, .38), at + Vector3(0, .025, 0), Vector3.ZERO, 12)
		b.cyl(.035, .035, .90, Color(.50, .51, .52), at + Vector3(0, .48, 0), Vector3.ZERO, 9)
		b.cyl(.055, .055, .13, Color(.10, .11, .12), at + Vector3(0, .93, 0), Vector3.ZERO, 9)
		if i < n:
			b.stuff = Bake.CLOTH
			var step := w / n
			for k in 6:  # it sags a little
				var y0 := .93 - .07 * sin(k / 6.0 * PI)
				var y1 := .93 - .07 * sin((k + 1) / 6.0 * PI)
				b.box(Vector3(step / 6 + .01, .075, .012), Color(.44, .06, .07), at + Vector3(step * (k + .5) / 6, (y0 + y1) / 2, 0), Vector3(0, 0, rad_to_deg(atan2(y1 - y0, step / 6))))
	b.stuff = -1


## where one takes a number
static func _ticket(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(.44, .06, .40), Color(.15, .16, .17), p + Vector3(0, .03, 0))
	b.box(Vector3(.20, .86, .16), Color(.36, .40, .41), p + Vector3(0, .46, 0))
	b.box(Vector3(.46, .46, .24), Color(.12, .30, .23), p + Vector3(0, 1.08, 0), Vector3(-14, 0, 0))
	b.box(Vector3(.34, .18, .02), Color(.35, .85, .60), p + Vector3(0, 1.17, .115), Vector3(-14, 0, 0), true)
	b.box(Vector3(.16, .03, .03), Color(.03, .03, .03), p + Vector3(0, .96, .15), Vector3(-14, 0, 0))
	b.stuff = Bake.CLOTH
	b.box(Vector3(.12, .14, .006), Color(.70, .68, .61), p + Vector3(.01, .89, .185), Vector3(-24, 0, 4))
	b.stuff = -1


## nobody waters it
static func _plant(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STONE
	b.cyl(.27, .20, .40, Color(.33, .31, .28), p + Vector3(0, .20, 0), Vector3.ZERO, 12)
	b.stuff = Bake.EARTH
	b.cyl(.23, .23, .02, Color(.09, .065, .045), p + Vector3(0, .40, 0), Vector3.ZERO, 12)
	b.stuff = Bake.CLOTH
	for i in 11:
		var a := i * TAU / 11 + r(-.2, .2)
		var way := Vector3(cos(a), 0, sin(a))
		var high := r(.75, 1.25)
		var far := r(.26, .46)
		var c := Color(.13, .20, .08).lerp(Color(.30, .22, .09), r(0, 1))
		var mid := p + Vector3(0, high, 0) + way * far * .55
		b.limb(p + Vector3(0, .40, 0), mid, .016, .034, c, 4)
		b.limb(mid, p + Vector3(0, high - r(.15, .45), 0) + way * far, .034, .006, c.darkened(.1), 4)
	b.stuff = -1


static func _paper_desk(b: Bake, p: Vector3) -> void:
	var c := Color(.27, .16, .08)
	b.stuff = Bake.WOOD
	b.box(Vector3(1.90, .06, .86), c.lightened(.08), p + Vector3(0, .80, 0))
	b.box(Vector3(1.7, .5, .04), c.darkened(.25), p + Vector3(0, .5, -.28))
	for x in [-.62, .62]:
		_drawers(b, p + Vector3(x, 0, 0), .52, 3, .76, c)
	var top := p + Vector3(0, .835, 0)
	var ink := Color(.14, .15, .20)
	var spots := [[-.72, -.18, 14], [-.50, .16, -22], [-.18, -.12, 6], [.02, .20, 31], [.28, -.02, -12], [.52, .20, 9], [.74, -.10, -34], [-.36, .02, 58], [.12, -.22, -5]]
	for i in spots.size():
		var q: Array = spots[i]
		_at(b, top + Vector3(q[0], .003 + i * .0024, q[1]), func(o: Bake) -> void: _sheet(o, i, ink), q[2] + r(-6, 6))
	b.stuff = Bake.CLOTH
	for i in 9:  # and a pile of them
		b.box(Vector3(.25, .012, .33), Color(.68, .66, .58).darkened(r(0, .12)), top + Vector3(.76, .03 + i * .012, -.20), Vector3(0, r(-7, 7), 0))
	_mug(b, top + Vector3(-.80, .004, .24), Color(.18, .28, .36))
	b.stuff = Bake.STEEL  # its lamp
	b.cyl(.10, .12, .04, IRON, top + Vector3(-.80, .02, -.26), Vector3.ZERO, 9)
	b.limb(top + Vector3(-.80, .03, -.26), top + Vector3(-.86, .34, -.28), .014, .014, IRON.lightened(.2), 5)
	b.limb(top + Vector3(-.86, .34, -.28), top + Vector3(-.58, .46, -.20), .014, .014, IRON.lightened(.2), 5)
	b.stuff = Bake.PAINT
	b.cyl(.045, .13, .13, Color(.10, .26, .18), top + Vector3(-.54, .42, -.18), Vector3(0, 0, 25), 9)
	b.stuff = -1


# ------------------------------------------------------------------ the operation room

const CLINIC := Color(.58, .62, .62)


static func _med_cabinet(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(1.46, .80, .44), CLINIC, p + Vector3(0, .40, 0))
	for x in [-.36, .36]:
		b.box(Vector3(.66, .66, .03), CLINIC.lightened(.10), p + Vector3(x, .41, .225))
		b.box(Vector3(.03, .20, .05), Color(.35, .38, .40), p + Vector3(x * .22, .50, .25))
	b.box(Vector3(1.46, 1.10, .04), CLINIC.darkened(.3), p + Vector3(0, 1.36, -.20))
	for x in [-.71, 0.0, .71]:
		b.box(Vector3(.045, 1.10, .40), CLINIC, p + Vector3(x, 1.36, 0))
	b.box(Vector3(1.50, .06, .46), CLINIC.lightened(.05), p + Vector3(0, 1.93, 0))
	var glass: Array[Color] = [Color(.40, .20, .07), Color(.55, .60, .58), Color(.12, .32, .42), Color(.50, .12, .10), Color(.20, .42, .28)]
	for row in 3:
		b.stuff = Bake.PAINT
		b.box(Vector3(1.42, .025, .38), CLINIC.lightened(.05), p + Vector3(0, .83 + row * .36, 0))
		for i in 9:
			if _rng.randf() < .2:
				continue
			var x := -.62 + i * .155
			b.stuff = Bake.GLAZE
			var tall := r(.13, .22)
			if absf(x) > .05:
				b.cyl(.042, .046, tall, glass[_rng.randi() % 5], p + Vector3(x, .845 + row * .36 + tall / 2, r(-.02, .09)), Vector3.ZERO, 7)
				b.cyl(.026, .026, .03, Color(.68, .67, .62), p + Vector3(x, .86 + row * .36 + tall, .04), Vector3.ZERO, 6)
	b.stuff = Bake.PLAIN
	for q in [Vector3(.24, .07, .02), Vector3(.07, .24, .02)]:
		b.box(q, Color(.62, .06, .06), p + Vector3(-.36, .44, .245))
	b.stuff = -1


## what's left of a heartbeat
static func _heart_monitor(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	for i in 5:
		var a := i * TAU / 5
		b.limb(p + Vector3(0, .10, 0), p + Vector3(cos(a) * .26, .06, sin(a) * .26), .020, .016, IRON.lightened(.2), 5)
		b.ball(.035, Color(.05, .05, .055), p + Vector3(cos(a) * .26, .035, sin(a) * .26), Vector3.ONE, 6)
	b.cyl(.025, .025, 1.05, IRON.lightened(.25), p + Vector3(0, .60, 0), Vector3.ZERO, 8)
	b.box(Vector3(.34, .03, .26), CLINIC, p + Vector3(0, .78, .03))
	b.stuff = Bake.PAINT
	b.box(Vector3(.80, .60, .20), CLINIC, p + Vector3(0, 1.36, 0), Vector3(-10, 0, 0))
	_at(b, p + Vector3(0, 1.36, 0), func(o: Bake) -> void:
		var q := Bake.new()
		q.stuff = Bake.GLAZE
		q.box(Vector3(.70, .46, .02), Color(.012, .022, .022), Vector3(0, .03, .105))
		q.stuff = Bake.PLAIN
		var green := Color(.25, 1.0, .40)
		var beat := [[-.33, 0], [-.22, 0], [-.19, .03], [-.16, 0], [-.13, -.03], [-.10, .15], [-.06, -.07], [-.03, 0], [.03, .035], [.07, 0], [.18, 0]]
		for i in beat.size() - 1:
			_stroke(q, Vector2(beat[i][0], .12 + beat[i][1]), Vector2(beat[i + 1][0], .12 + beat[i + 1][1]), .120, .014, green, true)
		for i in 14:
			_stroke(q, Vector2(-.33 + i * .036, -.03 + .03 * sin(i * 1.5)), Vector2(-.294 + i * .036, -.03 + .03 * sin((i + 1) * 1.5)), .120, .010, Color(.35, .75, 1.0), true)
		_stroke(q, Vector2(-.33, -.14), Vector2(.18, -.14), .120, .010, Color(1.0, .75, .25), true)  # flat
		_digits(q, "41", Vector3(.265, .16, .120), .10, green)
		_digits(q, "86", Vector3(.265, .01, .120), .08, Color(.35, .75, 1.0))
		_digits(q, "0", Vector3(.265, -.13, .120), .08, Color(1.0, .75, .25))
		for i in 5:
			q.cyl(.018, .018, .02, Color(.62, .10, .08) if i == 0 else Color(.30, .33, .34), Vector3(-.28 + i * .10, -.245, .108), Vector3(90, 0, 0), 7)
		o.merge(q, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10)), Vector3.ZERO)))
	b.stuff = Bake.RUBBER  # its wires, to the table
	var from := p + Vector3(.30, 1.12, .08)
	for i in 3:
		var to := p + Vector3(1.15 + i * .12, .84, .72 + i * .07)
		var mid := from.lerp(to, .5) - Vector3(0, .28 + i * .05, 0)
		b.limb(from, mid, .010, .010, [Color(.55, .08, .07), Color(.06, .06, .07), Color(.10, .30, .16)][i], 4)
		b.limb(mid, to, .010, .010, [Color(.55, .08, .07), Color(.06, .06, .07), Color(.10, .30, .16)][i], 4)
	b.stuff = -1


## the one that puts people to sleep: drawers, bellows, two bottles of gas, a mask at the end of its hose
static func _med_cart(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(.74, .72, .54), CLINIC, p + Vector3(0, .46, 0))
	for i in 3:
		b.box(Vector3(.66, .19, .03), CLINIC.lightened(.10), p + Vector3(0, .24 + i * .22, .275))
		b.box(Vector3(.24, .025, .03), Color(.32, .35, .37), p + Vector3(0, .29 + i * .22, .30))
	b.box(Vector3(.80, .04, .60), Color(.34, .40, .42), p + Vector3(0, .84, 0))
	b.box(Vector3(.70, .56, .22), CLINIC.darkened(.08), p + Vector3(0, 1.14, -.16))
	b.stuff = Bake.GLAZE
	for x in [-.20, .04]:  # dials
		b.cyl(.085, .085, .03, Color(.70, .69, .63), p + Vector3(x, 1.26, -.04), Vector3(90, 0, 0), 12)
		b.box(Vector3(.012, .07, .01), Color(.55, .06, .05), p + Vector3(x + .01, 1.28, -.02), Vector3(0, 0, r(-60, 60)))
	b.cyl(.10, .10, .26, Color(.36, .46, .48), p + Vector3(.22, 1.00, .10), Vector3.ZERO, 12)
	b.stuff = Bake.RUBBER
	for i in 5:
		b.cyl(.085, .085, .022, Color(.07, .07, .075), p + Vector3(.22, .90 + i * .036, .10), Vector3.ZERO, 12)
	b.stuff = Bake.STEEL
	for q in [[-.46, Color(.10, .30, .18)], [.46, Color(.14, .22, .44)]]:
		b.cyl(.095, .095, .74, q[1], p + Vector3(q[0], .46, -.12), Vector3.ZERO, 11)
		b.ball(.095, q[1], p + Vector3(q[0], .83, -.12), Vector3(1, .7, 1), 10)
		b.cyl(.03, .03, .09, Color(.60, .47, .20), p + Vector3(q[0], .92, -.12), Vector3.ZERO, 7)
	for x in [-.30, .30]:
		for z in [-.20, .20]:
			b.ball(.05, Color(.05, .05, .055), p + Vector3(x, .05, z), Vector3.ONE, 6)
	b.stuff = Bake.RUBBER
	var last := p + Vector3(.30, 1.02, .12)
	for i in 8:
		var k := (i + 1) / 8.0
		var next := p + Vector3(.30 + .62 * k, 1.02 - .16 * k - .22 * sin(k * PI), .12 + .16 * k)
		b.limb(last, next, .026, .026, Color(.13, .17, .19), 6)
		last = next
	b.cyl(.04, .085, .08, Color(.13, .17, .19), last, Vector3(20, 0, 60), 9)
	b.stuff = -1


static func _iv_stand(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	for i in 5:
		var a := i * TAU / 5 + .3
		b.limb(p + Vector3(0, .09, 0), p + Vector3(cos(a) * .24, .05, sin(a) * .24), .018, .014, IRON.lightened(.25), 5)
	b.cyl(.017, .017, 1.80, Color(.55, .57, .58), p + Vector3(0, .98, 0), Vector3.ZERO, 7)
	b.limb(p + Vector3(-.17, 1.90, 0), p + Vector3(.17, 1.90, 0), .012, .012, Color(.55, .57, .58), 5)
	b.stuff = Bake.GLAZE
	b.box(Vector3(.19, .30, .06), Color(.36, .035, .035), p + Vector3(-.15, 1.70, .02), Vector3(0, 12, 0))  # blood
	b.box(Vector3(.17, .27, .05), Color(.52, .60, .60), p + Vector3(.15, 1.72, .02), Vector3(0, -10, 0))
	b.box(Vector3(.10, .10, .062), Color(.70, .69, .63), p + Vector3(-.15, 1.72, .025), Vector3(0, 12, 0))
	b.stuff = Bake.RUBBER
	var last := p + Vector3(-.15, 1.55, .02)
	for i in 6:
		var k := (i + 1) / 6.0
		var next := p + Vector3(-.15 - 1.12 * k, 1.55 - .70 * k - .10 * sin(k * PI), .02 + .70 * k)
		b.limb(last, next, .009, .009, Color(.34, .04, .04), 4)
		last = next
	b.stuff = -1


## two heads on arms, up under the ceiling
static func _op_lamp(b: Bake, p: Vector3) -> void:
	var white := Color(.62, .65, .65)
	for q in [[Vector3(-.10, 2.36, .02), .44, 8.0], [Vector3(.86, 2.52, -.30), .28, -22.0]]:
		var at: Vector3 = p + q[0]
		b.stuff = Bake.PAINT
		b.limb(p + Vector3(.42, 3.15, -.42), p + Vector3(.42, 2.86, -.42), .05, .05, white, 8)
		b.limb(p + Vector3(.42, 2.86, -.42), at + Vector3(0, .16, 0), .032, .032, white, 7)
		b.cyl(q[1] * .92, q[1], .07, Color(.16, .34, .33), at, Vector3(0, 0, q[2]), 20)
		b.cyl(q[1] * .60, q[1] * .86, .07, white.darkened(.25), at + Vector3(0, .06, 0), Vector3(0, 0, q[2]), 20)
		b.cyl(.09, .13, .08, Color(.20, .22, .23), at + Vector3(0, .12, 0), Vector3(0, 0, q[2]), 12)
		b.stuff = Bake.STEEL
		b.limb(at + Vector3(-.12, -.04, q[1] + .02), at + Vector3(.12, -.04, q[1] + .02), .016, .016, Color(.35, .37, .39), 5)
		for i in 7:
			var a := i * TAU / 6
			var far: float = 0.0 if i == 6 else q[1] * .62
			b.cyl(q[1] * .20, q[1] * .20, .02, Color(.95, 1.0, 1.0), at + Vector3(cos(a) * far, -.03, sin(a) * far), Vector3(0, 0, q[2]), 9, true)
	b.stuff = -1


## a chest, on the light box
static func _xray(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(.86, .92, .09), CLINIC.darkened(.1), p)
	b.box(Vector3(.74, .80, .10), Color(.42, .62, .72), p, Vector3.ZERO, true)
	b.box(Vector3(.60, .74, .104), Color(.03, .07, .10), p)
	b.stuff = Bake.PLAIN
	var bone := Color(.50, .68, .74)
	var at := func(x: float, y: float) -> Vector2: return Vector2(p.x + x, p.y + y)
	for i in 6:
		b.box(Vector3(.035, .06, .004), bone, p + Vector3(0, .24 - i * .085, .054), Vector3.ZERO, true)
	for side in [-1, 1]:
		_stroke(b, at.call(0, .28), at.call(side * .22, .31), p.z + .055, .018, bone, true)
		for i in 5:
			var y := .20 - i * .085
			_stroke(b, at.call(side * .03, y), at.call(side * (.17 + .012 * i), y + .015), p.z + .055, .013, bone.darkened(.15), true)
			_stroke(b, at.call(side * (.17 + .012 * i), y + .015), at.call(side * (.21 + .012 * i), y - .055), p.z + .055, .013, bone.darkened(.15), true)
	b.ball(.055, bone, p + Vector3(.09, -.02, .052), Vector3(1, 1.1, .08), 8, true)  # that shouldn't be there
	b.stuff = -1


# ------------------------------------------------------------------ the Kindergarten

## a line on a wall, from a to b (x, height), at depth z
static func _stroke(b: Bake, a: Vector2, c: Vector2, z: float, wide: float, col: Color, glows: bool = false) -> void:
	var way := c - a
	b.box(Vector3(way.length() + wide * .6, wide, .004), col, Vector3((a.x + c.x) / 2, (a.y + c.y) / 2, z), Vector3(0, 0, rad_to_deg(way.angle())), glows)


## bars all around, a mattress, a blanket. `which`: its colour, and in what state it was left
static func _cradle(b: Bake, p: Vector3, which: int) -> void:
	var wood: Color = [Color(.56, .54, .47), Color(.44, .30, .17), Color(.56, .54, .47)][which % 3]
	var cloth: Color = [Color(.50, .30, .34), Color(.26, .38, .48), Color(.52, .48, .26), Color(.30, .43, .33), Color(.42, .33, .46), Color(.55, .53, .47)][which]
	b.stuff = Bake.WOOD
	for x in [-.38, .38]:
		for z in [-.60, .60]:
			b.box(Vector3(.07, .98 if z < 0 else .86, .07), wood, p + Vector3(x, .49 if z < 0 else .43, z))
			b.ball(.05, wood.lightened(.06), p + Vector3(x, 1.0 if z < 0 else .88, z), Vector3.ONE, 7)
		b.box(Vector3(.05, .05, 1.16), wood, p + Vector3(x, .80, 0))
		b.box(Vector3(.05, .06, 1.16), wood, p + Vector3(x, .28, 0))
		for i in 7:
			if which == 4 and x > 0 and i in [2, 3]:  # broken from the inside
				continue
			b.cyl(.014, .014, .50, wood.lightened(.05), p + Vector3(x, .54, -.45 + i * .15), Vector3.ZERO, 5)
	b.box(Vector3(.72, .52, .035), wood.lightened(.04), p + Vector3(0, .66, -.60))
	b.box(Vector3(.72, .05, .05), wood, p + Vector3(0, .80, .60))
	b.box(Vector3(.72, .06, .05), wood, p + Vector3(0, .28, .60))
	for i in 5:
		b.cyl(.014, .014, .50, wood.lightened(.05), p + Vector3(-.24 + i * .12, .54, .60), Vector3.ZERO, 5)
	b.stuff = Bake.CLOTH
	b.box(Vector3(.68, .13, 1.12), Color(.58, .56, .48), p + Vector3(0, .37, 0))
	b.ball(.17, Color(.66, .64, .56), p + Vector3(0, .47, -.40), Vector3(1.25, .38, .75), 8)
	if which == 4 or which == 2:  # thrown aside
		b.box(Vector3(.40, .07, .62), cloth, p + Vector3(.12, .46, .22), Vector3(4, 28, 6))
	else:
		b.box(Vector3(.70, .06, .74), cloth, p + Vector3(0, .45, .17), Vector3(0, r(-4, 4), 0))
		b.box(Vector3(.70, .065, .12), cloth.lightened(.18), p + Vector3(0, .455, -.18))
	b.stuff = Bake.GLAZE
	if which == 4:
		for i in 4:
			b.cyl(.13 - i * .026, .13 - i * .026, .006, BLACK_BLOOD, p + Vector3(r(-.16, .16), .44 + i * .002, r(-.22, .20)), Vector3.ZERO, 9)
	b.stuff = Bake.RUBBER
	if which in [0, 3, 5]:  # a teddy bear
		var bear := Color(.33, .20, .10)
		var at := p + Vector3(.17, .53, -.22)
		b.ball(.09, bear, at, Vector3(1, 1.05, .9), 8)
		b.ball(.068, bear.lightened(.05), at + Vector3(0, .13, 0), Vector3.ONE, 8)
		for x in [-1, 1]:
			b.ball(.028, bear, at + Vector3(x * .055, .185, 0), Vector3.ONE, 5)
			b.ball(.036, bear, at + Vector3(x * .085, .03, .05), Vector3(1, 1, 1.4), 5)
			b.ball(.010, Color(.01, .01, .012), at + Vector3(x * .025, .145, .062), Vector3.ONE, 4)
	b.stuff = -1


const BLACK_BLOOD := Color(.012, .008, .012)


static func _black_blood(b: Bake, p: Vector3, big: int) -> void:
	b.stuff = Bake.GLAZE
	var wide: float = [.38, .68, 1.15][big]
	for i in 5 + big * 2:  # one pool, of uneven edges
		var a := r(0, TAU)
		var far := wide * r(.1, .62) if i else 0.0
		var k := wide * (r(.35, .62) if i else .72)
		b.cyl(k, k, .004, BLACK_BLOOD, p + Vector3(cos(a) * far, .010 + i * .0006, sin(a) * far * .8), Vector3.ZERO, 14)
	for i in 7 + big * 6:  # and what splashed around
		var a := r(0, TAU)
		var far := wide * r(1.05, 1.9)
		var k := r(.02, .085)
		b.cyl(k, k, .004, BLACK_BLOOD, p + Vector3(cos(a) * far, .010, sin(a) * far), Vector3.ZERO, 7)
	if big:  # something crawled off through it
		var a := r(0, TAU)
		var at := p
		for i in 9 + big * 4:
			a += r(-.30, .30)
			at += Vector3(cos(a), 0, sin(a)) * .16
			var side := Vector3(-sin(a), 0, cos(a)) * (.09 if i % 2 else -.09)
			b.cyl(.045, .045, .004, BLACK_BLOOD.lightened(.01), at + side, Vector3.ZERO, 6)
	b.stuff = -1


## crayons: straight on the tiles, or on a sheet stuck there
static func _drawing(b: Bake, p: Vector3, which: int) -> void:
	b.stuff = Bake.CLOTH
	var paper := which in [0, 1, 2, 3, 7]
	if paper:
		b.box(Vector3(.98, .74, .012), Color(.72, .70, .62), p, Vector3(0, 0, {0: -4, 1: 3, 2: 5, 3: -2, 7: 2}[which]))
		for x in [-.44, .44]:
			b.box(Vector3(.14, .05, .016), Color(.60, .55, .36), p + Vector3(x, .34, 0), Vector3(0, 0, 40 if x < 0 else -40))
	b.stuff = Bake.PLAIN
	var z := p.z + (.010 if paper else .006)
	var red := Color(.62, .08, .06)
	var blue := Color(.08, .20, .55)
	var green := Color(.08, .38, .12)
	var yellow := Color(.75, .55, .06)
	var black := Color(.025, .02, .03)
	var brown := Color(.32, .16, .06)
	var line := func(q: Array, c: Color, wide: float = .018) -> void:
		for i in q.size() / 2 - 1:
			_stroke(b, Vector2(p.x + q[i * 2], p.y + q[i * 2 + 1]), Vector2(p.x + q[i * 2 + 2], p.y + q[i * 2 + 3]), z, wide, c)
	var ring := func(x: float, y: float, k: float, c: Color, wide: float = .016, turns: float = 1.0, grow: float = 0.0) -> void:
		var n := int(10 * turns)
		for i in n:
			var a0 := i * TAU / 10
			var a1 := (i + 1) * TAU / 10
			var k0 := k + grow * i / n
			var k1 := k + grow * (i + 1) / n
			_stroke(b, Vector2(p.x + x + cos(a0) * k0, p.y + y + sin(a0) * k0), Vector2(p.x + x + cos(a1) * k1, p.y + y + sin(a1) * k1), z, wide, c)
	var man := func(x: float, y: float, h: float, c: Color) -> void:
		ring.call(x, y + h * .84, h * .15, c)
		line.call([x, y + h * .69, x, y + h * .32], c)
		line.call([x - h * .20, y + h * .46, x, y + h * .60, x + h * .20, y + h * .46], c)
		line.call([x - h * .15, y, x, y + h * .32, x + h * .15, y], c)
	match which:
		0:  # the house
			line.call([-.42, -.26, .42, -.24], green, .03)
			line.call([-.18, -.24, -.18, .04, .16, .04, .16, -.24], red)
			line.call([-.24, .03, -.01, .22, .22, .03], brown, .024)
			line.call([-.05, -.24, -.05, -.08, .04, -.08, .04, -.24], blue)
			ring.call(.32, .22, .06, yellow, .026)
			for i in 7:
				var a := i * TAU / 7
				line.call([.32 + cos(a) * .09, .22 + sin(a) * .09, .32 + cos(a) * .14, .22 + sin(a) * .14], yellow, .014)
			man.call(-.32, -.24, .22, black)
		1:  # the family: mother is the tall one
			man.call(-.32, -.28, .26, blue)
			man.call(-.12, -.28, .22, red)
			man.call(.03, -.28, .20, green)
			man.call(.29, -.28, .56, black)
			for i in 5:  # her hair
				line.call([.24 + i * .025, .27, .19 + i * .05, -.02], black, .012)
			line.call([.25, .17, .27, .15, .29, .18, .31, .15, .33, .17], red, .014)
		2:  # flowers
			line.call([-.42, -.27, .42, -.27], green, .03)
			for q in [[-.26, .0, red], [.02, .10, yellow], [.28, -.02, blue]]:
				line.call([q[0], -.26, q[0] + .02, q[1]], green)
				for i in 5:
					ring.call(q[0] + .02 + cos(i * TAU / 5) * .06, q[1] + .03 + sin(i * TAU / 5) * .06, .028, q[2], .016)
			for i in 3:
				ring.call(-.02, .02, .30 + i * .03, [red, yellow, blue][i], .014, .5)
		3:  # the dog
			line.call([-.30, -.22, -.26, .02, .12, .04, .16, -.22], brown, .026)
			line.call([-.20, -.22, -.18, -.02], brown, .026)
			line.call([.06, -.22, .06, .02], brown, .026)
			line.call([-.27, .02, -.38, .16], brown, .022)
			ring.call(.24, .12, .11, brown, .026)
			line.call([.14, .08, .18, .03, .21, .09, .24, .03, .27, .09, .30, .03, .33, .09], red, .014)
			ring.call(.21, .16, .018, red, .014)
			ring.call(.28, .16, .018, red, .014)
		4:  # round and round, and two eyes
			ring.call(0, .0, .05, black, .024, 6.0, .30)
			ring.call(-.10, .08, .035, red, .030)
			ring.call(.10, .08, .035, red, .030)
		5:  # M A M A, and a heart
			line.call([-.46, .10, -.46, .32, -.38, .20, -.30, .32, -.30, .10], red, .028)
			line.call([-.23, .10, -.14, .32, -.05, .10], red, .028)
			line.call([-.19, .18, -.09, .18], red, .024)
			line.call([.02, .10, .02, .32, .10, .20, .18, .32, .18, .10], red, .028)
			line.call([.25, .10, .34, .32, .43, .10], red, .028)
			line.call([.29, .18, .39, .18], red, .024)
			line.call([0, -.30, -.16, -.12, -.13, -.03, -.05, -.02, 0, -.09, .05, -.02, .13, -.03, .16, -.12, 0, -.30], black, .026)
		6:  # little ones in a row, holding hands, and the big one behind the window
			for i in 5:
				man.call(-.40 + i * .15, -.32, .24, [red, blue, green, yellow, brown][i])
			line.call([-.36, .02, -.36, .34, .20, .34, .20, .02, -.36, .02], blue, .020)
			line.call([-.08, .02, -.08, .34], blue, .016)
			ring.call(.06, .16, .02, black, .040, 3.0, .05)
			man.call(.40, -.32, .24, black)
		7:  # mother and the Emperor of the posters, hand in hand; above, straight on the tiles: MAMA AND DADDY, and a heart
			var gold := Color(.72, .44, .04)
			var purple := Color(.20, .10, .34)
			# her: a black dress down to the ground, long hair over half her face, one red eye
			line.call([-.22, .06, -.36, -.30, -.08, -.30, -.20, .06], black, .022)
			for i in 14:  # coloured in, all of it
				var k := i / 13.0
				line.call([lerpf(-.35, -.225, k), lerpf(-.29, .05, k), lerpf(-.09, -.20, k), lerpf(-.29, .05, k)], black, .032)
			ring.call(-.21, .16, .075, black, .016)
			for i in 6:
				line.call([-.25 + i * .012, .235, -.31 + i * .018, -.02 + (i % 2) * .03], black, .015)
			line.call([-.15, .22, -.12, .00], black, .018)
			ring.call(-.18, .165, .012, red, .014)
			line.call([-.20, .115, -.165, .115], red, .012)
			line.call([-.26, .02, -.40, -.10], black, .018)
			# him: the gold face, the halo and its spikes, purple armour, a red cape
			line.call([.12, .05, .08, -.27, .13, -.24, .17, -.28], red, .026)
			line.call([.34, .05, .40, -.27, .35, -.24, .30, -.28], red, .026)
			line.call([.14, .06, .16, -.12, .30, -.12, .32, .06, .14, .06], purple, .024)
			line.call([.17, .00, .29, .00], purple, .030)
			line.call([.18, -.06, .28, -.06], purple, .030)
			line.call([.19, -.12, .18, -.30, .14, -.30], purple, .026)
			line.call([.27, -.12, .28, -.30, .32, -.30], purple, .026)
			ring.call(.23, .15, .035, gold, .034)
			ring.call(.23, .15, .065, gold, .018)
			line.call([.205, .165, .22, .16], black, .012)
			line.call([.24, .16, .255, .165], black, .012)
			ring.call(.23, .17, .120, yellow, .016)
			for i in 7:
				var a := PI * (i / 6.0)
				var long := .20 if i == 3 else .165
				line.call([.23 + cos(a) * .12, .17 + sin(a) * .12, .23 + cos(a) * long, .17 + sin(a) * long], gold if i == 3 else purple, .018)
			line.call([.33, .04, .43, -.08], purple, .022)
			# their hands
			line.call([-.17, .02, -.02, -.09], black, .018)
			line.call([.14, .03, -.02, -.09], purple, .022)
			line.call([-.02, .02, -.07, .07, -.055, .10, -.02, .08, .015, .10, .03, .07, -.02, .02], red, .016)
			var letters := {"M": [[0, 0, 0, 1, .5, .45, 1, 1, 1, 0]], "A": [[0, 0, .5, 1, 1, 0], [.22, .38, .80, .38]], "N": [[0, 0, 0, 1, .9, 0, .9, 1]],
				"D": [[0, 0, 0, 1, .55, .92, .9, .55, .6, .08, 0, 0]], "Y": [[0, 1, .45, .5, .9, 1], [.45, .5, .40, 0]],
				"<": [[.5, 0, 0, .55, .08, .9, .32, .95, .5, .70, .68, .95, .92, .9, 1, .55, .5, 0]]}
			for row in [["MAMA AND", -.60, .69], ["DADDY <", -.50, .45]]:
				var x: float = row[1]
				for i in (row[0] as String).length():
					var ch := (row[0] as String)[i]
					var low: float = row[2] + [.0, .014, -.010, .006][i % 4]  # a hand that isn't sure yet
					for q: Array in letters.get(ch, []):
						var at := []
						for k in q.size() / 2:
							at.append_array([x + q[k * 2] * .105, low + q[k * 2 + 1] * .17])
						line.call(at, black if ch == "<" else red, .024)
					x += .155 if ch != " " else .10
	b.stuff = -1


# ------------------------------------------------------------------ the Junkyard

## it was about to leave: a truck, its trailer, and all the wrecks that would fit. Its nose is to the east
static func _truck(b: Bake, p: Vector3) -> void:
	var red := Color(.36, .085, .06)
	var iron := Color(.13, .135, .14)
	var tyre := Color(.03, .03, .032)
	var axle := func(x: float, big: float) -> void:
		for z in [-.88, .88]:
			b.stuff = Bake.RUBBER
			b.cyl(big, big, .30, tyre, p + Vector3(x, big, z), Vector3(90, 0, 0), 14)
			b.stuff = Bake.STEEL
			b.cyl(big * .55, big * .55, .32, Color(.34, .33, .31), p + Vector3(x, big, z), Vector3(90, 0, 0), 10)
			for i in 6:
				b.ball(.028, Color(.22, .21, .20), p + Vector3(x + cos(i * TAU / 6) * big * .36, big + sin(i * TAU / 6) * big * .36, z + signf(z) * .17), Vector3.ONE, 5)
	# the trailer
	b.stuff = Bake.STEEL
	b.box(Vector3(9.2, .18, .50), iron, p + Vector3(-1.75, .80, 0))
	b.stuff = Bake.WOOD
	for i in 23:
		b.box(Vector3(.385, .08, 2.12), WOOD.darkened(.15 + .12 * (i % 3) * .5), p + Vector3(-6.15 + i * .40, .96, 0))
	b.stuff = Bake.PAINT
	for z in [-1.08, 1.08]:
		b.box(Vector3(9.2, .22, .07), Color(.42, .33, .08), p + Vector3(-1.75, .92, z))
		for i in 7:
			b.box(Vector3(.09, .78, .09), Color(.33, .26, .07), p + Vector3(-6.20 + i * 1.48, 1.38, z))
		for i in 12:
			b.box(Vector3(.30, .07, .075), Color(.55, .08, .05) if i % 2 else Color(.62, .60, .55), p + Vector3(-6.0 + i * .78, .90, z))
	b.box(Vector3(.10, 1.50, 2.16), Color(.33, .26, .07), p + Vector3(2.82, 1.72, 0))  # what keeps them off the cab
	for x in [-5.2, -4.2, -3.2]:
		axle.call(x, .40)
	b.stuff = Bake.PAINT
	for z in [-.7, .7]:  # its lights
		b.box(Vector3(.05, .12, .30), Color(.50, .04, .03), p + Vector3(-6.37, .80, z))
	b.box(Vector3(.05, .16, .46), Color(.60, .50, .12), p + Vector3(-6.37, .80, 0))
	# what's on it: two layers and one on top
	var paints: Array[Color] = [Color(.16, .24, .34), Color(.40, .12, .09), Color(.42, .38, .16), Color(.30, .32, .33), Color(.13, .28, .20), Color(.45, .22, .11), Color(.50, .48, .42)]
	var spots := [[-5.0, 0, -.50, 2], [-5.0, 0, .52, -3], [-2.3, 0, -.50, -2], [-2.35, 0, .50, 3], [.45, 0, -.52, 3], [.40, 0, .50, -2],
		[-4.55, 1, -.42, 8], [-4.30, 1, .55, -5], [-1.65, 1, -.45, -9], [-1.75, 1, .52, 6], [.95, 1, .05, 13], [-3.0, 2, .10, -14], [-.55, 2, -.05, 18]]
	for i in spots.size():
		var q: Array = spots[i]
		var car := Bake.new()
		_car(car, Vector3.ZERO, paints[i % paints.size()].darkened(r(0, .2)))
		var turn := Basis.from_euler(Vector3(deg_to_rad(r(-3, 3)), deg_to_rad(q[3]), deg_to_rad(r(-4, 4) * q[1])))
		b.merge(car, Transform3D(turn * Basis.from_scale(Vector3(1.0, .72, .98)), p + Vector3(q[0], .98 + q[1] * .70, q[2])))
	b.stuff = Bake.CLOTH  # tied down
	for x in [-5.6, -2.9, -.4]:
		var last := p + Vector3(x, .98, 1.10)
		for q in [[2.0, 1.12], [2.62, .55], [2.72, -.45], [2.0, -1.12], [.98, -1.10]]:
			var next := p + Vector3(x, q[0], q[1])
			b.limb(last, next, .028, .028, Color(.52, .30, .06), 4)
			last = next
	# the truck
	b.stuff = Bake.STEEL
	b.box(Vector3(3.6, .20, .70), iron, p + Vector3(4.45, .62, 0))
	b.cyl(.42, .46, .10, iron.lightened(.1), p + Vector3(3.15, .78, 0), Vector3.ZERO, 14)
	axle.call(3.35, .46)
	axle.call(5.62, .46)
	for z in [-.92, .92]:  # its tanks
		b.cyl(.24, .24, .92, Color(.42, .43, .44), p + Vector3(4.48, .56, z * .92), Vector3(0, 0, 90), 12)
	b.stuff = Bake.PAINT
	b.box(Vector3(1.62, .92, 2.10), red, p + Vector3(5.18, 1.28, 0))
	b.box(Vector3(1.50, .98, 2.00), red.lightened(.03), p + Vector3(5.10, 2.16, 0))
	b.box(Vector3(1.40, .10, 1.92), red.lightened(.08), p + Vector3(5.06, 2.70, 0))
	b.box(Vector3(.50, .30, 1.70), red.darkened(.1), p + Vector3(5.30, 2.86, 0), Vector3(0, 0, -16))
	for z in [-1.0, 1.0]:  # mudguards
		b.box(Vector3(1.16, .10, .36), red.darkened(.35), p + Vector3(5.62, 1.0, z * .90))
	b.stuff = Bake.GLAZE
	b.box(Vector3(.05, .70, 1.76), Color(.04, .05, .06), p + Vector3(5.87, 2.22, 0), Vector3(0, 0, 4))
	for z in [-1.012, 1.012]:
		b.box(Vector3(.80, .60, .02), Color(.04, .05, .06), p + Vector3(5.26, 2.24, z))
	b.stuff = Bake.STEEL
	b.box(Vector3(.08, .60, 1.30), Color(.12, .12, .125), p + Vector3(6.0, 1.30, 0))
	for i in 6:
		b.box(Vector3(.05, .045, 1.24), Color(.45, .45, .44), p + Vector3(6.05, 1.08 + i * .09, 0))
	b.box(Vector3(.18, .26, 2.20), Color(.40, .40, .39), p + Vector3(6.04, .66, 0))
	for z in [-.82, .82]:
		b.box(Vector3(.06, .20, .28), Color(.70, .68, .58), p + Vector3(6.03, 1.0, z))
		b.limb(p + Vector3(5.70, 2.45, z * 1.25), p + Vector3(5.80, 2.45, z * 1.52), .02, .02, iron, 5)
		b.box(Vector3(.06, .42, .20), iron, p + Vector3(5.82, 2.28, z * 1.55))
	b.cyl(.075, .075, 1.75, Color(.50, .49, .46), p + Vector3(4.20, 2.05, .86), Vector3.ZERO, 9)  # its exhaust
	b.cyl(.09, .09, .55, Color(.36, .28, .20), p + Vector3(4.20, 1.80, .86), Vector3.ZERO, 9)
	b.stuff = -1


## bags of rubbish, thrown on each other
static func _trash_pile(b: Bake, p: Vector3, s: Vector2) -> void:
	for i in 46:
		var layer := 0 if i < 24 else (1 if i < 38 else 2)
		var wide := [1.0, .72, .36][layer] as float
		var a := i * 2.399
		var far := sqrt(fmod(i * .618, 1.0)) * wide
		var at := p + Vector3(cos(a) * far * s.x * .44, .24 + layer * .36, sin(a) * far * s.y * .44)
		var big := r(.27, .40)
		var c := Color(.045, .047, .055) if i % 5 else (Color(.09, .14, .11) if i % 2 else Color(.13, .135, .15))
		b.stuff = Bake.GLAZE if i % 3 else Bake.RUBBER
		b.ball(big, c, at, Vector3(1.05, .80, 1.0), 8)
		for k in 3:  # creases, what pushes from inside
			var way := Vector3(r(-1, 1), r(-.1, .9), r(-1, 1)).normalized()
			b.ball(big * .5, c.lightened(.02), at + way * big * .62 * Vector3(1, .8, 1), Vector3.ONE, 6)
		b.stuff = Bake.CLOTH
		b.limb(at + Vector3(0, big * .72, 0), at + Vector3(r(-.05, .05), big * .72 + .13, r(-.05, .05)), .035, .085, c.lightened(.05), 6)  # its knot
	b.stuff = Bake.GLAZE  # what fell out of them
	for i in 9:
		var at := p + Vector3(r(-.52, .52) * s.x, .05, r(-.50, .50) * s.y)
		if i % 3 == 0:
			b.cyl(.045, .045, .15, Color(.42, .10, .08), at, Vector3(90, r(0, 180), 0), 7)
		else:
			b.cyl(.04, .035, .20, Color(.10, .22, .12), at, Vector3(90, r(0, 180), 0), 7)
	b.stuff = -1


# the guardian's cabin

static func _window(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.GLAZE
	b.box(Vector3(1.0, .82, .06), Color(.035, .05, .075), p)
	b.stuff = Bake.WOOD
	var wood := Color(.36, .23, .12)
	for y in [-.44, 0.0, .44]:
		b.box(Vector3(1.14 if y != 0.0 else 1.0, .09 if y != 0.0 else .045, .12), wood, p + Vector3(0, y, .01))
	for x in [-.54, 0.0, .54]:
		b.box(Vector3(.09 if x != 0.0 else .045, .92, .12), wood, p + Vector3(x, 0, .01))
	b.box(Vector3(1.26, .06, .22), wood.lightened(.05), p + Vector3(0, -.50, .06))
	b.stuff = Bake.CLOTH  # curtains, not quite shut
	for side in [-1, 1]:
		for i in 4:
			b.box(Vector3(.085, .92, .05), Color(.40, .12, .09).darkened(.12 * (i % 2)), p + Vector3(side * (.53 - i * .075), .02, .10), Vector3(0, 0, side * -2.0 * i))
	b.stuff = Bake.STEEL
	b.limb(p + Vector3(-.66, .52, .10), p + Vector3(.66, .52, .10), .016, .016, IRON, 5)
	b.stuff = -1


static func _wood_stove(b: Bake, p: Vector3) -> void:
	var c := Color(.075, .078, .085)
	b.stuff = Bake.STEEL
	for x in [-.24, .24]:
		for z in [-.18, .18]:
			b.limb(p + Vector3(x, .20, z), p + Vector3(x * 1.2, 0, z * 1.2), .03, .022, c, 5)
	b.box(Vector3(.68, .66, .56), c, p + Vector3(0, .52, 0))
	b.box(Vector3(.76, .06, .64), c.lightened(.05), p + Vector3(0, .88, 0))
	b.box(Vector3(.44, .34, .03), c.lightened(.08), p + Vector3(0, .54, .285))
	b.box(Vector3(.32, .20, .02), Color(1.0, .42, .10), p + Vector3(0, .55, .302), Vector3.ZERO, true)
	for x in [-.10, 0.0, .10]:
		b.box(Vector3(.022, .22, .02), c, p + Vector3(x, .55, .315))
	b.cyl(.085, .085, 2.2, c.lightened(.04), p + Vector3(0, 2.0, -.14), Vector3.ZERO, 10)
	b.stuff = Bake.PAINT  # a coffee pot kept warm
	b.cyl(.075, .11, .20, Color(.14, .24, .34), p + Vector3(.18, 1.01, .06), Vector3.ZERO, 11)
	b.limb(p + Vector3(.09, 1.02, .06), p + Vector3(-.02, 1.12, .06), .022, .013, Color(.14, .24, .34), 6)
	b.stuff = Bake.WOOD  # logs
	for i in 3:
		b.cyl(.07, .07, .44, WOOD.lightened(.1), p + Vector3(-.52, .07 + (.12 if i == 2 else 0.0), -.10 + (i % 2) * .15 + (.07 if i == 2 else 0.0)), Vector3(0, 0, 90), 7)
	b.stuff = -1


## his cup, his paper, his keys
static func _guard_table(b: Bake, p: Vector3) -> void:
	_plank_table(b, p, 1.55, .92)
	var top := p + Vector3(0, .79, 0)
	_mug(b, top + Vector3(.22, 0, .16), Color(.60, .58, .52))
	b.stuff = Bake.CLOTH
	b.box(Vector3(.52, .010, .36), Color(.62, .60, .54), top + Vector3(-.28, .006, .06), Vector3(0, 9, 0))  # the newspaper
	b.box(Vector3(.44, .004, .06), Color(.10, .10, .11), top + Vector3(-.28, .012, -.06), Vector3(0, 9, 0))
	for i in 6:
		b.box(Vector3(.20, .003, .012), Color(.24, .24, .25), top + Vector3(-.40 + (i % 2) * .23, .012, .02 + (i / 2) * .05), Vector3(0, 9, 0))
	b.stuff = Bake.GLAZE
	b.cyl(.13, .09, .03, Color(.60, .58, .50), top + Vector3(.46, .015, -.14), Vector3.ZERO, 12)
	b.stuff = Bake.EARTH
	b.box(Vector3(.13, .05, .09), Color(.48, .31, .14), top + Vector3(.46, .05, -.14), Vector3(0, 30, 0))
	b.stuff = Bake.STEEL
	_flat_hoop(b, .045, 1.0, .006, Color(.45, .42, .30), top + Vector3(.02, .008, -.28), 9)
	for i in 3:
		b.box(Vector3(.018, .006, .10), Color(.50, .44, .24), top + Vector3(-.02 + i * .035, .010, -.21), Vector3(0, -20 + i * 20, 0))
	b.stuff = -1


## its back is to the south
static func _wood_chair(b: Bake, at: Vector3) -> void:
	var wood := Color(.33, .20, .10)
	b.stuff = Bake.WOOD
	for x in [-.20, .20]:
		b.limb(at + Vector3(x, 0, -.21), at + Vector3(x * .92, .45, -.18), .024, .030, wood, 6)
		b.limb(at + Vector3(x, 0, .23), at + Vector3(x, 1.0, .24), .026, .024, wood, 6)
		b.limb(at + Vector3(x, .20, -.20), at + Vector3(x, .20, .22), .014, .014, wood.darkened(.1), 5)
	b.box(Vector3(.46, .045, .46), wood.lightened(.05), at + Vector3(0, .465, .01))
	for y in [.66, .80, .94]:
		b.box(Vector3(.40, .075, .025), wood.lightened(.03), at + Vector3(0, y, .235))


static func _wood_chair_pile(b: Bake, p: Vector3) -> void:
	for q in [[-.58, 6], [0.0, 4], [.58, 5]]:  # each in the one below, their backs to the wall
		for i in int(q[1]):
			_at(b, p + Vector3(q[0] + r(-.012, .012), i * .125, .04 + i * .022), func(o: Bake) -> void: _wood_chair(o, Vector3.ZERO), 180.0 + r(-2, 2))


static func _dog_bed(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.CLOTH
	_flat_hoop(b, .50, .80, .10, Color(.24, .17, .11), p + Vector3(0, .09, 0), 16)
	b.cyl(.48, .48, .06, Color(.36, .28, .19), p + Vector3(0, .04, 0), Vector3.ZERO, 16)
	b.stuff = Bake.STONE  # a bone, well gnawed
	b.limb(p + Vector3(-.14, .11, .05), p + Vector3(.12, .11, -.04), .022, .022, Color(.66, .62, .50), 6)
	for q in [Vector3(-.15, .11, .03), Vector3(-.14, .11, .08), Vector3(.13, .11, -.06), Vector3(.14, .11, -.01)]:
		b.ball(.032, Color(.66, .62, .50), p + q, Vector3.ONE, 6)
	b.stuff = Bake.STEEL  # its bowl
	b.cyl(.15, .18, .09, Color(.42, .44, .46), p + Vector3(-.80, .045, .10), Vector3.ZERO, 13)
	b.cyl(.12, .12, .01, Color(.17, .07, .05), p + Vector3(-.80, .088, .10), Vector3.ZERO, 12)
	b.stuff = -1


## screens, towers, keyboards: all of it broken
static func _pc_pile(b: Bake, p: Vector3) -> void:
	var shells: Array[Color] = [Color(.52, .50, .43), Color(.13, .135, .145), Color(.40, .41, .41)]
	for i in 30:
		var layer := 0 if i < 14 else (1 if i < 24 else 2)
		var a := i * 2.399
		var far: float = sqrt(fmod(i * .618 + .1, 1.0)) * [1.0, .70, .34][layer]
		var at := p + Vector3(cos(a) * far * 1.25, .20 + layer * .36, sin(a) * far * .62)
		var turn := Vector3(r(-35, 35), r(0, 360), r(-35, 35))
		var c := shells[i % 3].darkened(r(0, .2))
		match i % 4:
			0, 1:  # an old screen, its glass gone or cracked
				_at(b, at, func(q: Bake) -> void:
					var o := Bake.new()
					o.stuff = Bake.PAINT
					o.box(Vector3(.56, .46, .16), c, Vector3(0, 0, .12))
					o.box(Vector3(.40, .34, .28), c.darkened(.15), Vector3(0, 0, -.08))
					o.stuff = Bake.GLAZE
					o.box(Vector3(.45, .35, .02), Color(.02, .028, .03), Vector3(0, .01, .20))
					for k in 4:
						o.box(Vector3(r(.08, .26), .010, .008), Color(.45, .52, .54), Vector3(r(-.10, .10), r(-.10, .10), .212), Vector3(0, 0, r(0, 180)))
					q.merge(o, Transform3D(Basis.from_euler(turn * PI / 180.0), Vector3.ZERO)))
			2:  # a tower, its side open
				_at(b, at, func(q: Bake) -> void:
					var o := Bake.new()
					o.stuff = Bake.PAINT
					o.box(Vector3(.24, .54, .50), c, Vector3.ZERO)
					o.box(Vector3(.02, .46, .42), Color(.03, .035, .04), Vector3(.115, 0, 0))
					o.box(Vector3(.02, .30, .26), Color(.05, .22, .12), Vector3(.122, .04, -.03))
					o.stuff = Bake.STEEL
					for y in [.18, .10]:
						o.box(Vector3(.19, .05, .02), c.darkened(.3), Vector3(0, y, .25))
					q.merge(o, Transform3D(Basis.from_euler(turn * PI / 180.0), Vector3.ZERO)))
			3:
				_at(b, at + Vector3(0, .10, 0), func(q: Bake) -> void:
					var o := Bake.new()
					o.stuff = Bake.PAINT
					o.box(Vector3(.56, .04, .20), c, Vector3.ZERO)
					for k in 24:
						if _rng.randf() < .8:
							o.box(Vector3(.040, .02, .036), c.lightened(.12), Vector3(-.235 + (k % 8) * .067, .028, -.060 + (k / 8) * .055))
					q.merge(o, Transform3D(Basis.from_euler(turn * Vector3(.5, 1, .5) * PI / 180.0), Vector3.ZERO)))
	b.stuff = Bake.RUBBER
	for i in 8:  # and all their wires
		var last := p + Vector3(r(-1.0, 1.0), r(.2, .8), r(-.5, .5))
		for k in 5:
			var next := last + Vector3(r(-.28, .28), -last.y * .3 + .02, r(-.10, .26))
			b.limb(last, next, .012, .012, [Color(.03, .03, .035), Color(.35, .34, .30), Color(.10, .16, .34)][i % 3], 4)
			last = next
	b.stuff = -1


## taller than anybody: the light doesn't get through
static func _tire_mound(b: Bake, p: Vector3) -> void:
	var count := [17, 13, 9, 5, 2]
	var n := 0
	for layer in 5:
		for i in count[layer]:
			n += 1
			var a: float = i * TAU / count[layer] * (1.0 if layer > 2 else 1.6) + layer
			var far := (1.0 - layer * .20) * (1.0 if i % 3 else .45)
			var at := p + Vector3(cos(a) * far * 1.38, .16 + layer * .42, sin(a) * far * .92)
			var turn := Vector3(r(-24, 24), 0, r(-24, 24)) if n % 4 else Vector3(r(55, 80), r(0, 180), 0)
			var big := r(.34, .42)
			var c := Color(.05, .05, .054).lightened(r(0, .035))
			b.stuff = Bake.RUBBER
			b.cyl(big, big, .25, c, at, turn, 13)
			b.cyl(big * .93, big * .93, .29, c.lightened(.02), at, turn, 13)
			b.cyl(big * .52, big * .52, .296, Color(.012, .012, .014), at, turn, 10)
	b.stuff = -1


## open, on its side, and what it held
static func _spilled_drum(b: Bake, floor_b: Bake, p: Vector3) -> void:
	var turn := deg_to_rad(r(-65, 65) + (180.0 if _rng.randf() < .5 else 0.0))
	var way := Vector3(cos(turn), 0, -sin(turn))
	var c: Color = [Color(.42, .33, .06), Color(.14, .20, .24), Color(.36, .16, .08)][_rng.randi() % 3].darkened(r(0, .15))
	var o := Bake.new()
	o.stuff = Bake.PAINT
	o.cyl(.33, .33, .92, c, Vector3(0, .33, 0), Vector3(0, 0, 90), 13)
	for x in [-.45, -.15, .15, .45]:
		o.cyl(.352, .352, .045, c.lightened(.06), Vector3(x, .33, 0), Vector3(0, 0, 90), 13)
	o.cyl(.29, .29, .02, Color(.02, .025, .015), Vector3(.462, .33, 0), Vector3(0, 0, 90), 13)
	o.cyl(.27, .29, .02, Color(.42, .62, .06), Vector3(.466, .22, 0), Vector3(0, 0, 90), 11, true)
	o.stuff = Bake.PLAIN  # the sign on it
	o.cyl(.15, .15, .012, Color(.66, .52, .08), Vector3(-.02, .56, .24), Vector3(45, 0, 0), 12)
	for i in 3:
		var a := i * TAU / 3 + .5
		o.box(Vector3(.09, .014, .06), Color(.03, .03, .03), Vector3(-.02 + cos(a) * .075, .565 - sin(a) * .05, .245 + sin(a) * .05), Vector3(45, 0, 0))
	b.merge(o, Transform3D(Basis(Vector3.UP, turn), p))
	b.stuff = Bake.STEEL  # its lid
	b.cyl(.33, .33, .03, c.darkened(.2), p + way * .95 + Vector3(way.z, 0, -way.x) * r(-.55, .55) + Vector3(0, .02, 0), Vector3(r(-3, 3), 0, r(-3, 3)), 13)
	floor_b.stuff = Bake.GLAZE
	for i in 8:
		var k := r(.16, .34) if i else .42
		var far := .55 + i * .11
		var at := p + way * far + Vector3(way.z, 0, -way.x) * r(-.28, .28) * (1.0 if i else 0.0)
		floor_b.cyl(k, k, .004, Color(.16, .25, .025), at + Vector3(0, .009 + i * .0007, 0), Vector3.ZERO, 13)
		if i % 2 == 0:
			floor_b.cyl(k * .55, k * .55, .004, Color(.42, .60, .07), at + Vector3(0, .016 + i * .0007, 0), Vector3.ZERO, 11, true)
	floor_b.stuff = -1


# the workshop

static func _tool_wall(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.WOOD
	b.box(Vector3(2.5, 1.0, .05), Color(.38, .27, .15), p)
	var shine := Color(.48, .50, .52)
	var z := .05
	b.stuff = Bake.STEEL
	for i in 6:  # spanners, from the big one to the small one
		var h := .46 - i * .05
		var at := p + Vector3(-1.10 + i * .14, .38, z)
		b.box(Vector3(.035, h, .02), shine, at - Vector3(0, h / 2, 0))
		for y in [0.0, -h]:
			b.cyl(.045, .045, .022, shine, at + Vector3(0, y, 0), Vector3(90, 0, 0), 8)
			b.box(Vector3(.034, .034, .026), Color(.30, .21, .12), at + Vector3(0, y + (.026 if y == 0.0 else -.026), 0))
	for i in 5:  # screwdrivers
		var at := p + Vector3(-.16 + i * .10, .36, z)
		b.stuff = Bake.PAINT
		b.cyl(.022, .026, .14, [Color(.55, .10, .06), Color(.60, .45, .06)][i % 2], at, Vector3.ZERO, 7)
		b.stuff = Bake.STEEL
		b.cyl(.010, .010, .20, shine, at - Vector3(0, .17, 0), Vector3.ZERO, 5)
	b.stuff = Bake.WOOD  # a hammer, a saw
	b.box(Vector3(.035, .42, .03), WOOD.lightened(.15), p + Vector3(.48, .16, z))
	b.box(Vector3(.12, .05, .04), WOOD.lightened(.1), p + Vector3(.72, .30, z), Vector3(0, 0, 20))
	b.stuff = Bake.STEEL
	b.box(Vector3(.20, .075, .07), IRON.lightened(.15), p + Vector3(.48, .38, z))
	b.box(Vector3(.46, .13, .012), shine, p + Vector3(.96, .22, z), Vector3(0, 0, -12))
	for i in 3:  # sockets, a chain
		b.cyl(.04, .04, .05, shine, p + Vector3(-1.05 + i * .12, -.32, z), Vector3(90, 0, 0), 8)
	for i in 14:
		var a := i * PI / 13
		b.ball(.022, IRON.lightened(.2), p + Vector3(.35 + cos(a) * .28, -.08 - sin(a) * .28, z), Vector3(1, 1, .7), 5)
	b.stuff = -1


static func _tool_chest(b: Bake, p: Vector3) -> void:
	var red := Color(.48, .06, .045)
	b.stuff = Bake.PAINT
	b.box(Vector3(.92, .82, .52), red, p + Vector3(0, .54, 0))
	b.box(Vector3(.84, .34, .42), red.darkened(.1), p + Vector3(0, 1.13, -.04))
	b.box(Vector3(.88, .05, .46), red.lightened(.05), p + Vector3(0, 1.32, -.10), Vector3(-34, 0, 0))
	for i in 5:
		b.box(Vector3(.84, .12, .03), red.lightened(.05), p + Vector3(0, .22 + i * .15, .265))
		b.stuff = Bake.STEEL
		b.box(Vector3(.70, .022, .035), Color(.55, .55, .54), p + Vector3(0, .26 + i * .15, .285))
		b.stuff = Bake.PAINT
	b.box(Vector3(.84, .11, .34), red.lightened(.03), p + Vector3(0, .67, .40))  # one left open
	b.stuff = Bake.STEEL
	for i in 5:
		b.box(Vector3(.03, .02, r(.16, .26)), Color(.52, .54, .55), p + Vector3(-.30 + i * .15, .735, .42), Vector3(0, r(-14, 14), 0))
	for x in [-.36, .36]:
		for z in [-.18, .18]:
			b.cyl(.06, .06, .05, Color(.04, .04, .045), p + Vector3(x, .06, z), Vector3(0, 0, 90), 8)
	b.stuff = -1


## up on stands, its bonnet open, a wheel off
static func _garage_car(b: Bake, floor_b: Bake, p: Vector3) -> void:
	var car := Bake.new()
	var blue := Color(.10, .24, .38)
	_car(car, Vector3.ZERO, blue, 1.0)
	car.stuff = Bake.STEEL  # under the bonnet
	car.box(Vector3(.66, .10, .78), Color(.035, .035, .04), Vector3(.84, .655, 0))
	car.box(Vector3(.34, .16, .30), Color(.30, .31, .32), Vector3(.82, .74, .05))
	car.box(Vector3(.30, .05, .24), Color(.44, .08, .06), Vector3(.82, .84, .05))
	car.box(Vector3(.16, .14, .16), Color(.05, .05, .06), Vector3(1.02, .73, -.26))
	for i in 4:
		car.limb(Vector3(.70 + i * .08, .82, .18), Vector3(.72 + i * .07, .74, .34), .012, .012, Color(.10, .10, .11), 4)
	car.stuff = Bake.PAINT
	car.box(Vector3(.80, .05, .90), blue.lightened(.08), Vector3(.62, 1.10, 0), Vector3(0, 0, 62))
	b.merge(car, Transform3D(Basis.from_scale(Vector3(1.38, 1.38, 1.30)), p + Vector3(0, .30, 0)))
	b.stuff = Bake.STEEL
	for x in [-1.0, 1.0]:  # its stands
		for z in [-.45, .45]:
			for k in 3:
				var a := k * TAU / 3
				b.limb(p + Vector3(x + cos(a) * .17, 0, z + sin(a) * .15), p + Vector3(x, .50, z), .022, .022, Color(.55, .42, .06), 5)
			b.cyl(.06, .06, .16, Color(.30, .30, .30), p + Vector3(x, .56, z), Vector3.ZERO, 8)
	b.box(Vector3(.62, .10, .20), Color(.48, .07, .05), p + Vector3(1.55, .12, .86))  # the jack
	b.limb(p + Vector3(1.85, .16, .86), p + Vector3(2.35, .62, 1.02), .022, .022, Color(.48, .07, .05), 5)
	floor_b.stuff = Bake.GLAZE
	for q in [[1.05, .55, .34], [1.30, .78, .20], [.72, .82, .15]]:  # oil
		floor_b.cyl(q[2], q[2], .004, Color(.018, .016, .016), p + Vector3(q[0], .010, q[1]), Vector3.ZERO, 13)
	floor_b.stuff = -1
	b.stuff = -1


static func _engine_hoist(b: Bake, p: Vector3) -> void:
	var c := Color(.52, .36, .05)
	b.stuff = Bake.PAINT
	for z in [-.42, .42]:
		b.limb(p + Vector3(-.60, .10, z * .35), p + Vector3(.72, .10, z), .05, .045, c, 6)
	b.box(Vector3(.12, 1.70, .12), c, p + Vector3(-.58, .92, 0))
	b.limb(p + Vector3(-.60, 1.72, 0), p + Vector3(.42, 2.05, 0), .060, .048, c, 6)
	b.stuff = Bake.STEEL
	b.limb(p + Vector3(-.50, .90, 0), p + Vector3(-.08, 1.84, 0), .040, .030, Color(.40, .41, .42), 6)
	for i in 6:  # its chain
		b.ball(.026, IRON.lightened(.25), p + Vector3(.42, 1.98 - i * .085, 0), Vector3(1, 1.4, .7), 5)
	var at := p + Vector3(.42, 1.06, 0)  # an engine
	b.box(Vector3(.56, .42, .42), Color(.21, .22, .23), at)
	b.box(Vector3(.48, .12, .30), Color(.40, .08, .06), at + Vector3(0, .26, 0))
	b.box(Vector3(.40, .16, .30), Color(.12, .12, .13), at - Vector3(0, .28, 0))
	for i in 4:
		b.cyl(.045, .045, .16, Color(.33, .20, .12), at + Vector3(-.18 + i * .12, .02, .26), Vector3(90, 0, 0), 7)
	b.cyl(.13, .13, .06, Color(.34, .34, .34), at + Vector3(.32, -.05, 0), Vector3(0, 0, 90), 11)
	b.cyl(.08, .08, .07, Color(.34, .34, .34), at + Vector3(.32, .15, .10), Vector3(0, 0, 90), 9)
	b.stuff = -1


## a wheel lying there, its rim up
static func _wheel_flat(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.RUBBER
	b.cyl(.33, .33, .20, Color(.045, .045, .05), p + Vector3(0, .11, 0), Vector3.ZERO, 15)
	b.stuff = Bake.STEEL
	b.cyl(.20, .20, .21, Color(.38, .39, .40), p + Vector3(0, .11, 0), Vector3.ZERO, 13)
	b.cyl(.06, .06, .22, Color(.10, .10, .11), p + Vector3(0, .11, 0), Vector3.ZERO, 8)
	for i in 4:
		b.ball(.02, Color(.20, .20, .20), p + Vector3(cos(i * TAU / 4) * .12, .22, sin(i * TAU / 4) * .12), Vector3.ONE, 5)
	b.stuff = -1


## what he was working with, on a low stool with wheels
static func _tool_tray(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(.74, .05, .48), Color(.16, .24, .30), p + Vector3(0, .40, 0))
	for z in [-.23, .23]:
		b.box(Vector3(.74, .07, .02), Color(.16, .24, .30), p + Vector3(0, .45, z))
	for x in [-.30, .30]:
		for z in [-.17, .17]:
			b.limb(p + Vector3(x, .38, z), p + Vector3(x * 1.1, .05, z * 1.1), .018, .018, IRON.lightened(.1), 5)
			b.ball(.04, Color(.05, .05, .055), p + Vector3(x * 1.1, .04, z * 1.1), Vector3.ONE, 6)
	b.stuff = Bake.STEEL
	for i in 5:
		var at := p + Vector3(-.26 + i * .12, .435, r(-.05, .05))
		b.box(Vector3(.028, .014, r(.20, .32)), Color(.52, .54, .55), at, Vector3(0, r(-28, 28), 0))
		b.cyl(.032, .032, .016, Color(.52, .54, .55), at + Vector3(0, 0, .12), Vector3.ZERO, 7)
	b.stuff = Bake.CLOTH
	b.ball(.09, Color(.45, .12, .08), p + Vector3(.26, .46, .10), Vector3(1.2, .4, 1), 6)
	b.stuff = -1


# ------------------------------------------------------------------ the Prison

## a table of the rest room, bolted to the floor, and a game that was cut short. `which`: how far they got
static func _card_table(b: Bake, p: Vector3, which: int, steel: Color = Color(.36, .39, .42), stuff: int = Bake.STEEL) -> void:
	b.stuff = stuff
	b.box(Vector3(2.0, .06, 1.05), steel, p + Vector3(0, .755, 0))
	b.box(Vector3(2.04, .035, 1.09), steel.darkened(.35), p + Vector3(0, .735, 0))
	for x in [-.62, .62]:
		b.cyl(.055, .055, .70, steel.darkened(.3), p + Vector3(x, .37, 0), Vector3.ZERO, 9)
		b.cyl(.19, .22, .04, steel.darkened(.4), p + Vector3(x, .02, 0), Vector3.ZERO, 12)
		for i in 4:
			b.cyl(.022, .022, .03, IRON.lightened(.25), p + Vector3(x + cos(i * TAU / 4 + .8) * .16, .045, sin(i * TAU / 4 + .8) * .16), Vector3.ZERO, 6)
	var top := p + Vector3(0, .788, 0)
	for i in 9:  # the pack
		_card(b, top + Vector3(-.10, .004 + i * .006, -.05), r(-6, 6), false, i)
	for i in 3 + which % 3:  # what's been played
		_card(b, top + Vector3(.16 + i * .06, .004 + i * .004, -.04 + r(-.05, .05)), r(-40, 40), true, i + which)
	for side in 4:  # four hands: some still held in a fan, some thrown down
		var at := top + Vector3(-.5 if side % 2 else .5, .004, .34 if side < 2 else -.34)
		for k in 4:
			if (side + which) % 3 == 0:
				_card(b, at + Vector3(r(-.17, .17), k * .004, r(-.09, .09)), r(0, 180), true, side + k)
			else:
				_card(b, at + Vector3((k - 1.5) * .07, k * .004, absf(k - 1.5) * .015), (k - 1.5) * -11, false, k)
	for i in 5:  # cigarettes are the money here
		var at := top + Vector3(r(-.10, .30), .012, .16 + r(-.05, .05))
		var way := Vector3.RIGHT.rotated(Vector3.UP, r(0, PI)) * .06
		b.stuff = Bake.CLOTH
		b.limb(at - way, at + way * .4, .011, .011, Color(.68, .66, .60), 5)
		b.limb(at + way * .4, at + way, .0115, .0115, Color(.60, .36, .14), 5)
	if which % 2 == 0:
		_mug(b, top + Vector3(.82, 0, -.30), Color(.42, .44, .45))
	else:
		_ashtray(b, top + Vector3(-.80, 0, .05))
	b.stuff = -1


## he was asked questions
static func _interrogated(b: Bake, floor_b: Bake, p: Vector3) -> void:
	_mess_chair_turned(b, p)
	var pose := {"arm_l": Vector3(104, 0, 10), "arm_r": Vector3(104, 0, -10), "leg_l": Vector3(-84, 0, 7), "leg_r": Vector3(-84, 0, -7), "shin_l": Vector3(80, 0, 0), "shin_r": Vector3(86, 0, 0),
		"head": Vector3(38, 8, 12)}
	b.merge(Models.figure("patient", pose, Color(.78, .74, .72)), Transform3D(Basis.IDENTITY, p + Vector3(0, 0, -.16)))
	var rope := Color(.36, .26, .14)
	b.stuff = Bake.CLOTH
	for y in [.60, .68, .76]:  # tied to the back of it
		_flat_hoop(b, .29, .98, .020, rope.darkened(r(0, .15)), p + Vector3(0, y, -.05), 14)
	for x in [-.17, .17]:
		_flat_hoop(b, .085, 1.1, .018, rope, p + Vector3(x, .16, .14), 9)
	floor_b.stuff = Bake.GLAZE  # one pool, nothing around
	for i in 9:
		var k := r(.14, .30)
		var way := Vector2.from_angle(i * 2.4) * r(.03, .32)
		floor_b.cyl(k, k, .004, POOL, p + Vector3(way.x, .011, way.y + .16), Vector3(0, r(0, 360), 0), 11)
	floor_b.stuff = -1


static func _mess_chair_turned(b: Bake, p: Vector3) -> void:
	_at(b, p, func(q: Bake) -> void: _mess_chair(q, Vector3.ZERO), 180.0)


## what they were asked with
static func _torture_table(b: Bake, p: Vector3) -> void:
	_plank_table(b, p, 2.8, .72)
	var top := p + Vector3(0, .79, 0)
	var shine := Color(.50, .52, .54)
	var rust := Color(.30, .15, .08)
	var grip := Color(.33, .10, .06)
	b.stuff = Bake.CLOTH
	b.box(Vector3(1.50, .010, .56), Color(.42, .39, .32), top + Vector3(-.45, .005, 0), Vector3(0, 2, 0))
	b.stuff = Bake.GLAZE
	for q in [[-.80, .10, .10], [-.15, -.08, .13], [.62, .12, .08], [-.45, .02, .06]]:
		b.cyl(q[2], q[2], .003, BLOOD.darkened(.2), top + Vector3(q[0], .012, q[1]), Vector3.ZERO, 10)
	b.stuff = Bake.STEEL
	# a saw
	b.box(Vector3(.50, .010, .13), shine.darkened(.15), top + Vector3(-.98, .020, -.12), Vector3(0, 8, 0))
	for i in 12:
		b.box(Vector3(.022, .009, .022), shine.darkened(.15), top + Vector3(-1.20 + i * .040, .020, -.045 - i * .0056), Vector3(0, 45, 0))
	b.stuff = Bake.WOOD
	b.box(Vector3(.15, .035, .15), WOOD, top + Vector3(-.67, .022, -.165), Vector3(0, 8, 0))
	b.stuff = Bake.STEEL  # pliers
	for s in [-1, 1]:
		b.limb(top + Vector3(-.98, .025, .15), top + Vector3(-1.20, .025, .15 + s * .055), .015, .015, grip, 5)
		b.limb(top + Vector3(-.98, .025, .15), top + Vector3(-.88, .025, .15 + s * .016), .017, .009, shine, 5)
	# a hammer
	b.limb(top + Vector3(-.62, .025, .20), top + Vector3(-.30, .025, .10), .016, .018, WOOD.lightened(.1), 6)
	b.box(Vector3(.055, .055, .17), IRON.lightened(.1), top + Vector3(-.63, .035, .205), Vector3(0, 17, 0))
	for i in 5:  # blades, the smallest last
		var long := .24 - i * .028
		b.box(Vector3(.022, .006, long), shine, top + Vector3(-.46 + i * .075, .016, -.13))
		b.box(Vector3(.026, .012, .09), IRON, top + Vector3(-.46 + i * .075, .017, -.13 + long / 2 + .04))
	for i in 4:  # nails, teeth in a dish
		b.limb(top + Vector3(-.12 + r(0, .22), .018, .10 + r(0, .14)), top + Vector3(-.10 + r(0, .22), .018, .16 + r(0, .10)), .006, .003, rust, 4)
	b.cyl(.105, .075, .03, shine, top + Vector3(.24, .015, .16), Vector3.ZERO, 12)
	for i in 6:
		b.ball(.013, Color(.66, .60, .46), top + Vector3(.24 + r(-.05, .05), .034, .16 + r(-.05, .05)), Vector3(.8, 1.2, .8), 5)
	# a car battery and its clamps
	b.stuff = Bake.PAINT
	var cell := top + Vector3(.98, 0, -.10)
	b.box(Vector3(.40, .26, .24), Color(.06, .065, .075), cell + Vector3(0, .13, 0))
	b.box(Vector3(.41, .05, .25), Color(.42, .08, .06), cell + Vector3(0, .235, 0))
	b.stuff = Bake.STEEL
	for q in [[-.13, Color(.55, .06, .05)], [.13, Color(.05, .05, .055)]]:
		b.cyl(.025, .025, .04, Color(.45, .44, .42), cell + Vector3(q[0], .28, .04), Vector3.ZERO, 7)
		b.stuff = Bake.RUBBER
		var last := cell + Vector3(q[0], .30, .04)
		var way := Vector3(-.55 if q[0] < 0 else -.32, -.28, .36 if q[0] < 0 else .30)
		for i in 7:
			var k := (i + 1) / 7.0
			var next := cell + Vector3(q[0], .30, .04) + way * k + Vector3(0, .16 * sin(k * PI), 0)
			b.limb(last, next, .013, .013, q[1], 5)
			last = next
		for s in [-1, 1]:
			b.limb(last, last + Vector3(-.12, .005 + s * .010, .05), .016, .007, Color(.50, .36, .12), 5)
		b.stuff = Bake.STEEL
	b.stuff = -1


## two telephones on the wall: five minutes each
static func _phones(b: Bake, p: Vector3) -> void:
	for x in [-.42, .42]:
		var at := p + Vector3(x, 0, 0)
		b.stuff = Bake.STEEL
		b.box(Vector3(.05, .80, .26), Color(.30, .33, .36), at + Vector3(-.36, .04, .08))
		b.box(Vector3(.05, .80, .26), Color(.30, .33, .36), at + Vector3(.36, .04, .08))
		b.box(Vector3(.40, .62, .14), Color(.10, .11, .12), at + Vector3(0, .05, .04))
		b.box(Vector3(.34, .56, .03), Color(.40, .43, .45), at + Vector3(0, .05, .12))
		b.box(Vector3(.22, .07, .01), Color(.10, .20, .16), at + Vector3(.04, .25, .14))
		for i in 12:
			b.box(Vector3(.034, .030, .02), Color(.66, .66, .62), at + Vector3(.0 + (i % 3) * .052, .13 - (i / 3) * .048, .14))
		b.stuff = Bake.RUBBER
		if x < 0:  # one hangs by its wire
			var end := at + Vector3(-.12, -.72, .16)
			for i in 6:
				var k := i / 6.0
				b.limb(at + Vector3(-.12, -.20 - .5 * k, .13 + .02 * sin(k * 9)), at + Vector3(-.12, -.20 - .5 * (k + 1.0 / 6), .13 + .02 * sin((k + 1.0 / 6) * 9)), .010, .010, Color(.30, .31, .32), 4)
			b.limb(end + Vector3(0, .10, 0), end - Vector3(0, .12, 0), .026, .026, Color(.04, .04, .045), 7)
			for y in [-.12, .10]:
				b.ball(.045, Color(.04, .04, .045), end + Vector3(0, y, .02), Vector3(1, .8, 1.1), 7)
		else:
			b.limb(at + Vector3(-.12, .24, .17), at + Vector3(-.12, .0, .17), .026, .026, Color(.04, .04, .045), 7)
			for y in [0.0, .24]:
				b.ball(.045, Color(.04, .04, .045), at + Vector3(-.12, y, .155), Vector3(1, .8, 1.1), 7)
	b.stuff = -1


## carved dark wood, buttoned leather, brass nails. Its back is to the south
static func _poker_chair(b: Bake) -> void:
	var wood := Color(.23, .105, .045)
	var hide := Color(.27, .035, .04)
	b.stuff = Bake.WOOD
	for x in [-1, 1]:
		b.limb(Vector3(x * .25, .42, -.24), Vector3(x * .28, .20, -.27), .042, .030, wood, 8)  # curved front legs
		b.limb(Vector3(x * .28, .20, -.27), Vector3(x * .26, .02, -.29), .030, .024, wood, 8)
		b.ball(.040, wood.lightened(.05), Vector3(x * .26, .03, -.29), Vector3(1, .7, 1.2), 7)
		b.limb(Vector3(x * .25, 0, .30), Vector3(x * .25, .48, .24), .028, .036, wood, 8)
		b.limb(Vector3(x * .25, .48, .24), Vector3(x * .26, 1.18, .34), .036, .032, wood, 8)  # the back's posts
		b.ball(.050, wood.lightened(.08), Vector3(x * .26, 1.22, .345), Vector3(1, 1.15, 1), 8)
		b.limb(Vector3(x * .28, .48, -.18), Vector3(x * .31, .70, -.16), .028, .024, wood, 7)  # its arms
		b.limb(Vector3(x * .26, .74, .27), Vector3(x * .315, .715, -.20), .034, .040, wood.lightened(.05), 8)
		b.ball(.050, wood.lightened(.08), Vector3(x * .315, .705, -.215), Vector3(1, .9, 1), 8)
	b.box(Vector3(.60, .09, .56), wood, Vector3(0, .43, 0))
	b.box(Vector3(.50, .09, .05), wood, Vector3(0, .62, .265), Vector3(8, 0, 0))
	b.box(Vector3(.54, .10, .055), wood.lightened(.04), Vector3(0, 1.15, .335), Vector3(8, 0, 0))
	b.cyl(.17, .17, .055, wood.lightened(.04), Vector3(0, 1.18, .338), Vector3(98, 0, 0), 14)  # the crest
	b.stuff = Bake.RUBBER
	b.box(Vector3(.52, .07, .48), hide, Vector3(0, .50, -.015))
	b.ball(.25, hide.lightened(.03), Vector3(0, .525, -.02), Vector3(1.0, .20, .92), 12)
	b.box(Vector3(.43, .44, .05), hide, Vector3(0, .88, .285), Vector3(8, 0, 0))
	b.ball(.21, hide.lightened(.03), Vector3(0, .88, .262), Vector3(.98, 1.0, .22), 12)
	b.stuff = Bake.STEEL
	var brass := Color(.62, .44, .13)
	for x in [-.10, 0.0, .10]:
		for y in [-.09, .09]:
			b.ball(.014, brass, Vector3(x, .88 + y, .214 + y * .14), Vector3.ONE, 5)
	for i in 9:
		b.ball(.012, brass, Vector3(-.24 + i * .06, .47, -.283), Vector3.ONE, 5)
	b.ball(.030, brass, Vector3(0, 1.20, .305), Vector3(1, 1, .5), 8)
	b.stuff = -1


## the safe room's: somebody spread out everything he knew about that safe
static func _paper_table(b: Bake, p: Vector3) -> void:
	_plank_table(b, p, 3.8, 1.7)
	var top := p + Vector3(0, .794, 0)
	var ink := Color(.14, .15, .20)
	b.stuff = Bake.CLOTH
	_at(b, top + Vector3(-.10, .002, -.05), func(q: Bake) -> void:  # a plan, unrolled
		q.box(Vector3(1.15, .004, .78), Color(.11, .20, .33), Vector3.ZERO)
		var line := Color(.55, .64, .70)
		for w in [[0, -.32, 1.0, .010], [0, .32, 1.0, .010], [-.50, 0, .010, .64], [.50, 0, .010, .64], [-.12, -.10, .010, .44], [.19, .11, .62, .010], [-.31, .02, .38, .010], [.18, -.12, .010, .20]]:
			q.box(Vector3(w[2], .002, w[3]), line, Vector3(w[0], .003, w[1]))
		q.box(Vector3(.12, .002, .12), Color(.62, .10, .07), Vector3(.35, .0035, .22), Vector3(0, 45, 0)), 5.0)
	var spots := [[-1.55, -.42, 12], [-1.30, .30, -24], [-1.62, .12, 71], [-1.02, -.52, -8], [-.86, .50, 33], [-.34, .58, -14], [.30, .55, 21], [.66, -.55, -35], [.78, .10, 8],
		[.98, .52, -19], [1.20, -.30, 44], [1.50, .18, -6], [1.66, -.46, 80], [1.40, .56, 15], [-1.12, -.08, -52], [.98, -.62, 5], [-.30, -.62, 18]]
	for i in spots.size():
		var q: Array = spots[i]
		_at(b, top + Vector3(q[0] + r(-.04, .04), .006 + i * .0022, q[1] + r(-.03, .03)), func(o: Bake) -> void: _sheet(o, i, ink), q[2] + r(-8, 8))
	for i in 7:  # a pile of files
		b.box(Vector3(.34, .022, .25), Color(.50, .38, .20).darkened(r(0, .2)) if i % 2 else Color(.68, .66, .58), top + Vector3(1.28, .045 + i * .023, -.02), Vector3(0, r(-9, 9), 0))
	_mug(b, top + Vector3(-.62, .004, -.62), Color(.18, .28, .36))
	b.stuff = Bake.PAINT  # a pencil, and a ball of paper or two
	b.limb(top + Vector3(.40, .022, .22), top + Vector3(.60, .022, .32), .010, .010, Color(.62, .42, .08), 6)
	b.stuff = Bake.CLOTH
	for q in [[.12, .50], [-1.75, -.62], [.72, .36]]:
		b.ball(.055, Color(.64, .62, .55), top + Vector3(q[0], .05, q[1]), Vector3(1, .85, 1.1), 6)
	b.stuff = -1


static func _sheet(o: Bake, i: int, ink: Color) -> void:
	o.stuff = Bake.CLOTH
	var page := Color(.70, .68, .61).darkened(.08 * (i % 3))
	o.box(Vector3(.24, .0022, .33), page, Vector3.ZERO)
	if i % 4 == 3:  # a photo clipped to it
		o.box(Vector3(.12, .002, .10), Color(.16, .17, .17), Vector3(-.03, .002, -.08))
	for k in 8:
		if i % 4 == 3 and k < 4:
			continue
		o.box(Vector3(.17 - .05 * ((i + k) % 3), .0016, .009), ink.lerp(page, .25), Vector3(-.012 * ((i + k) % 3), .0018, -.125 + k * .034))
	if i % 5 == 1:  # underlined in red
		o.box(Vector3(.12, .0018, .008), Color(.60, .08, .06), Vector3(0, .0022, .05))


## lying down (Bake.hoop stands up); `deep`: how flat it is, front to back
static func _flat_hoop(b: Bake, wide: float, deep: float, thick: float, c: Color, at: Vector3, seg: int) -> void:
	for i in seg:
		var a := TAU * i / seg
		var e := TAU * (i + 1) / seg
		b.limb(at + Vector3(cos(a) * wide, 0, sin(a) * wide * deep), at + Vector3(cos(e) * wide, 0, sin(e) * wide * deep), thick, thick, c, 5)


static func _coin(b: Bake, at: Vector3, gold: bool, c: Color, tilt: Vector3) -> void:
	b.stuff = Bake.STEEL if gold else Bake.PAINT
	b.cyl(.036 if gold else .042, .036 if gold else .042, .014, Color(.66, .47, .12) if gold else c, at, tilt, 9)
	if not gold:
		b.cyl(.024, .024, .0155, c.lightened(.35), at, tilt, 8)


static func _card(b: Bake, at: Vector3, turn: float, shown: bool, n: int) -> void:
	_at(b, at, func(q: Bake) -> void:
		q.stuff = Bake.PAINT
		q.box(Vector3(.135, .004, .19), Color(.74, .72, .66), Vector3.ZERO)
		if shown:
			var ink := Color(.58, .05, .05) if n % 2 == 0 else Color(.04, .04, .05)
			q.box(Vector3(.05, .003, .05), ink, Vector3(0, .003, 0), Vector3(0, 45, 0))
			for s in [-1, 1]:
				q.box(Vector3(.022, .003, .032), ink, Vector3(s * .045, .003, s * .070))
		else:
			q.box(Vector3(.112, .003, .166), Color(.40, .06, .07), Vector3(0, .003, 0))
			q.box(Vector3(.05, .003, .08), Color(.62, .50, .28), Vector3(0, .0045, 0), Vector3(0, 45, 0)), turn)


static func _meat_table(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	var steel := Color(.42, .44, .46)
	b.box(Vector3(2.5, .05, .80), steel, p + Vector3(0, .84, 0))
	b.box(Vector3(2.4, .04, .70), steel.darkened(.25), p + Vector3(0, .24, 0))
	for x in [-1.16, 1.16]:
		for z in [-.32, .32]:
			b.box(Vector3(.06, .84, .06), steel.darkened(.2), p + Vector3(x, .42, z))
	var top := p + Vector3(0, .87, 0)
	b.stuff = Bake.WOOD
	b.box(Vector3(.92, .09, .60), WOOD.lightened(.22), top + Vector3(.10, .045, .02))
	b.stuff = Bake.RUBBER
	b.ball(.19, FLESH, top + Vector3(-.02, .15, .0), Vector3(1.25, .55, .9), 9)  # a joint, its bone
	b.cyl(.04, .04, .10, RIB, top + Vector3(-.25, .16, .0), Vector3(0, 0, 90), 7)
	for i in 3:  # and what was cut from it
		b.cyl(.13, .13, .035, FLESH.lightened(.04 * i), top + Vector3(.32 + i * .075, .115 + i * .022, .05), Vector3(0, 0, -14), 9)
		b.cyl(.136, .136, .022, FAT, top + Vector3(.32 + i * .075, .110 + i * .022, .05), Vector3(0, 0, -14), 9)
	for i in 6:  # sausages in a tray
		b.limb(top + Vector3(-1.05 + i * .09, .06, -.20), top + Vector3(-1.03 + i * .09, .06, .16), .036, .036, Color(.44, .17, .13).darkened(r(0, .15)), 6)
	b.stuff = Bake.STEEL
	b.box(Vector3(.62, .02, .50), steel.lightened(.12), top + Vector3(-.82, .012, -.02))
	b.box(Vector3(.24, .012, .15), Color(.56, .58, .60), top + Vector3(.86, .02, .06), Vector3(0, 28, 0))  # the cleaver
	b.box(Vector3(.17, .03, .04), Color(.16, .11, .08), top + Vector3(1.04, .02, -.09), Vector3(0, 28, 0))
	b.stuff = Bake.GLAZE
	for q in [[.14, .30, .09], [.60, .22, .06], [.84, .16, .05]]:
		b.cyl(q[2], q[2], .004, POOL, top + Vector3(q[0], .005, q[1]), Vector3.ZERO, 8)
	b.stuff = -1


static func _coffee_table(b: Bake, p: Vector3, cups: bool = false) -> void:
	_plank_table(b, p, 3.35, 1.0)
	var top := p + Vector3(-.35, .79, -.06)
	var c := Color(.13, .135, .145)
	b.stuff = Bake.PAINT  # the machine
	b.box(Vector3(.58, .07, .52), c, top + Vector3(0, .035, 0))
	b.box(Vector3(.58, .74, .20), c.lightened(.04), top + Vector3(0, .40, -.16))
	b.box(Vector3(.60, .24, .50), c.lightened(.08), top + Vector3(0, .70, 0))
	b.box(Vector3(.62, .03, .52), Color(.48, .10, .07), top + Vector3(0, .83, 0))
	b.stuff = Bake.STEEL
	b.box(Vector3(.46, .13, .012), Color(.38, .40, .42), top + Vector3(0, .70, .255))
	b.cyl(.17, .17, .012, Color(.30, .31, .33), top + Vector3(0, .076, .07), Vector3.ZERO, 12)
	b.cyl(.085, .055, .10, c.darkened(.2), top + Vector3(0, .54, .07), Vector3.ZERO, 9)
	b.stuff = Bake.GLAZE  # its jug, half full
	b.cyl(.135, .155, .15, Color(.075, .040, .022), top + Vector3(0, .157, .07), Vector3.ZERO, 12)
	b.cyl(.095, .140, .13, Color(.30, .35, .37), top + Vector3(0, .297, .07), Vector3.ZERO, 12)
	b.cyl(.105, .10, .03, c, top + Vector3(0, .375, .07), Vector3.ZERO, 12)
	b.limb(top + Vector3(.12, .34, .14), top + Vector3(.23, .32, .20), .018, .018, c, 6)
	b.limb(top + Vector3(.23, .32, .20), top + Vector3(.21, .15, .20), .018, .018, c, 6)
	b.box(Vector3(.045, .045, .02), Color(1.0, .25, .12), top + Vector3(-.17, .70, .264), Vector3.ZERO, true)
	b.box(Vector3(.045, .045, .02), Color(.30, .32, .33), top + Vector3(-.08, .70, .264))
	b.stuff = Bake.CLOTH  # the bag, open, some beans out of it
	var bag := top + Vector3(.78, 0, .02)
	var foil := Color(.34, .20, .11)
	b.box(Vector3(.36, .46, .22), foil, bag + Vector3(0, .23, 0), Vector3(0, -9, 0))
	b.box(Vector3(.34, .13, .10), foil.lightened(.06), bag + Vector3(0, .51, -.02), Vector3(-10, -9, 0))
	b.box(Vector3(.26, .20, .012), Color(.66, .58, .42), bag + Vector3(.018, .24, .112), Vector3(0, -9, 0))
	b.ball(.055, Color(.10, .055, .03), bag + Vector3(.02, .245, .118), Vector3(.7, 1.0, .25), 8)
	b.stuff = Bake.GLAZE
	for i in 22:
		b.ball(.017, Color(.12, .065, .035).lightened(r(0, .05)), bag + Vector3(r(.18, .52), .010, r(-.12, .34)), Vector3(1.3, .7, .9), 5)
	if cups:  # in a row, one full
		var clays: Array[Color] = [Color(.60, .58, .52), Color(.42, .14, .10), Color(.18, .28, .36)]
		for i in 6:
			_mug(b, top + Vector3(-1.10 + (i % 3) * .19, 0, -.10 + (i / 3) * .22), clays[(i * 2 + i / 3) % 3])
		_mug(b, top + Vector3(1.45, 0, .22), clays[0])
		return
	b.stuff = Bake.CLOTH  # filters
	for i in 4:
		b.cyl(.13, .09, .025, Color(.62, .59, .50).darkened(i * .04), top + Vector3(-.75, .013 + i * .018, .05), Vector3(0, i * 20, 0), 12)
	b.stuff = -1


## sheets that flew out of his hands
static func _papers(b: Bake, floor_b: Bake, p: Vector3) -> void:
	var ink := Color(.16, .17, .22)
	for i in 21:
		var far := r(.45, 1.55) if i > 5 else r(.35, .7)
		var way := Vector2.from_angle(i * 2.4 + r(-.4, .4)) * far
		var at := p + Vector3(way.x, .022 + i * .0022, way.y - .25)
		var turn := r(0, 360)
		var paper := Color(.64, .62, .54).darkened(r(0, .16))
		if i % 7 == 6:  # crumpled
			b.stuff = Bake.CLOTH
			b.ball(.085, paper, at + Vector3(0, .05, 0), Vector3(1, .8, .9), 6)
			continue
		var tilt := Basis(Vector3.UP, deg_to_rad(turn)) 
		b.stuff = Bake.CLOTH
		b.box(Vector3(.27, .006, .37), paper, at, Vector3(0, turn, 0))
		b.stuff = Bake.PLAIN
		for k in 5:
			b.box(Vector3(r(.12, .20), .003, .013), ink, at + tilt * Vector3(-.01, .005, -.13 + k * .05), Vector3(0, turn, 0))
		if far < .75 and i % 2 == 0:  # it lies in the blood
			b.stuff = Bake.GLAZE
			b.cyl(.075, .075, .003, POOL.lightened(.04), at + tilt * Vector3(.05, .006, .09), Vector3.ZERO, 8)
	b.stuff = -1
	floor_b.stuff = -1


## what covers the vault until it's opened. `area` in tiles, at the height of its walls (`high`)
static func roof(area: Rect2, high: float) -> ArrayMesh:
	_rng.seed = 5
	var b := Bake.new()
	var c := Color(.15, .165, .20)
	b.stuff = Bake.PAINT
	b.box(Vector3(area.size.x, .10, area.size.y), c.darkened(.45), Vector3(area.get_center().x, .0, area.get_center().y))
	var nx := roundi(area.size.x / 2.5)
	var ny := roundi(area.size.y / 2.5)
	var s := Vector2(area.size.x / nx, area.size.y / ny)
	for y in ny:
		for x in nx:
			b.box(Vector3(s.x - .07, .07, s.y - .07), c.darkened(r(0, .10)), Vector3(area.position.x + (x + .5) * s.x, .08, area.position.y + (y + .5) * s.y))
	# and what closes it down to the walls, which are lower than it on the sides one looks from
	for k in [-1, 1]:
		b.box(Vector3(.08, high, area.size.y - 1.9), c.darkened(.25), Vector3(area.get_center().x + k * (area.size.x / 2 - .95), -high / 2, area.get_center().y))
	b.box(Vector3(area.size.x - 1.9, high, .08), c.darkened(.25), Vector3(area.get_center().x, -high / 2, area.end.y - .95))
	b.stuff = Bake.STEEL
	for x in range(1, nx):
		b.box(Vector3(.16, .12, area.size.y), c.lightened(.05), Vector3(area.position.x + x * s.x, .11, area.get_center().y))
	for x in nx:
		for y in range(0, ny + 1):
			for k in [-1, 1]:
				b.cyl(.045, .045, .03, c.lightened(.22), Vector3(area.position.x + (x + .5) * s.x + k * s.x * .36, .12, clampf(area.position.y + y * s.y, area.position.y + .15, area.end.y - .15)), Vector3.ZERO, 6)
	b.stuff = -1
	return b.mesh()


## Gold's propaganda, for the wall
static func poster() -> ArrayMesh:
	var b := Bake.new()
	b.wall = true
	b.stuff = Bake.PLAIN
	b.box(Vector3(1.28, 1.70, .02), Color.WHITE, Vector3.ZERO)
	var m := b.mesh()
	var look := Bake.mat("print")
	look.set_shader_parameter("picture", preload("res://assets/textures/poster_gold.png"))
	for i in m.get_surface_count():
		m.surface_set_material(i, look)
	return m


## a sack that burst open
static func _sand_spill(b: Bake, p: Vector3) -> void:
	var sand := Color(.50, .41, .27)
	var sack := Color(.36, .33, .25)
	b.stuff = Bake.EARTH
	for q in [[.30, .10, .46, .10], [.55, .26, .34, .07], [.62, -.12, .30, .06], [.20, .38, .28, .06], [.92, .10, .20, .035], [.78, .44, .16, .03]]:
		b.ball(q[2], sand.darkened(r(0, .10)), p + Vector3(q[0], 0, q[1]), Vector3(1.0, q[3] / q[2] * 2.0, .85), 10)
	for i in 14:  # and what rolled further
		b.ball(r(.015, .04), sand.darkened(r(0, .2)), p + Vector3(r(.0, 1.25), .01, r(-.45, .75)), Vector3(1, .5, 1), 5)
	b.stuff = Bake.CLOTH
	b.ball(.40, sack, p + Vector3(-.22, .13, 0), Vector3(1.05, .46, .72), 10)
	b.ball(.30, sack.darkened(.06), p + Vector3(-.40, .15, .02), Vector3(.9, .52, .86), 9)
	b.cyl(.13, .20, .16, sack.darkened(.12), p + Vector3(.17, .13, .01), Vector3(0, 0, -80), 9)  # its neck
	b.stuff = Bake.EARTH
	b.cyl(.11, .11, .02, sand.darkened(.15), p + Vector3(.255, .125, .01), Vector3(0, 0, -80), 9)
	b.stuff = Bake.PAINT
	b.box(Vector3(.26, .008, .16), Color(.16, .19, .24), p + Vector3(-.30, .305, .02), Vector3(0, 8, 0))
	b.stuff = -1


static func _bookshelf(b: Bake, p: Vector3) -> void:
	var c := WOOD.darkened(.08)
	b.stuff = Bake.WOOD
	b.box(Vector3(.96, 1.86, .04), c.darkened(.45), p + Vector3(0, .95, -.21))
	for x in [-.465, .465]:
		b.box(Vector3(.05, 1.90, .46), c, p + Vector3(x, .95, 0))
	b.box(Vector3(1.0, .06, .50), c.lightened(.08), p + Vector3(0, 1.92, 0))
	b.box(Vector3(.90, .10, .42), c.darkened(.25), p + Vector3(0, .05, 0))
	var inks: Array[Color] = [Color(.40, .11, .09), Color(.13, .24, .36), Color(.14, .30, .19), Color(.44, .34, .14), Color(.30, .28, .26), Color(.26, .14, .28), Color(.50, .47, .38)]
	for i in 4:
		var y := .11 + i * .45
		b.stuff = Bake.WOOD
		b.box(Vector3(.90, .035, .43), c.lightened(.04), p + Vector3(0, y, 0))
		b.stuff = Bake.CLOTH
		var x := -.42
		while x < .38:
			if _rng.randf() < .08:  # one is missing
				x += r(.08, .16)
				continue
			var wide := r(.035, .075)
			var tall := r(.24, .36)
			var lean := -11.0 if _rng.randf() < .10 else 0.0
			var ink: Color = inks[_rng.randi() % inks.size()].darkened(r(0, .3))
			b.box(Vector3(wide, tall, .27), ink, p + Vector3(x + wide / 2, y + .02 + tall / 2, .05), Vector3(0, 0, lean))
			if wide > .05:  # its title
				b.box(Vector3(wide * .6, .03, .004), Color(.62, .55, .34), p + Vector3(x + wide / 2, y + .02 + tall * .72, .187), Vector3(0, 0, lean))
			x += wide + (.05 if lean != 0.0 else .006)
	b.stuff = -1


## the big table of the storage, the stocktaking still spread out on it
static func _inventory(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.WOOD
	for i in 5:
		b.box(Vector3(3.2, .07, .285), WOOD.lightened(.08).darkened(r(0, .12)), p + Vector3(0, .77, -.58 + i * .29))
	b.box(Vector3(2.96, .10, 1.24), WOOD.darkened(.3), p + Vector3(0, .69, 0))
	for x in [-1.42, 1.42]:
		for z in [-.56, .56]:
			b.box(Vector3(.12, .70, .12), WOOD.darkened(.15), p + Vector3(x, .35, z))
		b.box(Vector3(.08, .08, 1.10), WOOD.darkened(.25), p + Vector3(x, .18, 0))
	b.box(Vector3(2.8, .08, .08), WOOD.darkened(.25), p + Vector3(0, .18, 0))
	var paper := Color(.66, .64, .56)
	var ink := Color(.16, .17, .22)
	for q in [[-1.18, -.36, 8], [-.62, -.40, -5], [-.02, -.38, 3], [.58, -.36, -9], [1.16, -.40, 5], [-1.20, .34, -12], [-.10, .40, 6], [1.10, .36, 14], [.46, .30, -4], [-.36, .10, 24], [.86, .02, -18]]:
		var turn := deg_to_rad(q[2])
		var at := p + Vector3(q[0], .810 + r(0, .008), q[1])
		b.stuff = Bake.CLOTH
		b.box(Vector3(.30, .006, .42), paper.darkened(r(0, .14)), at, Vector3(0, q[2], 0))
		b.stuff = Bake.PLAIN
		for k in 6:  # the list, and what has been ticked off
			var z := -.15 + k * .055
			var off := Vector3(.03, .005, z).rotated(Vector3.UP, turn)
			b.box(Vector3(r(.10, .18), .003, .014), ink, at + off, Vector3(0, q[2], 0))
			if _rng.randf() < .65:
				b.box(Vector3(.022, .003, .022), Color(.10, .34, .16), at + Vector3(-.115, .005, z).rotated(Vector3.UP, turn), Vector3(0, q[2], 0))
	b.stuff = Bake.CLOTH  # the ledger, open
	for k in [-1, 1]:
		b.box(Vector3(.30, .03, .42), paper.lightened(.08), p + Vector3(-.66 + k * .152, .826, .32), Vector3(0, 0, k * -4))
		b.stuff = Bake.PLAIN
		for i in 7:
			b.box(Vector3(.22, .003, .010), ink.lightened(.15), p + Vector3(-.66 + k * .152, .845, .17 + i * .048), Vector3(0, 0, k * -4))
		b.stuff = Bake.CLOTH
	b.box(Vector3(.66, .012, .46), Color(.30, .09, .07), p + Vector3(-.66, .811, .32))
	for i in 3:  # a pile of files
		b.box(Vector3(.32, .035, .42), [Color(.46, .36, .18), Color(.20, .28, .36), Color(.40, .16, .12)][i], p + Vector3(1.32, .825 + i * .036, -.02), Vector3(0, -8 + i * 9, 0))
	b.box(Vector3(.40, .24, .30), Color(.40, .29, .17), p + Vector3(.18, .925, .0), Vector3(0, 12, 0))  # a box being counted
	b.box(Vector3(.08, .245, .304), Color(.54, .45, .30), p + Vector3(.18, .925, .0), Vector3(0, 12, 0))
	b.stuff = Bake.GLAZE
	b.cyl(.05, .045, .12, Color(.55, .52, .44), p + Vector3(-1.02, .865, .02), Vector3.ZERO, 8)
	b.cyl(.04, .04, .006, Color(.06, .035, .02), p + Vector3(-1.02, .923, .02), Vector3.ZERO, 8)
	b.stuff = Bake.PAINT
	for q in [[-.36, .40, 30, Color(.55, .42, .08)], [.62, .16, -50, Color(.10, .18, .42)], [-.90, -.20, 80, Color(.45, .08, .07)]]:
		b.box(Vector3(.17, .014, .014), q[3], p + Vector3(q[0], .834, q[1]), Vector3(0, q[2], 0))
	b.stuff = -1


## a neon tube in its case, for the wall; `lit`: only the tube
static func neon(lit: bool) -> ArrayMesh:
	var b := Bake.new()
	if lit:
		b.cyl(.035, .035, 1.50, Color(.86, .96, 1.0), Vector3(0, 0, .13), Vector3(0, 0, 90), 8, true)
		return b.mesh()
	b.stuff = Bake.PAINT
	b.box(Vector3(1.70, .16, .09), Color(.34, .36, .38), Vector3(0, 0, .045))
	b.stuff = Bake.STEEL
	for k in [-1, 1]:
		b.box(Vector3(.06, .12, .16), Color(.26, .28, .30), Vector3(k * .80, 0, .10))
	b.stuff = Bake.GLAZE
	b.cyl(.030, .030, 1.50, Color(.24, .26, .28), Vector3(0, 0, .13), Vector3(0, 0, 90), 8)
	return b.mesh()


## a grate in the floor, over a dark shaft
static func _vent(b: Bake, floor_b: Bake, p: Vector3) -> void:
	floor_b.stuff = Bake.PLAIN
	floor_b.quad(p.x - .5, p.z - .5, p.x + .5, p.z + .5, .004, Color(.006, .007, .009))
	b.stuff = Bake.STEEL
	var c := Color(.24, .26, .28)
	for side in [-1, 1]:
		b.box(Vector3(1.0, .06, .09), c.lightened(.08), p + Vector3(0, .0, side * .455))
		b.box(Vector3(.09, .06, .82), c.lightened(.08), p + Vector3(side * .455, .0, 0))
		for k in [-1, 1]:
			b.cyl(.022, .022, .012, c.lightened(.35), p + Vector3(side * .455, .034, k * .455), Vector3.ZERO, 6)
	for i in 6:
		b.box(Vector3(.055, .05, .84), c, p + Vector3(-.325 + i * .13, -.005, 0))
	b.box(Vector3(.84, .04, .05), c.darkened(.15), p + Vector3(0, -.012, 0))
	b.stuff = -1
	floor_b.stuff = -1


## `face`: where the head points, in degrees from the south (INF: anywhere)
static func _corpse(b: Bake, floor_b: Bake, p: Vector3, who: int, face: float = INF, pool: Color = POOL) -> void:
	var kinds: Array = DEAD[who]
	var id: String = kinds[_rng.randi() % kinds.size()]
	if face != INF:  # one pool, nothing around
		floor_b.stuff = Bake.GLAZE if pool == POOL else Bake.CLOTH
		for i in 16:
			var k := r(.14, .34)
			var way := Vector2.from_angle(i * 2.4) * r(.05, .46)  # all around
			floor_b.cyl(k, k, .004, pool, p + Vector3(way.x, .011, way.y), Vector3(0, r(0, 360), 0), 11)
		floor_b.stuff = -1
	for i in 3 if id != "skeleton" and face == INF else 0:  # what he lost
		var k := .55 - i * .14
		floor_b.cyl(k, k, .004, BLOOD.darkened(.25 + i * .12), p + Vector3(r(-.3, .3), .008 + i * .004, r(-.2, .2)), Vector3(0, r(0, 360), 0), 9)
	var pose: Dictionary = Models.LYING[_rng.randi() % Models.LYING.size()]
	var f := Models.figure(id, pose, Color(.8, .78, .78))
	if face == INF:
		b.merge(f, Transform3D(Basis(Vector3.UP, r(0, TAU)), p + Vector3(0, -.02, 0)))
		return
	var mid := AABB(f._v[0][0], Vector3.ZERO)
	for v: Vector3 in f._v[0]:
		mid = mid.expand(v)
	var turn := Basis(Vector3.UP, deg_to_rad(face + (180.0 if pose["up"] < 0 else 0.0)))
	b.merge(f, Transform3D(turn, p + Vector3(0, -.02, 0) - turn * (mid.get_center() * Vector3(1, 0, 1))))


# ------------------------------------------------------------------ things that change: one mesh for each state
static func terminal(state: int) -> ArrayMesh:
	var b := Bake.new()
	var c: Color = Terminal.COLORS[state]
	b.box(Vector3(1.25, .85, .6), Color(.20, .22, .26), Vector3(0, .42, 0))
	b.box(Vector3(1.1, .08, .5), Color(.30, .33, .38), Vector3(0, .88, .1), Vector3(12, 0, 0))
	for i in 6:
		b.box(Vector3(.1, .03, .08), Color(.55, .58, .62), Vector3(-.38 + i * .15, .93, .2), Vector3(12, 0, 0))
	b.box(Vector3(1.3, .9, .2), Color(.12, .13, .15), Vector3(0, 1.45, -.15), Vector3(-8, 0, 0))
	b.box(Vector3(1.12, .72, .02), c.darkened(.82), Vector3(0, 1.45, -.03), Vector3(-8, 0, 0), true)
	for i in 5:
		var w: float = [.8, .55, .7, .35, .6][i]
		b.box(Vector3(w, .06, .02), c.darkened(.25), Vector3(-.5 + w / 2.0, 1.70 - i * .12, -.045 + i * .017), Vector3(-8, 0, 0), true)
	b.box(Vector3(.16, .16, .02), c, Vector3(0, .4, .31), Vector3.ZERO, true)
	return b.mesh()


## `len` tiles of track towards +X, from the middle of its bed at p
static func rails(b: Bake, p: Vector3, long: float, rng: RandomNumberGenerator) -> void:
	b.quad(p.x, p.z - .5, p.x + long, p.z + .56, -.03, Color(.075, .07, .07))
	for i in int(long * 2.0):
		var x := p.x + .25 + i * .5
		b.box(Vector3(.2, .06, .98), Color(.20, .145, .10).darkened(rng.randf() * .3), Vector3(x, .0, p.z))
		b.box(Vector3(.12, .05, .1), Color(.17, .165, .16), Vector3(x + rng.randf_range(.15, .35), -.01, p.z + rng.randf_range(-.45, .45)), Vector3(0, rng.randf() * 90, 0))
	for z in [-.31, .31]:
		b.box(Vector3(long, .05, .13), Color(.17, .15, .14), Vector3(p.x + long / 2.0, .045, p.z + z))
		b.box(Vector3(long, .06, .06), Color(.52, .54, .58), Vector3(p.x + long / 2.0, .10, p.z + z))


## the mouth of the tunnel in a side wall (side -1: west, 1: east), at p on the track
static func tunnel(b: Bake, p: Vector3, side: int) -> void:
	var c := Color(.30, .32, .36)
	b.box(Vector3(.06, 2.3, 1.06), Color.BLACK, p + Vector3(-side * .03, 1.15, 0), Vector3.ZERO, true)
	for z in [-.44, .6]:
		b.box(Vector3(.16, 2.4, .14), c, p + Vector3(-side * .08, 1.2, z))
	b.box(Vector3(.16, .2, 1.18), c, p + Vector3(-side * .08, 2.42, .08))
	b.box(Vector3(.18, .09, .9), Color(.72, .52, .14), p + Vector3(-side * .08, 2.42, .08))


static func station() -> ArrayMesh:
	var b := Bake.new()
	b.box(Vector3(.5, 1.0, .35), Color(.22, .24, .28), Vector3(0, .5, 0))
	b.box(Vector3(.8, .62, .3), Color(.38, .41, .46), Vector3(0, 1.25, 0), Vector3(-14, 0, 0))
	b.box(Vector3(.6, .42, .04), Color(.2, .6, 1), Vector3(0, 1.28, .16), Vector3(-14, 0, 0), true)
	return b.mesh()


static func safe(open: bool) -> ArrayMesh:
	var b := Bake.new()
	var c := Color(.33, .37, .44)
	for x in [-.55, .55]:
		b.box(Vector3(.2, .12, .5), c.darkened(.5), Vector3(x, .06, 0))
	if not open:
		b.box(Vector3(1.4, 1.25, .8), c, Vector3(0, .72, 0))
		b.box(Vector3(1.1, .95, .06), c.lightened(.12), Vector3(0, .72, .41))
		b.cyl(.2, .2, .08, Color(.6, .62, .66), Vector3(-.12, .75, .47), Vector3(90, 0, 0), 10)
		b.box(Vector3(.05, .14, .03), Color(1, .3, .2), Vector3(-.12, .84, .52), Vector3.ZERO, true)
		b.box(Vector3(.07, .4, .1), Color(.75, .58, .2), Vector3(.3, .75, .48))
	else:
		b.box(Vector3(1.4, 1.25, .1), c, Vector3(0, .72, -.35))
		for x in [-.65, .65]:
			b.box(Vector3(.1, 1.25, .8), c, Vector3(x, .72, 0))
		for y in [.14, .72, 1.3]:
			b.box(Vector3(1.4, .1, .8), c.darkened(.1), Vector3(0, y, 0))
		b.box(Vector3(.1, 1.1, 1.05), c.lightened(.12), Vector3(-.78, .72, .85), Vector3(0, -18, 0))
	return b.mesh()


## the same safe in three pieces, to open it on screen (WonMenu): its box, its door (hung on its left side) and the wheel
static func safe_parts() -> Array[ArrayMesh]:
	var c := Color(.33, .37, .44)
	var box := Bake.new()
	for x in [-.55, .55]:
		box.box(Vector3(.2, .12, .5), c.darkened(.5), Vector3(x, .06, 0))
	box.box(Vector3(1.4, 1.25, .1), c.darkened(.2), Vector3(0, .72, -.35))
	for x in [-.65, .65]:
		box.box(Vector3(.1, 1.25, .8), c, Vector3(x, .72, 0))
	for y in [.14, 1.3]:
		box.box(Vector3(1.4, .1, .8), c, Vector3(0, y, 0))
	box.box(Vector3(1.16, 1.0, .02), Color(1, .84, .42), Vector3(0, .72, -.28), Vector3.ZERO, true)
	var door := Bake.new()
	door.box(Vector3(1.38, 1.22, .1), c.lightened(.04), Vector3(.7, .72, .05))
	door.box(Vector3(1.1, .95, .06), c.lightened(.14), Vector3(.7, .72, .12))
	door.box(Vector3(.07, .4, .1), Color(.75, .58, .2), Vector3(1.1, .75, .19))
	for y in [.34, 1.1]:
		door.box(Vector3(.12, .2, .14), c.darkened(.4), Vector3(.02, y, .06))
	var wheel := Bake.new()
	wheel.cyl(.2, .2, .08, Color(.6, .62, .66), Vector3.ZERO, Vector3(90, 0, 0), 10)
	for a in 3:
		wheel.box(Vector3(.56, .05, .05), Color(.72, .74, .78), Vector3(0, 0, .06), Vector3(0, 0, a * 60))
	wheel.box(Vector3(.05, .14, .03), Color(1, .3, .2), Vector3(0, .1, .07), Vector3.ZERO, true)
	return [box.mesh(), door.mesh(), wheel.mesh()]


static func slot_machine() -> ArrayMesh:
	var b := Bake.new()
	var red := Color(.52, .09, .13)
	var gold := Color(.80, .60, .20)
	b.box(Vector3(1.5, .5, .85), red.darkened(.45), Vector3(0, .25, 0))
	b.box(Vector3(1.4, 1.5, .7), red, Vector3(0, 1.2, -.05))
	b.box(Vector3(1.5, .14, .95), gold, Vector3(0, .86, .08), Vector3(12, 0, 0))
	b.box(Vector3(1.5, .5, .78), red.lightened(.08), Vector3(0, 2.15, -.03))
	b.box(Vector3(1.6, .08, .86), gold, Vector3(0, 1.92, -.02))
	b.box(Vector3(1.6, .08, .86), gold, Vector3(0, 2.42, -.02))
	b.box(Vector3(1.24, .30, .05), Color(1, .42, .82), Vector3(0, 2.17, .39), Vector3.ZERO, true)
	b.box(Vector3(1.2, .62, .06), Color(.03, .03, .05), Vector3(0, 1.4, .31))
	for i in 3:
		var x := -.38 + i * .38
		b.box(Vector3(.32, .52, .05), Color(.95, .93, .82), Vector3(x, 1.4, .345), Vector3.ZERO, true)
		if i == 0:
			b.box(Vector3(.16, .16, .03), Color(.85, .1, .12), Vector3(x, 1.4, .385), Vector3(0, 0, 45), true)
		elif i == 1:
			b.box(Vector3(.17, .05, .03), Color(.1, .3, .8), Vector3(x, 1.48, .385), Vector3.ZERO, true)
			b.box(Vector3(.05, .20, .03), Color(.1, .3, .8), Vector3(x + .03, 1.38, .385), Vector3(0, 0, -20), true)
		else:
			b.box(Vector3(.10, .22, .03), Color(.1, .6, .25), Vector3(x, 1.4, .385), Vector3.ZERO, true)
	b.box(Vector3(.5, .07, .07), Color(.05, .05, .06), Vector3(0, .62, .44))
	b.limb(Vector3(.72, 1.0, .05), Vector3(.92, 1.05, .05), .06, .06, gold, 6)
	b.limb(Vector3(.92, 1.05, .05), Vector3(.95, 1.72, .12), .045, .04, Color(.6, .62, .66), 6)
	b.ball(.11, Color(.9, .12, .12), Vector3(.95, 1.78, .13), Vector3.ONE, 7)
	for x in [-.62, .62]:
		for k in 4:
			b.ball(.035, Color(1, .85, .4), Vector3(x, 1.05 + k * .22, .32), Vector3.ONE, 5, true)
	return b.mesh()


## the city's memorial: black stone on two steps, columns of names, candles and what people left
static func memorial() -> ArrayMesh:
	var b := Bake.new()
	var stone := Color(.115, .115, .13)
	var step := Color(.34, .32, .29)
	var gold := Color(.62, .44, .16)
	b.box(Vector3(5.0, .16, 1.7), step, Vector3(0, .08, 0))
	b.box(Vector3(4.4, .16, 1.3), step.lightened(.06), Vector3(0, .24, -.05))
	b.box(Vector3(3.1, 2.5, .5), stone, Vector3(0, 1.55, 0))
	b.prism(Vector3(3.1, .45, .5), stone, Vector3(0, 3.02, 0))
	b.box(Vector3(2.8, .05, .03), gold, Vector3(0, 1.58, .26))
	for x in [-1.28, 1.28]:
		b.box(Vector3(.05, 2.1, .03), gold.darkened(.2), Vector3(x, 1.55, .26))
	_rng.seed = 11
	for side in [-1, 1]:  # two lower wings, and everybody's name on them
		b.box(Vector3(1.0, 1.7, .4), stone.lightened(.03), Vector3(side * 2.05, 1.15, .06), Vector3(0, side * -14, 0))
		for i in 8:
			b.box(Vector3(r(.4, .74), .035, .02), stone.lightened(.28), Vector3(side * 2.05, 1.84 - i * .17, .30), Vector3(0, side * -14, 0))
	for i in 7:
		for x in [-.86, 0, .86]:
			b.box(Vector3(r(.4, .74), .03, .02), stone.lightened(.28), Vector3(x, 1.44 - i * .13, .26))
	for i in 9:  # candles
		var at := Vector3(-2.1 + i * .52 + r(-.1, .1), .32, r(.45, .72))
		var h := r(.10, .26)
		b.cyl(.05, .055, h, Color(.80, .74, .60), at + Vector3(0, h / 2, 0), Vector3.ZERO, 6)
		b.ball(.035, Color(1, .74, .32), at + Vector3(0, h + .05, 0), Vector3(.8, 1.7, .8), 5, true)
	for i in 5:  # flowers, a helmet
		var at := Vector3(-1.5 + i * .8, .36, r(.72, .84))
		b.limb(at, at + Vector3(r(-.1, .1), .04, .34), .015, .01, Color(.20, .28, .14), 4)
		b.ball(.07, [Color(.55, .10, .12), Color(.70, .62, .50)][i % 2], at + Vector3(0, .06, .36), Vector3(1, .7, 1), 6)
	b.ball(.2, Color(.27, .29, .22), Vector3(1.75, .44, .66), Vector3(1, .75, 1.15), 8)
	_left_there(b)
	return b.mesh()


## at the foot of the steps: the photos of those they lost, flowers, candles, a child's bear
static func _left_there(b: Bake) -> void:
	for i in 9:
		var at := Vector3(-2.25 + i * .56 + r(-.05, .05), 0, .98 + (.22 if i % 2 else 0.0))
		var w := r(.24, .32)
		var tall := w * 1.28
		var frame := Bake.new()
		frame.stuff = Bake.WOOD
		frame.box(Vector3(w + .06, tall + .06, .035), [Color(.30, .16, .07), Color(.10, .09, .085), Color(.50, .38, .15)][i % 3], Vector3(0, tall / 2 + .03, 0))
		frame.stuff = Bake.GLAZE
		var paper: Color = [Color(.62, .56, .44), Color(.50, .52, .52), Color(.60, .50, .38)][_rng.randi() % 3]
		frame.box(Vector3(w, tall, .006), paper, Vector3(0, tall / 2 + .03, .020))
		var skin: Color = [Color(.55, .38, .27), Color(.36, .23, .15), Color(.66, .50, .38)][_rng.randi() % 3]
		var hair: Color = [Color(.10, .07, .05), Color(.30, .18, .08), Color(.42, .40, .38)][_rng.randi() % 3]
		var both := i % 4 == 2  # two of them on this one
		var heads: Array[int] = []
		heads.assign([-1, 1] if both else [0])
		for k in heads:
			var x := k * w * .22
			var size := w * (.17 if both else .22)
			frame.ball(size, Color(.16, .20, .27).lerp(Color(.34, .12, .10), _rng.randf()), Vector3(x, tall * .20 + .03, .022), Vector3(1.55, 1.05, .05), 9)
			frame.ball(size, hair, Vector3(x, tall * .62 + .03, .022), Vector3(.92, 1.12, .05), 9)
			frame.ball(size * .80, skin, Vector3(x, tall * .58 + .03, .025), Vector3(.86, 1.05, .05), 9)
		b.merge(frame, Transform3D(Basis.from_euler(Vector3(deg_to_rad(-20), deg_to_rad(r(-16, 16)), 0)), at))
	for i in 11:  # bunches of flowers, in paper
		var at := Vector3(-2.45 + i * .49 + r(-.08, .08), .03, 1.42 + r(-.12, .16))
		var way := Vector3(r(-.4, .4), 0, 1).normalized()
		b.stuff = Bake.CLOTH
		b.limb(at + way * .22, at - way * .10 + Vector3(0, .05, 0), .03, .10, [Color(.62, .60, .54), Color(.40, .30, .18), Color(.55, .44, .46)][i % 3], 7)
		var c: Color = [Color(.62, .06, .07), Color(.80, .76, .66), Color(.70, .48, .10), Color(.44, .16, .42)][_rng.randi() % 4]
		for k in 6:
			b.ball(.052, c.darkened(r(0, .25)), at - way * r(.12, .22) + Vector3(r(-.10, .10), r(.05, .13), 0), Vector3(1, .8, 1), 6)
		for k in 3:
			b.limb(at - way * .10 + Vector3(0, .06, 0), at - way * .26 + Vector3(r(-.14, .14), r(.03, .10), 0), .012, .004, Color(.13, .22, .09), 4)
	for q in [[-1.95, 1.72], [-.62, 1.66], [.86, 1.74], [2.12, 1.62]]:
		var h := r(.10, .18)
		b.stuff = Bake.GLAZE
		b.cyl(.055, .055, h, Color(.62, .10, .08), Vector3(q[0], h / 2, q[1]), Vector3.ZERO, 8)
		b.ball(.03, Color(1, .74, .32), Vector3(q[0], h + .04, q[1]), Vector3(.8, 1.7, .8), 5, true)
	b.stuff = Bake.CLOTH  # the bear
	var fur := Color(.34, .20, .10)
	var sat := Vector3(1.42, 0, 1.70)
	b.ball(.13, fur, sat + Vector3(0, .13, 0), Vector3(1, 1.1, .9), 9)
	b.ball(.10, fur.lightened(.04), sat + Vector3(.02, .32, .01), Vector3.ONE, 9)
	for k in [-1, 1]:
		b.ball(.040, fur.darkened(.1), sat + Vector3(.02 + k * .08, .40, 0), Vector3.ONE, 6)
		b.limb(sat + Vector3(k * .08, .06, .03), sat + Vector3(k * .13, .05, .20), .05, .045, fur, 6)
		b.limb(sat + Vector3(k * .11, .20, 0), sat + Vector3(k * .19, .09, .08), .042, .035, fur, 6)
		b.ball(.012, Color(.01, .01, .01), sat + Vector3(.02 + k * .035, .34, .095), Vector3.ONE, 5)
	b.stuff = -1


## the tiny drone Gold makes: brass and amber
static func gold_drone() -> ArrayMesh:
	var b := Bake.new()
	var brass := Color(.68, .48, .18)
	var dark := Color(.15, .14, .16)
	b.ball(.13, brass, Vector3.ZERO, Vector3(1, .8, 1.15), 8)
	b.ball(.055, Color(1, .60, .15), Vector3(0, .01, .13), Vector3.ONE, 6, true)
	b.cyl(.018, .018, .20, dark, Vector3(0, -.08, .14), Vector3(90, 0, 0), 6)
	for x in [-1, 1]:
		b.limb(Vector3(x * .1, .04, 0), Vector3(x * .25, .09, 0), .018, .014, dark, 4)
		b.cyl(.13, .13, .012, Color(.50, .48, .44), Vector3(x * .25, .11, 0), Vector3.ZERO, 9)
		b.cyl(.025, .025, .05, brass, Vector3(x * .25, .10, 0), Vector3.ZERO, 6)
	return b.mesh()


## his stasis module: a caged blue core
static func stasis_module() -> ArrayMesh:
	var b := Bake.new()
	var brass := Color(.68, .48, .18)
	b.cyl(.20, .24, .10, Color(.17, .16, .18), Vector3(0, .05, 0), Vector3.ZERO, 8)
	b.ball(.16, Color(.30, .68, 1.0), Vector3(0, .28, 0), Vector3.ONE, 8, true)
	for i in 4:
		var d := Vector3(cos(TAU * i / 4 + .4), 0, sin(TAU * i / 4 + .4))
		b.limb(d * .20 + Vector3(0, .08, 0), d * .23 + Vector3(0, .30, 0), .025, .022, brass, 5)
		b.limb(d * .23 + Vector3(0, .30, 0), d * .08 + Vector3(0, .50, 0), .022, .02, brass, 5)
	b.cyl(.07, .11, .07, brass, Vector3(0, .52, 0), Vector3.ZERO, 8)
	return b.mesh()


## a dispenser: a glass front with its shelves of bottles (drugs) or cartridges (ammo), a lit sign, its keys, a tray
static func dispenser(sells: String = "drugs") -> ArrayMesh:
	var b := Bake.new()
	var for_ammo := sells == "ammo"
	var shell := Color(.27, .30, .20) if for_ammo else Color(.62, .68, .68)
	var glow := Color(1.0, .62, .22) if for_ammo else Color(.30, .95, .62)
	b.stuff = Bake.PAINT if for_ammo else Bake.GLAZE
	b.box(Vector3(1.4, .3, .7), shell.darkened(.55), Vector3(0, .15, 0))
	b.box(Vector3(1.36, 2.0, .60), shell, Vector3(0, 1.3, -.03))
	b.box(Vector3(1.46, .12, .72), shell.darkened(.35), Vector3(0, 2.34, -.01))
	for x in [-.66, .66]:  # its edges
		b.box(Vector3(.07, 1.98, .66), shell.darkened(.25), Vector3(x, 1.3, -.01))
	b.box(Vector3(.96, 1.30, .03), shell.darkened(.4), Vector3(-.17, 1.55, .28))
	b.stuff = Bake.RUBBER
	b.box(Vector3(.86, 1.2, .04), Color(.03, .05, .05), Vector3(-.17, 1.55, .29))
	for i in 3:
		var y := 1.08 + i * .38
		b.stuff = Bake.STEEL
		b.box(Vector3(.84, .03, .10), shell.darkened(.2), Vector3(-.17, y - .1, .33))
		for k in 4:
			var at := Vector3(-.47 + k * .2, y, .35)
			if for_ammo:
				var tip: Color = [Color(.72, .34, .16), Color(1.0, .50, .15), Color(.40, .75, .95), Color(.50, .85, .30)][i if k > 1 else 0]
				if i == 1 and k < 2:  # a box of them
					b.stuff = Bake.PAINT
					b.box(Vector3(.17, .16, .09), Color(.34, .10, .07), at + Vector3(0, -.01, 0))
					b.box(Vector3(.12, .05, .01), Color(.75, .68, .42), at + Vector3(0, .02, .048))
					continue
				b.stuff = Bake.STEEL
				for x in [-.045, .045]:
					b.cyl(.034, .034, .16, Color(.70, .50, .17), at + Vector3(x, -.01, 0), Vector3.ZERO, 7)
					b.cyl(.004, .031, .09, tip, at + Vector3(x, .115, 0), Vector3.ZERO, 7)
			else:
				b.stuff = Bake.GLAZE
				var c: Color = [Color(.85, .30, .22), Color(.90, .88, .80), Color(.25, .55, .85), Color(.85, .62, .18)][(i + k) % 4]
				b.cyl(.06, .06, .18, c, at, Vector3.ZERO, 7)
				b.cyl(.035, .035, .06, Color(.92, .92, .9), at + Vector3(0, .12, 0), Vector3.ZERO, 6)
	if for_ammo:  # a lit cartridge
		b.box(Vector3(.10, .20, .04), glow, Vector3(.46, 1.86, .30), Vector3.ZERO, true)
		b.box(Vector3(.10, .10, .04), glow, Vector3(.46, 1.985, .30), Vector3(0, 0, 45), true)
		b.box(Vector3(.14, .03, .04), glow, Vector3(.46, 1.73, .30), Vector3.ZERO, true)
		b.stuff = Bake.PAINT
		for i in 5:
			b.box(Vector3(.13, .12, .72), Color(.72, .52, .12), Vector3(-.54 + i * .27, .17, 0))
	else:
		for size: Vector3 in [Vector3(.3, .09, .04), Vector3(.09, .3, .04)]:
			b.box(size, glow, Vector3(.46, 1.92, .30), Vector3.ZERO, true)
	b.box(Vector3(.24, .16, .04), glow.darkened(.2), Vector3(.46, 1.54, .30), Vector3.ZERO, true)
	b.stuff = Bake.RUBBER
	for i in 6:
		b.box(Vector3(.06, .05, .03), Color(.6, .62, .6), Vector3(.38 + (i % 3) * .08, 1.36 - (i / 3) * .08, .30))
	b.box(Vector3(.9, .26, .06), Color(.03, .04, .04), Vector3(-.12, .62, .29))
	b.stuff = Bake.STEEL
	b.box(Vector3(.94, .05, .2), shell.darkened(.3), Vector3(-.12, .47, .36))
	return b.mesh()


## what a player put on the ground
static func dropped(kind: String) -> ArrayMesh:
	match Game.base_kind(kind):
		"medkit":
			return medpack()
		"key":
			return key(DroppedItem.COLORS["key"])
		"chip":
			return chip()
		"ammo":
			return ammo()
		"overcharge":
			return overcharge()
	return shield()


static func chip() -> ArrayMesh:
	var b := Bake.new()
	var pink := Color(.80, .16, .50)
	b.cyl(.24, .24, .08, Color(.95, .95, .95), Vector3.ZERO, Vector3(90, 0, 0), 16)
	b.cyl(.17, .17, .09, pink, Vector3.ZERO, Vector3(90, 0, 0), 14)
	b.cyl(.07, .07, .10, Color(.95, .95, .95), Vector3.ZERO, Vector3(90, 0, 0), 10)
	for a in 6:
		b.box(Vector3(.06, .07, .09), pink, Vector3(cos(TAU * a / 6), sin(TAU * a / 6), 0) * .21, Vector3(0, 0, 60 * a - 90))
	return b.mesh()


## the dispenser's shield: a cell full of blue light
static func shield() -> ArrayMesh:
	var b := Bake.new()
	var steel := Color(.42, .46, .52)
	b.cyl(.13, .13, .34, Color(.18, .50, .95), Vector3.ZERO, Vector3.ZERO, 8, true)
	for y in [-.21, .21]:
		b.cyl(.18, .18, .1, steel, Vector3(0, y, 0), Vector3.ZERO, 8)
	b.cyl(.07, .1, .08, steel.darkened(.3), Vector3(0, .3, 0), Vector3.ZERO, 8)
	for a in 4:
		var d := Vector3(cos(TAU * a / 4 + .4), 0, sin(TAU * a / 4 + .4)) * .155
		b.box(Vector3(.035, .36, .035), steel, d)
	return b.mesh()


## the ammo dispenser's overcharge cell: a squat battery, its core glowing orange between two coils
static func overcharge() -> ArrayMesh:
	var b := Bake.new()
	var dark := Color(.16, .16, .17)
	var core := Color(1.0, .50, .12)
	b.stuff = Bake.STEEL
	for x in [-.17, .17]:
		b.cyl(.13, .13, .10, dark.lightened(.12), Vector3(x, -.17, 0), Vector3.ZERO, 8)
		b.cyl(.13, .13, .08, dark.lightened(.12), Vector3(x, .17, 0), Vector3.ZERO, 8)
		b.cyl(.085, .085, .30, core, Vector3(x, 0, 0), Vector3.ZERO, 8, true)
		for i in 3:
			b.cyl(.108, .108, .03, Color(.52, .30, .12), Vector3(x, -.08 + i * .08, 0), Vector3.ZERO, 8)
		b.cyl(.045, .045, .06, Color(.62, .60, .55), Vector3(x, .235, 0), Vector3.ZERO, 7)
	b.stuff = Bake.PAINT
	b.box(Vector3(.62, .07, .30), Color(.62, .44, .08), Vector3(0, -.23, 0))
	b.box(Vector3(.10, .36, .16), dark, Vector3(0, 0, 0))
	b.stuff = Bake.RUBBER
	b.limb(Vector3(-.17, .27, 0), Vector3(.17, .27, 0), .022, .022, Color(.05, .05, .055), 6)
	return b.mesh()


static func res_stone(spent: bool) -> ArrayMesh:
	var b := Bake.new()
	var c := Color(.40, .42, .48)
	b.cyl(.55, .7, .16, c.darkened(.35), Vector3(0, .08, 0), Vector3.ZERO, 8)
	if spent:
		b.prism(Vector3(.6, .55, .3), c, Vector3(-.15, .42, 0), Vector3(0, 0, 12))
		for q in [[.4, .15, .2], [.5, .12, -.15], [-.5, .14, .25]]:
			b.box(Vector3(.26, .2, .22), c.darkened(.1), Vector3(q[0], q[1] + .1, q[2]), Vector3(20, q[0] * 90, 14))
	else:
		b.box(Vector3(.62, 1.25, .3), c, Vector3(0, .78, 0))
		b.cyl(.31, .31, .3, c, Vector3(0, 1.4, 0), Vector3(90, 0, 0), 10)
		for q in [[0, 1.35, .16], [-.12, 1.1, .1], [.12, 1.1, .1], [0, .85, .2], [-.1, .6, .1], [.1, .6, .1]]:
			b.box(Vector3(q[2], .06, .02), Color(.55, .88, 1), Vector3(q[0], q[1], .16), Vector3.ZERO, true)
	return b.mesh()


static func relic(area: String, taken: bool) -> ArrayMesh:
	var b := Bake.new()
	var base := Color(.36, .39, .45)
	match area:
		"laboratory":  # the serum, in a cabinet
			b.box(Vector3(1.1, .8, .55), base, Vector3(0, .4, 0))
			b.box(Vector3(1.1, .08, .55), base.lightened(.2), Vector3(0, 1.62, 0))
			for x in [-.5, .5]:
				b.box(Vector3(.08, .8, .5), base.lightened(.1), Vector3(x, 1.2, 0))
			b.box(Vector3(1.0, .75, .04), Color(.35, .62, .62), Vector3(0, 1.2, -.22))
			if not taken:
				b.cyl(.1, .1, .36, Color(1, .78, .2), Vector3(0, 1.03, 0), Vector3.ZERO, 8, true)
				b.cyl(.06, .1, .1, Color(.8, .85, .9), Vector3(0, 1.26, 0), Vector3.ZERO, 8)
		"cantina":  # the espresso machine
			b.box(Vector3(1.9, .8, .7), WOOD, Vector3(0, .4, 0))
			b.box(Vector3(2.0, .08, .8), WOOD.lightened(.15), Vector3(0, .84, 0))
			b.box(Vector3(1.0, .7, .5), Color(.62, .64, .68), Vector3(0, 1.24, -.05))
			b.box(Vector3(1.0, .12, .7), Color(.45, .47, .52), Vector3(0, 1.6, 0))
			for x in [-.2, .2]:
				b.cyl(.06, .06, .14, Color(.15, .15, .17), Vector3(x, 1.3, .26))
			b.ball(.05, Color(1, .4, .2) if not taken else Color(.2, .08, .06), Vector3(.38, 1.45, .22), Vector3.ONE, 5, not taken)
			if not taken:
				b.cyl(.1, .07, .14, Color(.92, .9, .85), Vector3(-.2, .96, .28), Vector3.ZERO, 8)
		"junkyard":  # the overclock chip, in a rack
			b.box(Vector3(1.1, 1.7, .55), Color(.10, .15, .12), Vector3(0, .85, 0))
			for i in 3:
				b.box(Vector3(r(.3, .8), .04, .02), Color(.3, 1, .5), Vector3(-.05, 1.5 - i * .13, .285), Vector3.ZERO, not taken)
			b.box(Vector3(.46, .46, .05), Color(.05, .07, .06), Vector3(0, .8, .28))
			if not taken:
				b.box(Vector3(.3, .3, .06), Color(.3, .85, 1), Vector3(0, .8, .31), Vector3.ZERO, true)
			for i in 6:
				b.box(Vector3(.05, .09, .02), Color(.8, .62, .2), Vector3(-.3 + i * .12, .4, .285))
		"bridge":  # the deflector
			b.cyl(.3, .5, .5, Color(.16, .20, .32), Vector3(0, .25, 0), Vector3.ZERO, 8)
			b.cyl(.12, .2, .5, base, Vector3(0, .7, 0), Vector3.ZERO, 8)
			b.hoop(.46, .06, base.lightened(.1), Vector3(0, 1.35, 0), Vector2.ONE, 12)
			if not taken:
				b.ball(.36, Color(.35, .75, 1), Vector3(0, 1.35, 0), Vector3(1, 1, .5), 9, true)
		_:  # a floppy disk in its reader
			var c: Color = Game.RELICS[area].get("color", Color.WHITE)
			b.box(Vector3(.95, .8, .6), base, Vector3(0, .4, 0))
			b.box(Vector3(.7, .06, .1), Color(.05, .05, .06), Vector3(0, .81, 0))
			b.box(Vector3(.5, .14, .02), Color(.1, .11, .13), Vector3(0, .45, .31))
			if not taken:
				b.box(Vector3(.78, .8, .08), c, Vector3(0, 1.2, 0))
				b.box(Vector3(.44, .26, .1), Color(.75, .78, .82), Vector3(0, 1.47, 0))
				b.box(Vector3(.56, .32, .1), Color(.92, .92, .9), Vector3(0, 1.05, 0))
	return b.mesh()


static func medpack() -> ArrayMesh:
	var b := Bake.new()
	b.box(Vector3(.5, .3, .36), Color(.92, .92, .9), Vector3(0, .15, 0))
	b.box(Vector3(.26, .02, .09), Color(1, .1, .1), Vector3(0, .31, 0), Vector3.ZERO, true)
	b.box(Vector3(.09, .02, .26), Color(1, .1, .1), Vector3(0, .312, 0), Vector3.ZERO, true)
	return b.mesh()


## an open tin, its rounds standing in it
static func ammo() -> ArrayMesh:
	var b := Bake.new()
	var tin := Color(.30, .36, .20)
	b.box(Vector3(.56, .30, .34), tin, Vector3(0, .15, 0))
	b.box(Vector3(.60, .05, .38), tin.darkened(.35), Vector3(0, .28, 0))
	b.box(Vector3(.58, .32, .04), tin.darkened(.15), Vector3(0, .44, -.20), Vector3(-14, 0, 0))
	b.box(Vector3(.30, .10, .02), Color(.88, .74, .25), Vector3(0, .14, .175))
	for i in 4:
		for z in [-.07, .08]:
			b.cyl(.045, .045, .16, Color(.85, .62, .22), Vector3(-.19 + i * .127, .36, z), Vector3.ZERO, 7)
			b.cyl(.0, .045, .09, Color(.80, .40, .22), Vector3(-.19 + i * .127, .485, z), Vector3.ZERO, 7)
	return b.mesh()


static func tape() -> ArrayMesh:
	var b := Bake.new()
	var pink := Game.TAPE_COLOR
	b.box(Vector3(.78, .50, .12), Color(.10, .10, .14), Vector3.ZERO)
	b.box(Vector3(.84, .06, .14), pink, Vector3(0, .25, 0), Vector3.ZERO, true)
	b.box(Vector3(.84, .06, .14), pink, Vector3(0, -.25, 0), Vector3.ZERO, true)
	b.box(Vector3(.66, .30, .14), Color(.92, .88, .78), Vector3(0, .04, 0))
	b.box(Vector3(.66, .06, .15), Color(.25, .75, .95), Vector3(0, .14, 0), Vector3.ZERO, true)
	b.box(Vector3(.46, .14, .15), Color(.05, .05, .07), Vector3(0, .01, 0))
	for x in [-.14, .14]:
		b.cyl(.055, .055, .17, Color(.95, .95, .95), Vector3(x, .01, 0), Vector3(90, 0, 0), 8)
	b.box(Vector3(.36, .07, .15), Color(.22, .22, .28), Vector3(0, -.19, 0))
	return b.mesh()


static func key(c: Color) -> ArrayMesh:
	var b := Bake.new()
	b.hoop(.17, .05, c, Vector3(0, .34, 0), Vector2.ONE, 9, true)
	b.box(Vector3(.09, .5, .07), c, Vector3(0, -.05, 0), Vector3.ZERO, true)
	for y in [-.26, -.12]:
		b.box(Vector3(.2, .08, .07), c, Vector3(.12, y, 0), Vector3.ZERO, true)
	return b.mesh()


## a shut door across `size` tiles: two leaves (each its own mesh, centred on the opening) and its lock
static func door_leaf(size: Vector2, side: float, tall: float, kind: String, c: Color) -> ArrayMesh:
	var b := Bake.new()
	b.wall = true
	var wide := size.x >= size.y
	var w := (size.x if wide else size.y) / 2.0
	var put := func(s: Vector3, col: Color, at: Vector3, glows: bool = false) -> void:
		b.box(s if wide else Vector3(s.z, s.y, s.x), col, at if wide else Vector3(at.z, at.y, at.x), Vector3.ZERO, glows)
	if kind == "wall":  # concrete, taller than anybody, with a gate's stripes and its red lights
		for i in 4:
			var at := side * w * (i + .5) / 4
			put.call(Vector3(w / 4 - .04, tall, 1.5), Color(.33, .33, .32).darkened(.06 * (i % 2)), Vector3(at, tall / 2, 0))
			put.call(Vector3(w / 4 * .55, .3, 1.54), Color(.80, .60, .12), Vector3(at, .5, 0))
			put.call(Vector3(w / 4 - .2, .5, 1.54), Color(.25, .25, .25), Vector3(at, 1.6, 0))
		put.call(Vector3(w, .1, 1.56), Color(1, .2, .14), Vector3(side * w / 2, 2.25, 0), true)
		return b.mesh()
	if kind == "wood":  # planks held by two bars
		var plank := Color(.27, .165, .085)
		b.stuff = Bake.WOOD
		var many := int(w / .24)
		for i in many:
			put.call(Vector3(w / many - .012, tall, .14), plank.darkened(.12 * (i % 3) * .5), Vector3(side * (i + .5) / many * w, tall / 2, 0))
		for y in [.45, tall - .45]:
			put.call(Vector3(w - .10, .20, .22), plank.darkened(.3), Vector3(side * w / 2, y, 0))
		b.stuff = Bake.STEEL
		put.call(Vector3(.09, .30, .30), Color(.12, .12, .125), Vector3(side * .16, 1.05, 0))
		b.stuff = -1
		return b.mesh()
	if kind == "office":  # painted, with a window and a bar to push
		var paint := Color(.40, .46, .47)
		var trim := Color(.17, .33, .27)
		put.call(Vector3(w, .95, .20), paint, Vector3(side * w / 2, .475, 0))
		put.call(Vector3(w, .30, .20), paint, Vector3(side * w / 2, tall - .15, 0))
		for x in [.09, w - .09]:
			put.call(Vector3(.18, tall, .20), paint, Vector3(side * x, tall / 2, 0))
		b.stuff = Bake.GLAZE
		put.call(Vector3(w - .34, tall - 1.2, .06), Color(.10, .17, .19), Vector3(side * w / 2, .93 + (tall - 1.2) / 2, 0))
		b.stuff = -1
		put.call(Vector3(w - .02, .24, .22), trim, Vector3(side * w / 2, .14, 0))
		put.call(Vector3(w - .30, .07, .34), Color(.55, .57, .58), Vector3(side * w / 2, .90, 0))
		put.call(Vector3(.03, tall, .22), Color(.06, .07, .07), Vector3(side * .015, tall / 2, 0))
		return b.mesh()
	if kind == "cold":  # insulated, with a long handle
		var white := Color(.62, .66, .68)
		put.call(Vector3(w, tall, .40), white, Vector3(side * w / 2, tall / 2, 0))
		put.call(Vector3(w - .24, tall - .3, .46), white.lightened(.12), Vector3(side * w / 2, tall / 2, 0))
		put.call(Vector3(w - .10, .34, .50), Color(.40, .43, .45), Vector3(side * w / 2, .20, 0))
		put.call(Vector3(.05, tall, .48), Color(.07, .08, .09), Vector3(side * .025, tall / 2, 0))
		put.call(Vector3(.09, .80, .62), Color(.30, .33, .36), Vector3(side * .20, 1.15, 0))
		put.call(Vector3(.40, .20, .48), Color(.20, .48, .72), Vector3(side * w * .55, 1.72, 0))
		return b.mesh()
	var steel := {"shutter": Color(.27, .28, .32), "vault": Color(.35, .36, .44)}.get(kind, Color(.30, .33, .38)) as Color
	put.call(Vector3(w, tall, .42), steel, Vector3(side * w / 2, tall / 2, 0))
	put.call(Vector3(w - .2, tall - .5, .47), steel.darkened(.2), Vector3(side * w / 2, tall / 2 + .1, 0))
	var n := int(w / .36)
	for i in n:  # hazard stripes along its foot
		put.call(Vector3(w / n * .5, .22, .49), Color(.80, .60, .12), Vector3(side * (i + .5) / n * w, .22, 0))
	if kind == "shutter":
		put.call(Vector3(w, .1, .5), Color(1, .22, .15), Vector3(side * w / 2, 1.1, 0), true)
	else:
		put.call(Vector3(.28, .56, .54), Color(.12, .13, .15), Vector3(side * .14, 1.1, 0))
		put.call(Vector3(.17, .34, .60), c, Vector3(side * .085, 1.1, 0), true)
	return b.mesh()


static func door_frame(size: Vector2, tall: float) -> ArrayMesh:
	var b := Bake.new()
	b.wall = true
	var wide := size.x >= size.y
	var w := (size.x if wide else size.y) / 2.0
	for side in [-1, 1]:
		b.box(Vector3(.16, tall, .7) if wide else Vector3(.7, tall, .16), Color(.24, .26, .30),
			Vector3((w - .04) * side, tall / 2, 0) if wide else Vector3(0, tall / 2, (w - .04) * side))
	return b.mesh()


## a vent without its cover: a frame, and a duct that goes off into the dark. It stands out from the wall, whose
## panels would hide it; its depth is painted, each section smaller and darker (seen from above: a bit higher too)
static func vent_hole() -> ArrayMesh:
	var b := Bake.new()
	b.wall = true
	var shades := [.15, .095, .055, .028, .010, .002]
	for i in shades.size():
		var k := 1.0 - i * .135
		var c: float = shades[i]
		b.box(Vector3(1.12 * k, .82 * k, .02), Color(c * .92, c, c * 1.12), Vector3(0, .95 + i * .022, .600 + i * .0025))
	for x in [-.40, .40]:  # the seams of its corners
		b.box(Vector3(.17, .012, .004), Color(.03, .032, .036), Vector3(x * 1.2, .95 - .335, .618), Vector3(0, 0, 38 * signf(x)))
	var steel := Color(.34, .37, .42)
	for y in [.50, 1.40]:
		b.box(Vector3(1.34, .1, .22), steel, Vector3(0, y, .60))
	for x in [-.62, .62]:
		b.box(Vector3(.1, .9, .22), steel, Vector3(x, .95, .60))
		for y in [.50, 1.40]:  # the holes its bolts were torn from
			b.box(Vector3(.05, .05, .02), Color(.02, .02, .025), Vector3(x, y, .712))
	b.box(Vector3(.34, .07, .02), steel.lightened(.1), Vector3(-.30, .60, .73), Vector3(38, 0, 12))  # what's left of a slat
	b.box(Vector3(.16, .06, .02), steel.lightened(.1), Vector3(.44, 1.30, .72), Vector3(-30, 0, -24))
	return b.mesh()


## a vent's cover: `hung` = on its wall, else around its own middle
static func vent_cover(hung: bool) -> ArrayMesh:
	var b := Bake.new()
	var o := Vector3(0, .95, .74) if hung else Vector3.ZERO
	if hung:
		b.wall = true
	var steel := Color(.46, .50, .56)
	for y in [-.36, .36]:
		b.box(Vector3(1.1, .08, .05), steel, o + Vector3(0, y, 0))
	for x in [-.51, .51]:
		b.box(Vector3(.08, .8, .05), steel, o + Vector3(x, 0, 0))
		for y in [-.36, .36]:
			b.box(Vector3(.05, .05, .07), steel.darkened(.6), o + Vector3(x, y, 0))
	for i in 5:
		b.box(Vector3(1.0, .075, .03), steel.darkened(.15), o + Vector3(0, -.24 + i * .12, 0), Vector3(35, 0, 0))
	return b.mesh()


# ------------------------------------------------------------------ the Bridge

const SHIP := Color(.36, .40, .45)
const CYAN := Color(.30, .80, 1.0)
const AMBER := Color(1.0, .66, .20)
const MINT := Color(.35, 1.0, .60)

## the Earth, as the big screen of the command room shows it: a dot for each piece of land
const EARTH: Array[String] = [
	"......#..#..#..####..........#.############...",
	".#.#######..##..#......######################.",
	".....##########.......###################.....",
	"......#######........#..################......",
	".......#####.........#################........",
	"........##..........##########..#####.........",
	"............#.......#########...#.............",
	"............####.......#####.......#.#........",
	"............######......###...................",
	".............####.......###.#.........####....",
	".............###........##...........#####....",
	".............#................................",
	"............#.................................",
]


## what a screen shows, `w` by `h`, its middle at the origin: 0 = a curve, 1 = bars, 2 = lines of text, 3 = a target, 4 = a helix
static func _readout(q: Bake, w: float, h: float, kind: int, c: Color) -> void:
	q.stuff = Bake.GLAZE
	q.box(Vector3(w, h, .02), Color(.012, .030, .045), Vector3.ZERO)
	q.stuff = Bake.PLAIN
	var z := .014
	var thin := h * .03
	match kind:
		0:
			for i in 4:
				_stroke(q, Vector2(-w * .43, h * (-.3 + i * .2)), Vector2(w * .43, h * (-.3 + i * .2)), z, thin * .4, c.darkened(.75), true)
			var last := Vector2(-w * .43, -h * .36)
			for i in 9:
				var k := (i + 1) / 9.0
				var to := Vector2(w * (-.43 + .86 * k), h * (-.36 + .72 * sin(k * PI / 2)))
				_stroke(q, last, to, z + .004, thin, c, true)
				last = to
		1:
			for i in 7:
				var tall := h * r(.15, .78)
				q.box(Vector3(w * .08, tall, .004), c if i % 3 else AMBER, Vector3(w * (-.36 + i * .12), -h * .40 + tall / 2, z), Vector3.ZERO, true)
		2:
			for i in 6:
				var long := w * r(.25, .80)
				q.box(Vector3(long, thin * 1.6, .004), c if i % 4 != 2 else AMBER, Vector3(-w * .42 + long / 2, h * (.36 - i * .145), z), Vector3.ZERO, true)
		3:
			for ring in [.40, .24]:
				for i in 14:
					var a := TAU * i / 14
					var a2 := TAU * (i + 1) / 14
					_stroke(q, Vector2(cos(a), sin(a)) * h * ring, Vector2(cos(a2), sin(a2)) * h * ring, z, thin * .7, c.darkened(.3), true)
			_stroke(q, Vector2(-h * .44, 0), Vector2(h * .44, 0), z, thin * .5, c.darkened(.5), true)
			_stroke(q, Vector2(0, -h * .44), Vector2(0, h * .44), z, thin * .5, c.darkened(.5), true)
			q.box(Vector3(h * .07, h * .07, .004), AMBER, Vector3(h * .16, h * .12, z + .004), Vector3.ZERO, true)
		4:
			for i in 12:
				var x := w * (-.43 + .86 * i / 12.0)
				var x2 := w * (-.43 + .86 * (i + 1) / 12.0)
				var y := sin(i * .9) * h * .30
				var y2 := sin((i + 1) * .9) * h * .30
				_stroke(q, Vector2(x, y), Vector2(x2, y2), z + .004, thin * 1.2, c, true)
				_stroke(q, Vector2(x, -y), Vector2(x2, -y2), z + .004, thin * 1.2, Color(.75, .35, 1.0), true)
				if absf(y) > h * .06:
					_stroke(q, Vector2(x, y), Vector2(x, -y), z, thin * .6, c.darkened(.5), true)


## a screen in its frame, leaning back
static func _monitor(b: Bake, at: Vector3, w: float, h: float, kind: int, c: Color, turn: float = 0.0) -> void:
	var q := Bake.new()
	q.stuff = Bake.PAINT
	q.box(Vector3(w + .10, h + .10, .12), Color(.12, .135, .16), Vector3(0, 0, -.065))
	_readout(q, w, h, kind, c)
	b.merge(q, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(-10)), at))


static func _keys(b: Bake, at: Vector3, w: float) -> void:
	b.stuff = Bake.RUBBER
	b.box(Vector3(w, .025, .19), Color(.06, .065, .08), at)
	var many := int(w / .062)
	for j in 3:
		b.box(Vector3(w - .05, .012, .036), Color(.34, .36, .39), at + Vector3(0, .017, -.055 + j * .053))
		for i in many - 1:
			b.box(Vector3(.008, .014, .038), Color(.06, .065, .08), at + Vector3(-w / 2 + (i + 1) * w / many, .018, -.055 + j * .053))


static func _buttons(b: Bake, at: Vector3, across: int, down: int) -> void:
	b.stuff = Bake.PLAIN
	for i in across:
		for j in down:
			var c: Color = [Color(.70, .12, .08), AMBER.darkened(.2), MINT.darkened(.35), CYAN.darkened(.3), Color(.45, .47, .50)][_rng.randi() % 5]
			b.box(Vector3(.042, .02, .032), c, at + Vector3((i - (across - 1) / 2.0) * .062, 0, (j - (down - 1) / 2.0) * .052), Vector3.ZERO, _rng.randf() < .5)


## one of the lines of the command room: three posts side by side, all facing the big screen
static func _launch_row(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(5.40, .10, .48), SHIP.darkened(.65), p + Vector3(0, .05, -.02))
	b.box(Vector3(5.44, .66, .52), SHIP.darkened(.18), p + Vector3(0, .42, -.02))
	b.box(Vector3(5.50, .06, .84), SHIP.lightened(.14), p + Vector3(0, .78, .06))
	b.box(Vector3(5.50, .03, .03), Color(.16, .34, .62), p + Vector3(0, .78, .485))
	for x in [-2.73, 2.73]:
		b.box(Vector3(.06, .80, .82), SHIP, p + Vector3(x, .42, .05))
	for k in 3:
		var at := p + Vector3((k - 1) * 2.0, 0, 0)
		b.stuff = Bake.PAINT
		b.box(Vector3(1.50, .72, .26), SHIP.darkened(.30), at + Vector3(0, 1.12, -.24), Vector3(-10, 0, 0))
		b.box(Vector3(1.54, .10, .30), SHIP.lightened(.05), at + Vector3(0, 1.50, -.31), Vector3(-10, 0, 0))
		for side in [-1, 1]:
			_monitor(b, at + Vector3(side * .36, 1.15, -.075), .58, .44, (k * 2 + side + _rng.randi() % 2) % 4 if side > 0 else (k + 1) % 4, CYAN if side < 0 else MINT)
		b.stuff = Bake.PLAIN  # the name of the post, lit
		b.box(Vector3(.46, .055, .01), AMBER, at + Vector3(0, 1.505, -.155), Vector3(-10, 0, 0), true)
		_keys(b, at + Vector3(0, .82, .28), .56)
		for side in [-1, 1]:
			_buttons(b, at + Vector3(side * .54, .818, .22), 5, 4)
		if k < 2:  # between two posts: a phone, or papers
			var mid := at + Vector3(1.0, .81, .10)
			b.stuff = Bake.PAINT
			b.box(Vector3(.22, .07, .28), Color(.52, .08, .06) if k == 0 else Color(.09, .10, .12), mid + Vector3(0, .035, 0))
			b.stuff = Bake.RUBBER
			b.box(Vector3(.055, .045, .27), Color(.05, .05, .06), mid + Vector3(-.07, .095, 0))
			b.stuff = Bake.PAINT
			for i in 3:
				b.box(Vector3(.42, .02, .02), SHIP.darkened(.6), at + Vector3(1.0, .46 + i * .06, .245))
		b.stuff = Bake.PAINT  # doors, their vents
		for side in [-1, 1]:
			b.box(Vector3(.70, .50, .02), SHIP.darkened(.08), at + Vector3(side * .37, .42, .245))
			for i in 4:
				b.box(Vector3(.44, .02, .02), SHIP.darkened(.65), at + Vector3(side * .37, .28 + i * .05, .258))
	_mug(b, p + Vector3(-1.32, .812, .34), Color(.56, .55, .50))
	_at(b, p + Vector3(2.62, .815, .22), func(o: Bake) -> void: _sheet(o, 1, Color(.14, .15, .20)), 8)
	b.stuff = -1


## the launch director's: two keys, and the button under its glass
static func _launch_desk(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(1.86, .10, .56), SHIP.darkened(.65), p + Vector3(0, .05, 0))
	b.box(Vector3(1.90, .70, .60), SHIP.darkened(.10), p + Vector3(0, .43, 0))
	b.box(Vector3(2.0, .07, .84), SHIP.lightened(.16), p + Vector3(0, .82, .05), Vector3(6, 0, 0))
	for i in 9:  # stripes along its front
		b.box(Vector3(.10, .10, .012), Color(.80, .58, .10) if i % 2 == 0 else Color(.05, .05, .06), p + Vector3(-.80 + i * .20, .70, .306))
		b.box(Vector3(.10, .10, .012), Color(.05, .05, .06) if i % 2 == 0 else Color(.80, .58, .10), p + Vector3(-.70 + i * .20, .70, .3055))
	_monitor(b, p + Vector3(-.62, 1.10, -.12), .46, .34, 0, MINT, 12)
	_monitor(b, p + Vector3(.62, 1.10, -.12), .46, .34, 3, CYAN, -12)
	b.stuff = Bake.STEEL
	b.cyl(.17, .19, .07, Color(.14, .15, .17), p + Vector3(0, .87, .10), Vector3.ZERO, 14)
	b.stuff = Bake.PLAIN
	b.cyl(.115, .125, .07, Color(1.0, .10, .06), p + Vector3(0, .93, .10), Vector3.ZERO, 14, true)
	b.stuff = Bake.GLAZE  # the glass, up
	b.box(Vector3(.40, .34, .02), Color(.40, .52, .58), p + Vector3(0, 1.05, -.12), Vector3(-14, 0, 0))
	for x in [-.36, .36]:
		b.stuff = Bake.STEEL
		b.cyl(.065, .07, .03, Color(.62, .64, .66), p + Vector3(x, .86, .16), Vector3.ZERO, 10)
		b.box(Vector3(.022, .09, .07), Color(.78, .62, .22), p + Vector3(x, .915, .16), Vector3(0, 25, 0))
		b.stuff = Bake.PLAIN
		b.box(Vector3(.05, .02, .05), MINT, p + Vector3(x, .87, .02), Vector3.ZERO, true)
	_buttons(b, p + Vector3(-.72, .845, .26), 6, 2)
	_buttons(b, p + Vector3(.72, .845, .26), 6, 2)
	b.stuff = -1


static func _screen_frame(b: Bake, p: Vector3, w: float, h: float) -> void:
	b.stuff = Bake.PAINT
	b.box(Vector3(w + .16, h + .16, .10), Color(.07, .08, .10), p)
	b.box(Vector3(w + .20, .05, .14), SHIP.darkened(.2), p + Vector3(0, h / 2 + .09, .01))
	b.box(Vector3(w + .20, .05, .14), SHIP.darkened(.2), p + Vector3(0, -h / 2 - .09, .01))
	b.stuff = Bake.GLAZE
	b.box(Vector3(w, h, .02), Color(.012, .030, .050), p + Vector3(0, 0, .055))
	b.stuff = Bake.PLAIN


## where the launch would be followed: the Earth, the path over it, and the clock that stopped
static func _big_screen(b: Bake, p: Vector3) -> void:
	_screen_frame(b, p, 7.8, 1.72)
	var q := Bake.new()
	q.stuff = Bake.PLAIN
	var left := -3.72
	var step := .122
	for i in 8:  # the grid
		_stroke(q, Vector2(left + i * .80, -.80), Vector2(left + i * .80, .80), .068, .006, Color(.03, .13, .20), true)
	for i in 5:
		_stroke(q, Vector2(left, -.70 + i * .35), Vector2(left + 5.61, -.70 + i * .35), .068, .006, Color(.03, .13, .20), true)
	for y in EARTH.size():
		var x := 0
		while x < EARTH[y].length():  # a run of land is one bar
			var from := x
			while x < EARTH[y].length() and EARTH[y][x] == "#":
				x += 1
			if x > from:
				q.box(Vector3((x - from) * step - .022, .092, .004), Color(.09, .42, .60), Vector3(left + (from + x) / 2.0 * step, .70 - y * .117, .072), Vector3.ZERO, true)
			else:
				x += 1
	for turn in 2:  # two orbits
		var last := Vector2.INF
		for i in 25:
			var k := i / 24.0
			var to := Vector2(left + 5.61 * k, sin(k * TAU + turn * .9 + .4) * .52)
			if last != Vector2.INF:
				_stroke(q, last, to, .080, .020, AMBER if turn == 0 else AMBER.darkened(.55), true)
			last = to
	var at := Vector2(left + 5.61 * .30, sin(.30 * TAU + .4) * .52)
	for i in 10:
		var a := TAU * i / 10
		_stroke(q, at + Vector2(cos(a), sin(a)) * .12, at + Vector2(cos(a + TAU / 10), sin(a + TAU / 10)) * .12, .084, .016, Color(1, .25, .15), true)
	_stroke(q, Vector2(2.02, -.80), Vector2(2.02, .80), .070, .012, Color(.10, .40, .55), true)
	for i in 3:  # 00:04:10
		_digits(q, ["00", "04", "10"][i], Vector3(2.38 + i * .58, .52, .076), .32, Color(1, .22, .12))
		if i < 2:
			for y in [.45, .59]:
				q.box(Vector3(.035, .035, .006), Color(1, .22, .12), Vector3(2.68 + i * .58, y, .076), Vector3.ZERO, true)
	for i in 6:  # go, go, no go
		var y := .18 - i * .165
		var ok := i != 3
		q.box(Vector3([.70, .52, .84, .60, .76, .46][i], .040, .004), CYAN.darkened(.25), Vector3(2.20 + [.70, .52, .84, .60, .76, .46][i] / 2.0, y, .074), Vector3.ZERO, true)
		q.box(Vector3(.26, .085, .004), MINT.darkened(.2) if ok else Color(1, .20, .12), Vector3(3.56, y, .074), Vector3.ZERO, true)
	b.merge(q, Transform3D(Basis.IDENTITY, p))
	b.stuff = -1


## beside it. `which`: 0 = the rocket and its tanks, 1 = what the engines did
static func _wall_screen(b: Bake, p: Vector3, which: int) -> void:
	_screen_frame(b, p, 2.5, 1.40)
	var q := Bake.new()
	if which == 0:
		q.stuff = Bake.PLAIN
		var line := [Vector2(-1.05, -.13), Vector2(.55, -.13), Vector2(1.02, 0), Vector2(.55, .13), Vector2(-1.05, .13), Vector2(-1.05, -.13)]  # lying on its side
		for i in line.size() - 1:
			_stroke(q, line[i] + Vector2(0, .34), line[i + 1] + Vector2(0, .34), .070, .020, CYAN, true)
		for x in [-.55, -.05, .55]:
			_stroke(q, Vector2(x, .21), Vector2(x, .47), .070, .014, CYAN.darkened(.3), true)
		for side in [-1, 1]:
			_stroke(q, Vector2(-1.05, .34 + side * .13), Vector2(-1.16, .34 + side * .26), .070, .016, CYAN, true)
			_stroke(q, Vector2(-1.16, .34 + side * .26), Vector2(-.78, .34 + side * .13), .070, .016, CYAN, true)
		for i in 4:  # how full
			var k: float = [.92, .88, .31, .95][i]
			var y := -.10 - i * .15
			q.box(Vector3(1.7, .075, .003), Color(.03, .12, .18), Vector3(-.15, y, .068), Vector3.ZERO, true)
			q.box(Vector3(1.7 * k, .075, .004), MINT.darkened(.15) if k > .5 else Color(1, .25, .15), Vector3(-1.0 + 1.7 * k / 2, y, .071), Vector3.ZERO, true)
			_digits(q, str(int(k * 100)), Vector3(.98, y, .072), .09, AMBER)
	else:
		for i in 4:
			var o := Bake.new()
			_readout(o, 1.14, .60, i % 3 if i else 3, [MINT, CYAN, AMBER, CYAN][i])
			q.merge(o, Transform3D(Basis.IDENTITY, Vector3(-.61 + (i % 2) * 1.22, .33 - (i / 2) * .66, .062)))
	b.merge(q, Transform3D(Basis.IDENTITY, p))
	b.stuff = -1


static func _microscope(b: Bake, at: Vector3, turn: float) -> void:
	_at(b, at, func(q: Bake) -> void:
		var white := Color(.70, .71, .70)
		q.stuff = Bake.PAINT
		q.box(Vector3(.20, .04, .28), Color(.10, .11, .13), Vector3(0, .02, 0))
		q.limb(Vector3(0, .03, -.10), Vector3(0, .34, -.12), .035, .030, white, 7)
		q.box(Vector3(.09, .07, .20), white, Vector3(0, .35, -.04))
		q.box(Vector3(.17, .02, .16), Color(.10, .11, .13), Vector3(0, .15, .03))
		q.stuff = Bake.STEEL
		q.limb(Vector3(0, .34, .04), Vector3(0, .20, .04), .035, .018, Color(.56, .58, .60), 8)
		q.limb(Vector3(0, .36, .02), Vector3(0, .52, .13), .032, .028, Color(.10, .11, .13), 8)
		q.cyl(.03, .03, .20, Color(.56, .58, .60), Vector3(0, .12, -.10), Vector3(0, 0, 90), 8)
		q.stuff = Bake.PLAIN
		q.box(Vector3(.06, .008, .06), Color(.95, .95, .80), Vector3(0, .164, .04), Vector3.ZERO, true), turn)


## six samples in their rack
static func _tubes(b: Bake, at: Vector3) -> void:
	b.stuff = Bake.WOOD
	for y in [.015, .11]:
		b.box(Vector3(.44, .02, .10), Color(.42, .28, .15), at + Vector3(0, y, 0))
	for x in [-.21, .21]:
		b.box(Vector3(.02, .13, .10), Color(.42, .28, .15), at + Vector3(x, .065, 0))
	b.stuff = Bake.GLAZE
	for i in 6:
		var c: Color = [Color(.45, .12, .60), Color(.20, .62, .28), Color(.45, .12, .60), Color(.70, .52, .10), Color(.16, .44, .62), Color(.45, .12, .60)][i]
		b.cyl(.020, .018, .12, c, at + Vector3(-.165 + i * .066, .085, 0), Vector3.ZERO, 7)
		b.cyl(.021, .021, .07, Color(.62, .70, .72), at + Vector3(-.165 + i * .066, .18, 0), Vector3.ZERO, 7)


## something of theirs, kept in a jar
static func _jar(b: Bake, at: Vector3, c: Color) -> void:
	b.stuff = Bake.GLAZE
	b.cyl(.115, .115, .28, c, at + Vector3(0, .16, 0), Vector3.ZERO, 11, true)
	b.stuff = Bake.RESIN
	for i in 3:
		b.ball(.055, Color(.30, .08, .40), at + Vector3(r(-.04, .04), .09 + i * .06, .085), Vector3(1.1, .8, .6), 7)
	b.stuff = Bake.STEEL
	b.cyl(.125, .125, .035, Color(.44, .46, .48), at + Vector3(0, .315, 0), Vector3.ZERO, 11)
	b.cyl(.125, .130, .03, Color(.24, .26, .28), at + Vector3(0, .015, 0), Vector3.ZERO, 11)


## the hub's: a machine as wide as a car, on a table of its own
static func _research_computer(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	b.box(Vector3(5.24, .07, 2.10), SHIP.lightened(.12), p + Vector3(0, .78, 0))
	b.box(Vector3(5.28, .035, 2.14), SHIP.darkened(.45), p + Vector3(0, .735, 0))
	for x in [-2.45, -.82, .82, 2.45]:
		for z in [-.90, .90]:
			b.box(Vector3(.10, .74, .10), SHIP.darkened(.35), p + Vector3(x, .37, z))
	for z in [-.90, .90]:
		b.box(Vector3(5.0, .06, .06), SHIP.darkened(.4), p + Vector3(0, .16, z))
	var top := p + Vector3(0, .815, 0)
	var shell := Color(.26, .30, .37)
	b.stuff = Bake.PAINT  # its middle
	b.box(Vector3(2.0, 1.34, .74), shell, top + Vector3(0, .67, -.50))
	b.box(Vector3(2.08, .07, .82), shell.lightened(.12), top + Vector3(0, 1.37, -.50))
	b.box(Vector3(1.80, .10, .62), shell.darkened(.4), top + Vector3(0, 1.45, -.52))
	for i in 9:
		b.box(Vector3(.12, .02, .46), shell.darkened(.7), top + Vector3(-.72 + i * .18, 1.505, -.52))
	_monitor(b, top + Vector3(0, .80, -.06), 1.62, .92, 4, CYAN)
	b.stuff = Bake.PLAIN
	for i in 12:
		b.box(Vector3(.05, .035, .01), [MINT, AMBER, CYAN, Color(.10, .12, .15)][_rng.randi() % 4], top + Vector3(-.66 + i * .12, .17, -.12), Vector3.ZERO, true)
	for side in [-1, 1]:  # a wing either side
		b.stuff = Bake.PAINT
		var x: float = side * 1.62
		b.box(Vector3(1.10, 1.06, .66), shell.darkened(.12), top + Vector3(x, .53, -.52))
		b.box(Vector3(1.16, .06, .72), shell.lightened(.08), top + Vector3(x, 1.08, -.52))
		b.box(Vector3(.96, .92, .02), shell.darkened(.55), top + Vector3(x, .54, -.185))
		if side < 0:  # two reels of tape
			for k in [-1, 1]:
				var hub := top + Vector3(x + k * .235, .72, -.165)
				b.stuff = Bake.STEEL
				b.cyl(.20, .20, .03, Color(.58, .60, .62), hub, Vector3(90, 0, 0), 16)
				b.cyl(.145, .145, .034, Color(.20, .10, .06), hub, Vector3(90, 0, 0), 14)
				b.cyl(.055, .055, .045, Color(.70, .72, .74), hub, Vector3(90, 0, 0), 9)
				for i in 3:
					b.box(Vector3(.05, .30, .040), Color(.58, .60, .62), hub, Vector3(0, 0, i * 60 + k * 14))
			b.stuff = Bake.PLAIN
			for i in 7:
				b.box(Vector3(.07, .05, .012), [MINT, AMBER, CYAN][i % 3].darkened(.15), top + Vector3(x - .36 + i * .12, .24, -.17), Vector3.ZERO, true)
		else:  # its memory, blade by blade
			for i in 6:
				b.stuff = Bake.STEEL
				b.box(Vector3(.88, .10, .03), Color(.17, .19, .22), top + Vector3(x, .20 + i * .135, -.17))
				b.stuff = Bake.PLAIN
				for k in 5:
					b.box(Vector3(.03, .03, .01), [MINT, MINT, AMBER, Color(1, .2, .12)][_rng.randi() % 4], top + Vector3(x - .36 + k * .06, .20 + i * .135, -.150), Vector3.ZERO, true)
				b.box(Vector3(.26, .025, .01), CYAN.darkened(.35), top + Vector3(x + .24, .20 + i * .135, -.150), Vector3.ZERO, true)
	b.stuff = Bake.PAINT  # what it's worked from
	b.box(Vector3(2.0, .09, .52), shell.lightened(.06), top + Vector3(0, .06, .40), Vector3(8, 0, 0))
	_keys(b, top + Vector3(0, .125, .46), .80)
	for side in [-1, 1]:
		_buttons(b, top + Vector3(side * .70, .12, .42), 7, 4)
	_monitor(b, top + Vector3(-1.62, .34, .30), .62, .44, 0, MINT, 16)
	_monitor(b, top + Vector3(1.62, .34, .30), .62, .44, 2, AMBER, -16)
	_microscope(b, top + Vector3(-2.32, 0, .56), 18)
	_tubes(b, top + Vector3(-1.62, 0, .84))
	_jar(b, top + Vector3(2.26, 0, .40), Color(.10, .42, .26))
	_jar(b, top + Vector3(2.40, 0, .74), Color(.10, .42, .26))
	for i in 3:
		_at(b, top + Vector3(1.42 + i * .20, .003 + i * .003, .82), func(o: Bake) -> void: _sheet(o, i + 1, Color(.14, .15, .20)), r(-24, 24))
	_mug(b, top + Vector3(-1.10, 0, .82), Color(.50, .12, .09))
	b.stuff = Bake.RUBBER  # its cables, down to the floor and away
	for i in 5:
		var x := -1.9 + i * .95
		b.limb(top + Vector3(x, .20, -.86), p + Vector3(x + .06, .05, -1.12), .035, .035, Color(.05, .05, .06) if i % 2 else Color(.10, .16, .30), 6)
	b.stuff = -1


## the research room's. `which`: 0 = samples under the microscope, 1 = what was cut out of one of them
static func _lab_table(b: Bake, p: Vector3, which: int) -> void:
	b.stuff = Bake.STEEL
	b.box(Vector3(2.0, .06, .96), Color(.52, .55, .57), p + Vector3(0, .80, 0))
	b.box(Vector3(1.90, .04, .86), Color(.30, .33, .36), p + Vector3(0, .28, 0))
	for x in [-.92, .92]:
		for z in [-.40, .40]:
			b.box(Vector3(.06, .78, .06), Color(.36, .39, .42), p + Vector3(x, .39, z))
	b.stuff = Bake.PAINT  # boxes under it
	b.box(Vector3(.52, .30, .46), Color(.16, .28, .42), p + Vector3(-.55, .45, .10), Vector3(0, 6, 0))
	b.box(Vector3(.40, .22, .40), Color(.56, .56, .52), p + Vector3(.45, .41, .12), Vector3(0, -9, 0))
	var top := p + Vector3(0, .83, 0)
	if which == 0:
		_microscope(b, top + Vector3(-.68, 0, -.08), 12)
		_tubes(b, top + Vector3(-.10, 0, -.28))
		b.stuff = Bake.STEEL  # a flask over its flame
		b.cyl(.05, .08, .05, Color(.20, .22, .24), top + Vector3(.36, .025, -.16), Vector3.ZERO, 8)
		for i in 3:
			var a := TAU * i / 3 + .5
			b.limb(top + Vector3(.36 + cos(a) * .12, 0, -.16 + sin(a) * .12), top + Vector3(.36 + cos(a) * .09, .20, -.16 + sin(a) * .09), .010, .010, IRON, 4)
		b.stuff = Bake.PLAIN
		b.cyl(.005, .028, .10, Color(.35, .60, 1.0), top + Vector3(.36, .10, -.16), Vector3.ZERO, 6, true)
		b.stuff = Bake.GLAZE
		b.cyl(.035, .115, .17, Color(.22, .66, .30), top + Vector3(.36, .29, -.16), Vector3.ZERO, 11)
		b.cyl(.034, .034, .10, Color(.62, .70, .72), top + Vector3(.36, .42, -.16), Vector3.ZERO, 8)
		for q in [[.02, .16], [.22, .24], [.40, .18]]:  # cultures
			b.stuff = Bake.GLAZE
			b.cyl(.085, .085, .022, Color(.66, .70, .68), top + Vector3(q[0], .011, q[1]), Vector3.ZERO, 12)
			b.stuff = Bake.RESIN
			b.ball(.045, Color(.36, .10, .46), top + Vector3(q[0] + .01, .024, q[1]), Vector3(1, .3, .8), 6)
		_at(b, top + Vector3(.76, .004, .10), func(o: Bake) -> void: _sheet(o, 3, Color(.14, .15, .20)), -9)
		_jar(b, top + Vector3(.80, 0, -.30), Color(.10, .42, .26))
	else:
		b.stuff = Bake.STEEL  # a dish, and tools beside it
		b.box(Vector3(.66, .03, .44), Color(.62, .64, .65), top + Vector3(-.42, .015, .02))
		for z in [-.21, .21]:
			b.box(Vector3(.66, .05, .02), Color(.70, .72, .73), top + Vector3(-.42, .035, .02 + z))
		b.stuff = Bake.RESIN
		for q in [[-.54, .03, .11], [-.38, -.02, .13], [-.28, .07, .08]]:
			b.ball(q[2], Color(.30, .08, .40), top + Vector3(q[0], .06, q[1]), Vector3(1.1, .6, .9), 9)
		b.limb(top + Vector3(-.50, .08, .06), top + Vector3(-.66, .06, .16), .030, .012, Color(.24, .06, .32), 6)
		b.stuff = Bake.STEEL
		for i in 4:
			var at := top + Vector3(.04 + i * .085, .010, .14)
			b.box(Vector3(.016, .010, .22), Color(.72, .74, .76), at, Vector3(0, r(-6, 6), 0))
			b.box(Vector3(.026, .012, .07), [Color(.16, .20, .26), Color(.72, .74, .76)][i % 2], at + Vector3(0, .002, .10))
		b.stuff = Bake.PAINT  # a centrifuge
		b.cyl(.19, .21, .20, Color(.66, .68, .67), top + Vector3(.20, .10, -.24), Vector3.ZERO, 14)
		b.cyl(.15, .15, .02, Color(.08, .09, .10), top + Vector3(.20, .208, -.24), Vector3.ZERO, 14)
		b.stuff = Bake.GLAZE
		for i in 6:
			var a := TAU * i / 6
			b.cyl(.020, .020, .05, Color(.45, .12, .60) if i % 2 else Color(.20, .62, .28), top + Vector3(.20 + cos(a) * .10, .225, -.24 + sin(a) * .10), Vector3.ZERO, 6)
		_monitor(b, top + Vector3(.74, .27, -.16), .40, .32, 4, CYAN, -10)
		_at(b, top + Vector3(.72, .004, .22), func(o: Bake) -> void: _sheet(o, 1, Color(.14, .15, .20)), 14)
		_tubes(b, top + Vector3(-.42, 0, -.34))
	b.stuff = -1


## the commander slept better than the others. Its head is to the north
static func _officer_bed(b: Bake, p: Vector3) -> void:
	var wood := Color(.25, .13, .065)
	b.stuff = Bake.WOOD
	b.box(Vector3(1.12, 1.16, .09), wood, p + Vector3(0, .58, -.90))
	b.box(Vector3(1.20, .08, .14), wood.lightened(.08), p + Vector3(0, 1.18, -.90))
	b.box(Vector3(.40, .46, .02), wood.lightened(.05), p + Vector3(-.26, .82, -.85))
	b.box(Vector3(.40, .46, .02), wood.lightened(.05), p + Vector3(.26, .82, -.85))
	b.box(Vector3(1.12, .58, .09), wood, p + Vector3(0, .29, .92))
	b.box(Vector3(1.18, .06, .13), wood.lightened(.08), p + Vector3(0, .60, .92))
	for x in [-.53, .53]:
		b.box(Vector3(.06, .24, 1.8), wood.darkened(.08), p + Vector3(x, .28, 0))
	b.stuff = Bake.CLOTH
	b.box(Vector3(1.0, .22, 1.74), Color(.66, .65, .60), p + Vector3(0, .44, 0))
	var navy := Color(.09, .13, .28)
	b.box(Vector3(1.06, .08, 1.14), navy, p + Vector3(0, .56, .30))
	for x in [-.545, .545]:
		b.box(Vector3(.025, .26, 1.14), navy.darkened(.12), p + Vector3(x, .46, .30))
	b.box(Vector3(1.07, .06, .20), Color(.72, .71, .66), p + Vector3(0, .585, -.30))
	for x in [-.36, .36]:  # two gold stripes
		b.box(Vector3(.05, .012, 1.14), Color(.72, .52, .16), p + Vector3(x, .602, .30))
	b.ball(.30, Color(.76, .75, .71), p + Vector3(0, .60, -.62), Vector3(1.35, .34, .66), 10)
	b.stuff = -1


## a sideboard, and the machine that kept the commander up
static func _coffee_bar(b: Bake, p: Vector3) -> void:
	var wood := Color(.30, .17, .085)
	b.stuff = Bake.WOOD
	b.box(Vector3(1.90, .07, .66), wood.lightened(.10), p + Vector3(0, .82, .02))
	b.box(Vector3(1.80, .70, .52), wood, p + Vector3(0, .44, 0))
	b.box(Vector3(1.74, .10, .46), wood.darkened(.6), p + Vector3(0, .05, 0))
	for i in 3:
		b.box(Vector3(.54, .56, .03), wood.lightened(.06), p + Vector3((i - 1) * .59, .45, .27))
	b.stuff = Bake.STEEL
	for i in 3:
		b.ball(.026, Color(.72, .56, .22), p + Vector3((i - 1) * .59 + (.20 if i < 2 else -.20), .50, .30), Vector3.ONE, 7)
	var top := p + Vector3(0, .857, 0)
	var steel := Color(.62, .64, .66)
	var at := top + Vector3(-.34, 0, -.04)
	b.stuff = Bake.STEEL
	b.box(Vector3(.70, .06, .46), steel.darkened(.5), at + Vector3(0, .03, .02))
	b.box(Vector3(.70, .56, .20), steel, at + Vector3(0, .33, -.12))
	b.box(Vector3(.72, .20, .44), steel.lightened(.05), at + Vector3(0, .56, 0))
	b.box(Vector3(.74, .03, .46), Color(.52, .08, .06), at + Vector3(0, .465, 0))
	b.stuff = Bake.PLAIN
	for i in 4:
		b.box(Vector3(.045, .045, .01), [MINT, AMBER, AMBER, Color(1, .2, .12)][i], at + Vector3(-.24 + i * .075, .56, .226), Vector3.ZERO, true)
	b.stuff = Bake.STEEL
	b.cyl(.05, .05, .015, Color(.85, .84, .78), at + Vector3(.20, .56, .225), Vector3(90, 0, 0), 12)
	for x in [-.18, .18]:  # its two spouts, a cup under one
		b.cyl(.055, .04, .07, Color(.12, .12, .13), at + Vector3(x, .42, .10), Vector3.ZERO, 9)
		b.limb(at + Vector3(x, .42, .12), at + Vector3(x, .41, .30), .018, .022, Color(.10, .07, .05), 6)
	_mug(b, at + Vector3(-.18, .06, .10), Color(.72, .70, .64))
	for i in 3:
		b.stuff = Bake.GLAZE
		b.cyl(.055, .045, .08, Color(.72, .70, .64), at + Vector3(-.20 + i * .19, .70, -.02), Vector3.ZERO, 9)
	b.stuff = Bake.GLAZE  # a pot, half full
	b.cyl(.10, .12, .13, Color(.09, .045, .02), top + Vector3(.34, .065, .04), Vector3.ZERO, 11)
	b.cyl(.075, .10, .10, Color(.50, .56, .58), top + Vector3(.34, .18, .04), Vector3.ZERO, 11)
	b.stuff = Bake.RUBBER
	b.cyl(.065, .075, .03, Color(.06, .06, .07), top + Vector3(.34, .245, .04), Vector3.ZERO, 10)
	b.limb(top + Vector3(.43, .21, .04), top + Vector3(.52, .16, .04), .014, .014, Color(.06, .06, .07), 5)
	b.limb(top + Vector3(.52, .16, .04), top + Vector3(.45, .06, .04), .014, .014, Color(.06, .06, .07), 5)
	b.stuff = Bake.PAINT  # the tin
	b.cyl(.095, .095, .22, Color(.45, .10, .07), top + Vector3(.70, .11, -.10), Vector3.ZERO, 11)
	b.cyl(.10, .10, .03, Color(.70, .54, .22), top + Vector3(.70, .235, -.10), Vector3.ZERO, 11)
	_mug(b, top + Vector3(.66, 0, .16), Color(.10, .16, .34))
	b.stuff = -1


## dark wood and green leather: what the commander was reading, and a coffee gone cold
static func _officer_table(b: Bake, p: Vector3) -> void:
	var wood := Color(.25, .13, .065)
	b.stuff = Bake.WOOD
	b.box(Vector3(1.90, .07, 1.20), wood.lightened(.08), p + Vector3(0, .77, 0))
	b.box(Vector3(1.74, .12, 1.04), wood.darkened(.15), p + Vector3(0, .68, 0))
	for x in [-.82, .82]:
		for z in [-.48, .48]:
			b.limb(p + Vector3(x, .70, z), p + Vector3(x, .02, z), .060, .040, wood, 8)
			b.ball(.060, wood.lightened(.06), p + Vector3(x, .60, z), Vector3(1, .7, 1), 8)
	b.stuff = Bake.CLOTH
	b.box(Vector3(1.66, .006, .96), Color(.07, .17, .12), p + Vector3(0, .807, 0))
	var top := p + Vector3(0, .812, 0)
	_mug(b, top + Vector3(.52, .012, .20), Color(.72, .70, .64))
	b.stuff = Bake.GLAZE
	b.cyl(.105, .085, .014, Color(.72, .70, .64), top + Vector3(.52, .007, .20), Vector3.ZERO, 12)
	b.stuff = Bake.STEEL
	b.box(Vector3(.018, .006, .12), Color(.66, .68, .70), top + Vector3(.60, .017, .27), Vector3(0, 50, 0))
	for i in 3:
		_at(b, top + Vector3([.10, -.18, .02][i], .002 + i * .003, [-.16, .10, .20][i]), func(o: Bake) -> void: _sheet(o, i + 1, Color(.14, .15, .20)), [70, 96, 118][i])
	b.stuff = Bake.CLOTH  # two books
	b.box(Vector3(.30, .05, .22), Color(.34, .06, .05), top + Vector3(-.60, .025, -.26), Vector3(0, 8, 0))
	b.box(Vector3(.27, .045, .20), Color(.08, .13, .28), top + Vector3(-.59, .073, -.25), Vector3(0, -14, 0))
	b.stuff = Bake.STEEL  # his lamp
	b.cyl(.085, .10, .03, Color(.62, .48, .18), top + Vector3(-.62, .015, .28), Vector3.ZERO, 11)
	b.cyl(.014, .014, .30, Color(.62, .48, .18), top + Vector3(-.62, .17, .28), Vector3.ZERO, 6)
	b.stuff = Bake.GLAZE
	b.cyl(.07, .15, .12, Color(.10, .42, .22), top + Vector3(-.62, .35, .28), Vector3.ZERO, 12)
	b.stuff = Bake.PLAIN
	b.cyl(.12, .12, .01, Color(1.0, .86, .55), top + Vector3(-.62, .288, .28), Vector3.ZERO, 12, true)
	b.stuff = -1


const RIFT := Color(.62, .30, 1.0)
const RIFT_GLASS := Color(.30, .34, .62)


## The way the Queen came: a ring that stood around a pane of glass, blown out from behind
static func _portal(b: Bake, p: Vector3) -> void:
	var iron := Color(.19, .21, .27)
	b.stuff = Bake.STEEL  # the platform and its step
	b.box(Vector3(3.0, .22, 1.26), iron.darkened(.15), p + Vector3(0, .11, 0))
	b.box(Vector3(2.9, .04, 1.18), iron.lightened(.12), p + Vector3(0, .235, 0))
	b.box(Vector3(1.9, .11, .22), iron, p + Vector3(0, .055, .70))
	for i in 10:
		b.box(Vector3(.15, .09, .012), Color(.80, .58, .10) if i % 2 else Color(.05, .05, .06), p + Vector3(-1.35 + i * .30, .12, .636))
	b.stuff = Bake.PAINT  # its generator, up to the wall: nobody gets behind
	b.box(Vector3(2.86, 1.05, 1.14), iron.lightened(.05), p + Vector3(0, .52, -1.20))
	b.box(Vector3(2.94, .08, 1.20), iron.lightened(.16), p + Vector3(0, 1.08, -1.20))
	for x in [-1.05, 1.05]:
		b.stuff = Bake.STEEL
		b.cyl(.26, .30, .36, iron.darkened(.1), p + Vector3(x, 1.28, -1.25), Vector3.ZERO, 12)
		b.stuff = Bake.PLAIN
		b.cyl(.18, .18, .02, RIFT if x < 0 else Color(.08, .06, .12), p + Vector3(x, 1.47, -1.25), Vector3.ZERO, 12, x < 0)
	b.stuff = Bake.STEEL
	var mid := p + Vector3(0, 1.62, -.10)
	var wide := 1.24
	for i in 18:  # the ring, in blocks: two were blown off
		var a := TAU * i / 18 + PI / 2
		if i in [15, 16]:
			continue
		var at := mid + Vector3(cos(a) * wide, sin(a) * wide, 0)
		var turn := Vector3(0, 0, rad_to_deg(a))
		b.stuff = Bake.STEEL
		b.box(Vector3(.30, .41, .42), iron.lightened(.10 if i % 2 else .02), at, turn)
		b.box(Vector3(.12, .30, .48), iron.darkened(.35), at, turn)
		b.stuff = Bake.PLAIN
		var lit := i % 3 != 1 and i not in [14, 17]
		b.box(Vector3(.06, .20, .012), RIFT if lit else Color(.08, .06, .12), at + Vector3(0, 0, .248), turn, lit)
	b.stuff = Bake.STEEL
	for i in [14, 17]:  # torn ends
		var a: float = TAU * i / 18 + PI / 2 + (.20 if i == 14 else -.20)
		for k in 3:
			var from := mid + Vector3(cos(a) * (wide - .10 + k * .10), sin(a) * (wide - .10 + k * .10), r(-.12, .12))
			b.limb(from, from + Vector3(r(-.10, .16), r(-.12, .14), r(.05, .22)), .022, .010, [Color(.55, .25, .10), IRON, Color(.10, .10, .12)][k], 5)
	for q in [[1.16, .33, .36, 24], [.72, .30, .46, -38]]:  # and where they fell
		b.box(Vector3(.30, .38, .38), iron.lightened(.06), p + Vector3(q[0], q[1], q[2]), Vector3(18, q[3], 70))
	b.stuff = Bake.GLAZE  # what is left of the pane, still in the ring
	for i in 26:
		var a := TAU * i / 26
		var gap := absf(angle_difference(a, TAU * 15.5 / 18 + PI / 2)) < .42
		if gap:
			continue
		var long := r(.16, .62) * (1.35 if sin(a) < -.2 else 1.0)
		var out := Vector3(cos(a), sin(a), 0)
		b.prism(Vector3(r(.18, .34), long, .035), RIFT_GLASS.lightened(r(0, .25)), mid + out * (1.10 - long / 2), Vector3(0, 0, rad_to_deg(a) + 90))
	b.stuff = Bake.PLAIN  # and of what was behind: cracks in the air
	for k in 5:
		var a := [.5, 1.9, 3.0, 4.1, 5.3][k] as float
		var at := Vector2.ZERO
		for i in 4:
			var to := at + Vector2(cos(a), sin(a)).rotated(r(-.7, .7)) * r(.12, .22)
			var q := Bake.new()
			q.stuff = Bake.PLAIN
			_stroke(q, at, to, 0, .040 - i * .008, RIFT.lightened(.35), true)
			b.merge(q, Transform3D(Basis.IDENTITY, mid))
			at = to
	b.ball(.10, Color(.90, .78, 1.0), mid, Vector3(1, 1, .3), 9, true)
	for side in [-1, 1]:  # what fed it: a coil either side
		var at := p + Vector3(side * 1.30, .25, .38)
		if side > 0:
			continue
		b.stuff = Bake.STEEL
		b.cyl(.15, .18, .14, iron.darkened(.2), at + Vector3(0, .07, 0), Vector3.ZERO, 10)
		b.cyl(.07, .07, .62, iron, at + Vector3(0, .42, 0), Vector3.ZERO, 9)
		for i in 5:
			b.cyl(.13, .13, .045, Color(.62, .36, .14), at + Vector3(0, .22 + i * .10, 0), Vector3.ZERO, 12)
		b.stuff = Bake.PLAIN
		b.ball(.085, RIFT, at + Vector3(0, .78, 0), Vector3.ONE, 9, true)
	b.stuff = -1


## what the portal threw out when it broke: from its foot to four or five tiles away. `p` is where most of it landed
static func _glass_shards(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.GLAZE
	for i in 120:
		var far := r(-3.3, 1.45) if i % 3 == 0 else r(-1.4, 1.35)
		var half := lerpf(.75, 1.55, clampf((far + 3.3) / 4.4, 0.0, 1.0))
		var at := p + Vector3(r(-half, half), .012, far)
		var big := r(.05, .15) if i % 6 else r(.20, .36)
		var c := Color(.50, .66, .92).lightened(r(0, .5)).lerp(RIFT, r(0, .30))
		var away := rad_to_deg(atan2(at.x - p.x, far + 5.0))  # pointing where it flew
		var o := Bake.new()
		o.stuff = Bake.GLAZE
		o.prism(Vector3(big * r(.45, .8), big * 1.5, .016), c, Vector3.ZERO, Vector3(90 + r(-7, 7), 0, 0))
		if i % 7 == 0:  # an edge that still glows
			o.stuff = Bake.PLAIN
			o.box(Vector3(.014, .014, big * 1.2), RIFT.lightened(.3), Vector3(big * .20, .012, 0), Vector3(0, -14, 0), true)
		b.merge(o, Transform3D(Basis(Vector3.UP, deg_to_rad(away + r(-28, 28))), at))
	for q in [[-.95, -.2, -16], [.55, .55, 12], [1.10, -.55, 24], [-.25, 1.05, -8], [.10, -1.5, 5]]:  # a few planted in the floor
		var tall := r(.30, .52)
		b.prism(Vector3(tall * .42, tall, .03), Color(.55, .70, .95), p + Vector3(q[0], tall * .36, q[1]), Vector3(r(16, 34), q[2], r(-14, 14)))
	b.stuff = -1


# ------------------------------------------------------------------ the Asylum

const DRY_BLOOD := Color(.026, .013, .011)


## where someone was dragged, or dragged himself: dry, almost black, thinner and thinner towards where it began
static func _blood_trail(b: Bake, path: Array[Vector2]) -> void:
	b.stuff = Bake.CLOTH  # dry: it doesn't shine
	var curve := Curve2D.new()
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) * .25
		curve.add_point(path[i], -way, way)
	var long := curve.get_baked_length()
	var n := int(long / .2)
	for i in n:
		var k := float(i) / n
		var at := curve.sample_baked(k * long)
		var way := (curve.sample_baked(minf(k * long + .2, long)) - at).normalized()
		var side := way.orthogonal()
		var turn := rad_to_deg(-way.angle())
		var wide := lerpf(.16, .34, k) * r(.8, 1.15)
		var c := DRY_BLOOD
		for lane in 11:  # brushed along the floor, in streaks that ran dry
			if _rng.randf() > lerpf(.42, .90, k) - absf(lane - 5) * .045:
				continue
			var q: Vector2 = at + side * ((lane - 5) * wide * .21 + r(-.02, .02))
			b.box(Vector3(r(.35, 1.0), .003, wide * r(.07, .26)), DRY_BLOOD.lightened(r(0, .045)), Vector3(q.x, .009 + ((i * 7 + lane) % 13) * .0003, q.y), Vector3(0, turn + r(-3, 3), 0))
		if _rng.randf() < .16:
			var q := at + side * r(-.75, .75)
			var dot := r(.02, .06)
			b.cyl(dot, dot, .003, c, Vector3(q.x, .010, q.y), Vector3.ZERO, 7)
	b.stuff = -1


## tall, arched, barred. Whatever is out there, it isn't the day
static func _ward_window(b: Bake, p: Vector3) -> void:
	var wood := Color(.13, .085, .05)
	b.stuff = Bake.PLAIN
	b.box(Vector3(.94, 1.10, .02), Color(.36, .39, .27), p + Vector3(0, -.16, 0), Vector3.ZERO, true)
	b.cyl(.47, .47, .02, Color(.36, .39, .27), p + Vector3(0, .39, 0), Vector3(90, 0, 0), 20, true)
	b.stuff = Bake.WOOD
	for x in [-.50, .50]:
		b.box(Vector3(.11, 1.16, .14), wood, p + Vector3(x, -.16, .04))
	for i in 9:  # the arch
		var a := PI * (i + .5) / 9
		b.box(Vector3(.20, .11, .14), wood.lightened(.02 * (i % 2)), p + Vector3(cos(a) * .50, .40 + sin(a) * .50, .04), Vector3(0, 0, rad_to_deg(a) + 90))
	b.box(Vector3(1.26, .09, .24), wood.lightened(.06), p + Vector3(0, -.76, .08))
	b.box(Vector3(.94, .05, .06), wood, p + Vector3(0, .38, .03))
	b.box(Vector3(.94, .04, .06), wood, p + Vector3(0, -.20, .03))
	b.stuff = Bake.STEEL
	for x in [-.30, -.10, .10, .30]:
		b.limb(p + Vector3(x, -.72, .10), p + Vector3(x, .40 + sqrt(maxf(0, .2209 - x * x)), .10), .018, .018, Color(.10, .085, .075), 6)
	b.limb(p + Vector3(-.47, -.45, .10), p + Vector3(.47, -.45, .10), .015, .015, Color(.10, .085, .075), 5)
	b.stuff = -1


## barbed wire, nailed across a wall
static func _wall_wire(b: Bake, p: Vector3, long: float) -> void:
	var rust := Color(.26, .15, .09)
	b.stuff = Bake.STEEL
	for line in 4:
		var last := Vector3.INF
		var n := int(long * 5)
		var from: float = [.45, .10, -.25, .30][line]
		var to: float = [-.05, .35, .20, -.45][line]
		for i in n + 1:
			var k := float(i) / n
			var at := p + Vector3((k - .5) * long, lerpf(from, to, k) + sin(i * 1.3 + line) * .05, .02 + sin(i * 2.1 + line * 2) * .035)
			if last != Vector3.INF:
				b.limb(last, at, .010, .010, rust.darkened(.1 * line), 4)
			for e in 2:
				var way := Vector3(r(-1, 1), r(-1, 1), r(.1, 1)).normalized() * .055
				b.limb(at - way * .6, at + way, .006, .002, rust.lightened(.12), 3)
			last = at
	b.stuff = -1


## oak, leather, and a crown of wires
static func _restraint_chair(b: Bake, p: Vector3) -> void:
	var wood := Color(.22, .125, .065)
	var strap := Color(.15, .075, .04)
	var iron := Color(.23, .19, .16)
	b.stuff = Bake.WOOD
	b.box(Vector3(.90, .07, .92), wood.darkened(.35), p + Vector3(0, .035, 0))
	for x in [-.34, .34]:
		b.box(Vector3(.09, .82, .09), wood, p + Vector3(x, .44, .30))
		b.box(Vector3(.10, 1.72, .10), wood, p + Vector3(x, .88, -.30))
		b.box(Vector3(.13, .06, .72), wood.lightened(.08), p + Vector3(x, .86, .02))
	b.box(Vector3(.72, .08, .66), wood.lightened(.04), p + Vector3(0, .52, 0))
	for i in 3:
		b.box(Vector3(.60, .22, .05), wood.lightened(.03 * i), p + Vector3(0, .80 + i * .32, -.31))
	b.stuff = Bake.CLOTH
	b.box(Vector3(.56, .06, .54), Color(.20, .10, .07), p + Vector3(0, .58, .02))
	b.box(Vector3(.34, .24, .07), Color(.20, .10, .07), p + Vector3(0, 1.50, -.27))
	b.stuff = Bake.RUBBER
	for x in [-.34, .34]:
		for z in [-.05, .22]:
			b.box(Vector3(.17, .10, .06), strap, p + Vector3(x, .88, z))
		b.box(Vector3(.14, .06, .13), strap, p + Vector3(x, .26, .31))
	b.box(Vector3(.70, .08, .04), strap, p + Vector3(0, 1.10, -.25), Vector3(0, 0, 5))
	b.limb(p + Vector3(.10, .61, .20), p + Vector3(.18, .30, .40), .022, .022, strap, 5)  # one hangs loose
	b.stuff = Bake.STEEL
	for x in [-.34, .34]:
		b.box(Vector3(.05, .04, .07), Color(.55, .48, .36), p + Vector3(x, .94, .22))
	for x in [-.13, .13]:  # what goes on the head
		b.limb(p + Vector3(x, 1.74, -.30), p + Vector3(x, 1.86, -.05), .018, .018, iron, 5)
	for i in 14:
		var a := TAU * i / 14
		var a2 := TAU * (i + 1) / 14
		b.limb(p + Vector3(cos(a) * .17, 1.86, -.05 + sin(a) * .19), p + Vector3(cos(a2) * .17, 1.86, -.05 + sin(a2) * .19), .022, .022, iron.lightened(.08), 5)
	for i in 5:
		var a := TAU * i / 5 + .3
		var at := p + Vector3(cos(a) * .17, 1.86, -.05 + sin(a) * .19)
		b.cyl(.025, .018, .09, Color(.58, .40, .18), at, Vector3.ZERO, 6)
		b.stuff = Bake.RUBBER
		b.limb(at + Vector3(0, .04, 0), p + Vector3(r(-.14, .14), 2.02, -.32), .010, .010, Color(.05, .04, .04) if i % 2 else Color(.28, .06, .04), 4)
		b.stuff = Bake.STEEL
	b.stuff = Bake.PAINT  # the box behind
	b.box(Vector3(.50, .62, .16), Color(.17, .19, .15), p + Vector3(0, 1.74, -.44))
	b.stuff = Bake.PLAIN
	b.ball(.03, Color(1, .55, .15), p + Vector3(.16, 1.92, -.35), Vector3.ONE, 6, true)
	b.stuff = -1


## they called it a treatment
static func _bathtub(b: Bake, floor_b: Bake, p: Vector3) -> void:
	var enamel := Color(.52, .47, .36)
	b.stuff = Bake.GLAZE
	for i in 2:
		b.box(Vector3(1.36, .44, .06), enamel, p + Vector3(0, .42, -.36 + i * .72), Vector3(-8 if i else 8, 0, 0))
	for side in [-1, 1]:  # its round ends
		for i in 7:
			var a := PI * (i + .5) / 7 - PI / 2
			b.box(Vector3(.06, .44, .19), enamel.darkened(.02 * (i % 2)), p + Vector3(side * (.68 + cos(a) * .20), .42, sin(a) * .36), Vector3(0, -side * rad_to_deg(a) * .8, 0))
	b.box(Vector3(1.40, .05, .62), enamel.darkened(.3), p + Vector3(0, .20, 0))
	for z in [-.39, .39]:
		b.limb(p + Vector3(-.68, .65, z), p + Vector3(.68, .65, z), .040, .040, enamel.lightened(.08), 7)
	for side in [-1, 1]:
		var last := Vector3.INF
		for i in 8:
			var a := PI * i / 7 - PI / 2
			var at := p + Vector3(side * (.68 + cos(a) * .23), .65, sin(a) * .39)
			if last != Vector3.INF:
				b.limb(last, at, .040, .040, enamel.lightened(.08), 7)
			last = at
	b.stuff = Bake.GLAZE  # what's in it isn't water any more
	b.box(Vector3(1.36, .02, .66), Color(.045, .018, .012), p + Vector3(0, .54, 0))
	for x in [-.70, .70]:
		b.cyl(.31, .31, .02, Color(.045, .018, .012), p + Vector3(x, .5395, 0), Vector3.ZERO, 14)
	b.stuff = Bake.STEEL
	var brass := Color(.42, .30, .13)
	for x in [-.55, .55]:
		for z in [-.28, .28]:
			b.limb(p + Vector3(x, .22, z), p + Vector3(x * 1.08, .02, z * 1.15), .045, .03, brass.darkened(.3), 6)
	b.limb(p + Vector3(.98, .05, 0), p + Vector3(.98, .92, 0), .025, .025, brass, 6)
	b.limb(p + Vector3(.98, .92, 0), p + Vector3(.72, .86, 0), .025, .022, brass, 6)
	for z in [-.12, .12]:
		b.cyl(.05, .05, .03, brass.lightened(.1), p + Vector3(.98, .78, z), Vector3(90, 0, 0), 8)
	b.stuff = Bake.WOOD  # a board over it, with its straps
	b.box(Vector3(.52, .04, .92), Color(.24, .14, .075), p + Vector3(-.20, .705, 0))
	b.stuff = Bake.RUBBER
	for x in [-.36, -.04]:
		b.box(Vector3(.06, .02, .94), Color(.13, .065, .035), p + Vector3(x, .732, 0))
	floor_b.stuff = Bake.GLAZE
	for i in 5:
		var k := r(.10, .24)
		floor_b.cyl(k, k, .003, Color(.060, .040, .028), p + Vector3(r(-.7, .5), .009 + i * .0005, .60 + r(-.08, .14)), Vector3.ZERO, 11)
	floor_b.stuff = -1
	b.stuff = -1


## an old cabinet, and what was taken out of the patients
static func _specimen_shelf(b: Bake, p: Vector3, wide: float) -> void:
	var wood := Color(.20, .115, .06)
	b.stuff = Bake.WOOD
	b.box(Vector3(wide, 1.96, .05), wood.darkened(.4), p + Vector3(0, .98, -.24))
	b.box(Vector3(wide + .10, .10, .62), wood.lightened(.06), p + Vector3(0, 1.98, 0))
	b.box(Vector3(wide + .04, .16, .56), wood.darkened(.2), p + Vector3(0, .08, 0))
	for x in [-wide / 2, 0.0, wide / 2]:
		b.box(Vector3(.07, 1.90, .52), wood, p + Vector3(x, .98, 0))
	for i in 3:
		b.box(Vector3(wide, .05, .50), wood.lightened(.03), p + Vector3(0, .52 + i * .48, 0))
	for row in 3:
		for i in 6:
			var at := p + Vector3((i - 2.5) * (wide - .20) / 6, .545 + row * .48, .06 + r(-.03, .03))
			if _rng.randf() < .14:
				continue
			if (i + row) % 3 == 1 and _rng.randf() < .7:  # plain bottles
				for k in 2:
					b.stuff = Bake.GLAZE
					b.cyl(.045, .05, r(.13, .20), [Color(.24, .12, .04), Color(.10, .16, .08), Color(.30, .27, .20)][_rng.randi() % 3], at + Vector3(-.07 + k * .14, .09, 0), Vector3.ZERO, 8)
				continue
			b.stuff = Bake.GLAZE
			b.cyl(.125, .125, .27, Color(.40, .27, .08), at + Vector3(0, .14, -.02), Vector3.ZERO, 12, true)
			b.stuff = Bake.RESIN  # it's pressed against the glass
			var flesh := Color(.46, .27, .21).darkened(r(0, .25))
			for side in [-1, 1]:
				b.ball(.068, flesh, at + Vector3(side * .042, .16, .085), Vector3(.85, 1.0, .75), 8)
				b.ball(.034, flesh.darkened(.22), at + Vector3(side * .040, .185, .125), Vector3(1.1, .5, .6), 6)
			b.limb(at + Vector3(0, .12, .10), at + Vector3(.01, .05, .10), .020, .010, flesh.darkened(.15), 5)
			b.stuff = Bake.STEEL
			b.cyl(.135, .135, .035, Color(.32, .26, .18), at + Vector3(0, .29, -.02), Vector3.ZERO, 12)
	b.stuff = -1


## it still plays, on nights when nobody winds it up
static func _gramophone(b: Bake, p: Vector3) -> void:
	var wood := Color(.24, .13, .065)
	b.stuff = Bake.WOOD
	b.cyl(.36, .36, .05, wood.lightened(.05), p + Vector3(0, .72, 0), Vector3.ZERO, 16)
	b.cyl(.05, .07, .66, wood, p + Vector3(0, .38, 0), Vector3.ZERO, 9)
	for i in 3:
		var a := TAU * i / 3 + .4
		b.limb(p + Vector3(0, .16, 0), p + Vector3(cos(a) * .28, .03, sin(a) * .28), .035, .028, wood, 6)
	b.box(Vector3(.42, .18, .42), wood.lightened(.10), p + Vector3(0, .84, .02))
	b.stuff = Bake.GLAZE
	b.cyl(.18, .18, .015, Color(.02, .02, .022), p + Vector3(0, .945, .04), Vector3.ZERO, 16)
	b.cyl(.06, .06, .017, Color(.42, .08, .05), p + Vector3(0, .946, .04), Vector3.ZERO, 11)
	b.stuff = Bake.STEEL
	var brass := Color(.55, .38, .14)
	b.limb(p + Vector3(.14, .95, -.14), p + Vector3(.14, 1.10, -.16), .025, .022, brass, 6)
	b.limb(p + Vector3(.14, 1.08, -.16), p + Vector3(.05, .98, .06), .014, .014, brass, 5)
	b.limb(p + Vector3(.14, 1.10, -.16), p + Vector3(.02, 1.26, -.12), .025, .04, brass, 7)
	b.cyl(.30, .045, .36, brass, p + Vector3(-.10, 1.40, .04), Vector3(52, 0, 24), 14)
	b.limb(p + Vector3(.21, .82, .02), p + Vector3(.32, .82, .02), .012, .012, brass, 5)
	b.limb(p + Vector3(.32, .82, .02), p + Vector3(.32, .74, .02), .012, .012, brass, 5)
	b.stuff = -1


## capitals as a finger draws them: the points of each stroke, in a box of 1 by 1
const FINGER := {
	"Y": [[Vector2(.08, 1), Vector2(.50, .50)], [Vector2(.92, .98), Vector2(.50, .50), Vector2(.48, 0)]],
	"I": [[Vector2(.50, 1), Vector2(.48, 0)]],
	"'": [[Vector2(.46, 1.06), Vector2(.36, .74)]],
	"T": [[Vector2(.04, .97), Vector2(.96, 1)], [Vector2(.50, .98), Vector2(.48, 0)]],
	"R": [[Vector2(.12, 0), Vector2(.13, 1), Vector2(.60, .98), Vector2(.86, .76), Vector2(.58, .50), Vector2(.14, .48)], [Vector2(.46, .48), Vector2(.92, -.02)]],
	"N": [[Vector2(.10, 0), Vector2(.12, 1), Vector2(.86, .02), Vector2(.88, 1)]],
	"B": [[Vector2(.12, 0), Vector2(.13, 1), Vector2(.60, .98), Vector2(.80, .76), Vector2(.54, .53), Vector2(.14, .52)], [Vector2(.54, .53), Vector2(.90, .27), Vector2(.58, .02), Vector2(.12, 0)]],
	"C": [[Vector2(.88, .84), Vector2(.54, 1), Vector2(.18, .78), Vector2(.10, .45), Vector2(.26, .10), Vector2(.58, 0), Vector2(.90, .16)]],
	"K": [[Vector2(.13, 1), Vector2(.11, 0)], [Vector2(.86, .99), Vector2(.14, .44)], [Vector2(.34, .60), Vector2(.92, 0)]],
	"H": [[Vector2(.12, 1), Vector2(.10, 0)], [Vector2(.88, .96), Vector2(.86, -.04)], [Vector2(.10, .50), Vector2(.88, .55)]],
	"E": [[Vector2(.14, 1), Vector2(.12, .02)], [Vector2(.14, .97), Vector2(.86, 1)], [Vector2(.13, .52), Vector2(.72, .55)], [Vector2(.12, .03), Vector2(.88, .0)]],
	"D": [[Vector2(.14, 1), Vector2(.12, 0)], [Vector2(.10, .98), Vector2(.55, .94), Vector2(.86, .68), Vector2(.86, .32), Vector2(.52, .04), Vector2(.10, .02)]],
	"O": [[Vector2(.52, 1), Vector2(.18, .82), Vector2(.10, .45), Vector2(.28, .07), Vector2(.60, .02), Vector2(.88, .28), Vector2(.88, .68), Vector2(.66, .95), Vector2(.46, .98)]],
	"M": [[Vector2(.06, 0), Vector2(.12, 1), Vector2(.48, .34), Vector2(.86, 1), Vector2(.94, .02)]],
	"U": [[Vector2(.12, 1), Vector2(.12, .30), Vector2(.36, .02), Vector2(.66, .03), Vector2(.86, .30), Vector2(.88, .98)]],
	"S": [[Vector2(.84, .86), Vector2(.54, 1), Vector2(.20, .86), Vector2(.22, .62), Vector2(.72, .44), Vector2(.86, .20), Vector2(.52, .0), Vector2(.12, .12)]],
	"A": [[Vector2(.06, 0), Vector2(.48, 1), Vector2(.92, -.03)], [Vector2(.22, .36), Vector2(.78, .38)]],
	"L": [[Vector2(.16, 1), Vector2(.13, .02), Vector2(.86, .03)]],
}


## on a wall, in capitals, running down before it dried. `p`: the foot of the wall
static func _blood_writing(b: Bake, p: Vector3, lines: Array) -> void:
	var q := Bake.new()
	q.stuff = Bake.RUBBER
	var red := Color(.20, .010, .008)
	var tall := .56
	var wide := .40
	for n in lines.size():
		var line: String = lines[n]
		var x := -(line.length() - 1) * .50 / 2
		for letter in line:
			if FINGER.has(letter):
				var from := Vector2(x - wide / 2, 2.32 - n * .74 + r(-.03, .03))
				var lean := r(-.05, .05)
				for stroke: Array in FINGER[letter]:
					var last := Vector2.INF
					for i in stroke.size():
						var at: Vector2 = stroke[i]
						var to := from + Vector2(at.x * wide + at.y * lean, at.y * tall) + Vector2(r(-.012, .012), r(-.012, .012))
						if last != Vector2.INF:
							for k in 4:  # thicker where the finger was full
								_stroke(q, last.lerp(to, k / 4.0), last.lerp(to, (k + 1.15) / 4.0), r(0, .006), r(.055, .090), red.lightened(r(0, .035)), false)
						last = to
					if _rng.randf() < .75:  # and it ran
						var foot: Vector2 = stroke[_rng.randi() % stroke.size()]
						var top := from + Vector2(foot.x * wide, foot.y * tall)
						var end := maxf(1.32, top.y - r(.18, .75))
						_stroke(q, top, Vector2(top.x + r(-.01, .01), end), .004, r(.014, .026), red, false)
						_stroke(q, Vector2(top.x, end + .03), Vector2(top.x, end), .006, .034, red, false)
			x += .50
	b.merge(q, Transform3D(Basis.IDENTITY, p))
	b.stuff = -1


# ------------------------------------------------------------------ the Crypt

const MARBLE := Color(.47, .485, .49)
static var _angels: Dictionary = {}  ## watching -> mesh: they're all the same
const OLD_GOLD := Color(.50, .35, .12)
const CRIMSON := Color(.33, .022, .035)


static func _arm(b: Bake, shoulder: Vector3, elbow: Vector3, hand: Vector3, c: Color) -> void:
	b.limb(shoulder, elbow, .085, .070, c, 8)  # a wide sleeve
	b.limb(elbow, hand, .078, .040, c.lightened(.02), 8)
	b.limb(elbow, elbow.lerp(hand, .55) + Vector3(0, -.13, 0), .060, .018, c.darkened(.05), 6)


## A woman in a long robe, wings folded. Her hands hide her eyes; `watching`, they're down, and she looks at you.
static func stone_angel(watching: bool) -> ArrayMesh:
	if _angels.has(watching):
		return _angels[watching]
	var b := Bake.new()
	b.stuff = Bake.PLAIN
	var c := MARBLE
	b.box(Vector3(.86, .16, .78), c.darkened(.45), Vector3(0, .08, 0))
	b.box(Vector3(.74, .26, .66), c.darkened(.32), Vector3(0, .28, 0))
	b.box(Vector3(.80, .07, .72), c.darkened(.22), Vector3(0, .43, 0))
	var y := .46
	b.cyl(.17, .33, .80, c, Vector3(0, y + .40, 0), Vector3.ZERO, 14)  # her robe, in folds
	for i in 15:
		var a := TAU * i / 15
		b.limb(Vector3(cos(a) * .325, y + .01, sin(a) * .325), Vector3(cos(a + .12) * .165, y + .80, sin(a + .12) * .165), .038 + .012 * (i % 2), .016, c.lightened(.05) if i % 2 else c.darkened(.10), 6)
	b.limb(Vector3(0, y + .76, 0), Vector3(0, y + 1.02, .01), .155, .175, c, 12)
	b.ball(.18, c, Vector3(0, y + 1.05, .01), Vector3(1.12, .72, .82), 12)
	b.limb(Vector3(-.15, y + .82, .02), Vector3(.15, y + .78, .02), .15, .15, c.darkened(.08), 10)
	for i in 3:  # drapery across the chest
		b.limb(Vector3(-.17, y + 1.10 - i * .07, .11), Vector3(.14, y + .92 - i * .06, .15), .024, .020, c.darkened(.08), 6)
	var bow := 0.0 if watching else -.055
	var head := Vector3(0, y + 1.33 + bow, .03 if watching else .075)
	b.limb(Vector3(0, y + 1.12, .01), head, .062, .058, c, 8)
	b.ball(.125, c.lightened(.04), head, Vector3(.88, 1.10, .98), 14)
	var hair := c.darkened(.14)
	b.ball(.135, hair, head + Vector3(0, .035, -.030), Vector3(.98, 1.0, .95), 12)
	b.ball(.070, hair, head + Vector3(0, .045, -.155), Vector3.ONE, 9)
	for side in [-1, 1]:
		for i in 3:
			b.limb(head + Vector3(side * .02, .145 - i * .012, .05 - i * .02), head + Vector3(side * (.118 + i * .004), .0 - i * .03, .035 - i * .035), .028, .022, hair.lightened(.03 * i), 6)
	b.limb(head + Vector3(-.112, .085, .02), head + Vector3(.112, .085, .02), .012, .012, c.lightened(.08), 5)
	if watching:  # a calm, blank face
		b.ball(.026, c.lightened(.10), head + Vector3(0, -.012, .122), Vector3(.75, 1.5, .9), 7)
		for side in [-1, 1]:
			b.ball(.027, c.darkened(.52), head + Vector3(side * .043, .022, .100), Vector3(1.15, .72, .5), 8)
			b.ball(.016, c.lightened(.02), head + Vector3(side * .043, .020, .112), Vector3(1.1, .75, .5), 7)
			b.limb(head + Vector3(side * .018, .052, .118), head + Vector3(side * .070, .050, .095), .010, .008, c.darkened(.05), 5)
		b.box(Vector3(.052, .011, .012), c.darkened(.45), head + Vector3(0, -.066, .108))
	for side in [-1, 1]:
		var shoulder := Vector3(side * .175, y + 1.09, .01)
		if watching:
			_arm(b, shoulder, Vector3(side * .225, y + .84, .10), Vector3(side * .045, y + .80, .235), c)
			b.ball(.042, c.lightened(.05), Vector3(side * .030, y + .80, .250), Vector3(.8, .7, 1.1), 7)
		else:
			_arm(b, shoulder, Vector3(side * .215, y + .98, .215), head + Vector3(side * .070, -.030, .145), c)
			b.ball(.050, c.lightened(.05), head + Vector3(side * .050, .012, .140), Vector3(.85, 1.15, .55), 8)
			for k in 4:
				b.limb(head + Vector3(side * (.022 + k * .021), .020, .155), head + Vector3(side * (.014 + k * .019), .092 - absf(k - 1.4) * .008, .128), .0115, .008, c.lightened(.07), 5)
		# her wings: an arched edge, then three rows of feathers
		var root := Vector3(side * .06, y + 1.02, -.15)
		var top := Vector3(side * .30, y + 1.46, -.27)
		var out := Vector3(side * .44, y + 1.18, -.29)
		b.limb(root, top, .055, .050, c.lightened(.03), 8)
		b.limb(top, out, .050, .030, c.lightened(.03), 8)
		for row in 3:
			var many := 7 - row
			for i in many:
				var k := float(i) / (many - 1)
				var from := (root.lerp(top, k * 1.6) if k < .62 else top.lerp(out, (k - .62) / .38)) + Vector3(0, .0, -.012 + row * .018)
				var drop: float = [1.05, .68, .36][row] * lerpf(.86, 1.0, 1.0 - absf(k - .7))
				var tip := from + Vector3(side * (.03 + k * .10), -drop, -.02)
				var feather := c.lightened(.05 * ((i + row) % 2)).darkened(.10 - row * .05)
				b.limb(from, from.lerp(tip, .72), .036, .046, feather, 6)
				b.limb(from.lerp(tip, .72), tip, .046, .010, feather, 6)
	_angels[watching] = b.mesh()
	return _angels[watching]


## a red runner with a gold edge, as long as its size says
static func _carpet(b: Bake, p: Vector3, s: Vector2) -> void:
	b.stuff = Bake.CLOTH
	var along := s.x > s.y
	var w := s.x / 2 - (0.0 if along else .22)
	var d := s.y / 2 - (.22 if along else 0.0)
	b.quad(p.x - w, p.z - d, p.x + w, p.z + d, .006, CRIMSON.darkened(.35))
	b.quad(p.x - w + .10, p.z - d + .10, p.x + w - .10, p.z + d - .10, .009, OLD_GOLD.darkened(.1))
	b.quad(p.x - w + .18, p.z - d + .18, p.x + w - .18, p.z + d - .18, .012, CRIMSON)
	var long := maxf(s.x, s.y)
	for i in int(long / 1.5):  # diamonds down its middle
		var at := -long / 2 + .75 + i * 1.5 + fmod(long, 1.5) / 2
		var q := p + (Vector3(at, .014, 0) if along else Vector3(0, .014, at))
		b.box(Vector3(.40, .004, .40), OLD_GOLD.darkened(.25), q, Vector3(0, 45, 0))
		b.box(Vector3(.30, .005, .30), CRIMSON.darkened(.2), q + Vector3(0, .001, 0), Vector3(0, 45, 0))
		b.box(Vector3(.12, .006, .12), OLD_GOLD.darkened(.1), q + Vector3(0, .001, 0), Vector3(0, 45, 0))
	b.stuff = -1


## a tall lancet window. `which`: 0 = a red rose, 1 = a blue moon
static func _stained_glass(b: Bake, p: Vector3, which: int) -> void:
	var lead := Color(.045, .045, .055)
	var stone := Color(.29, .275, .34)
	var panes: Array = [[Color(.62, .06, .07), Color(.80, .40, .08), Color(.40, .04, .16), Color(.74, .16, .06)], [Color(.10, .18, .66), Color(.30, .16, .62), Color(.08, .38, .60), Color(.16, .10, .42)]][which]
	b.stuff = Bake.PLAIN
	b.box(Vector3(.84, 1.56, .02), lead, p + Vector3(0, -.22, 0))
	b.prism(Vector3(.84, .62, .02), lead, p + Vector3(0, .87, 0))
	for y in 7:  # small panes
		for x in 4:
			var c: Color = panes[(x * 3 + y * 5 + x * y) % 4]
			b.box(Vector3(.175, .185, .012), c.darkened(r(0, .25)), p + Vector3(-.30 + x * .20, -.86 + y * .215, .014), Vector3.ZERO, true)
	for q in [[-.17, .70, .17], [0.0, .70, .15], [.17, .70, .17], [0.0, .90, .17]]:
		b.box(Vector3(q[2], .17, .012), panes[1].darkened(.1), p + Vector3(q[0] * .85, q[1], .014), Vector3.ZERO, true)
	var mid := p + Vector3(0, .02, .026)
	b.cyl(.33, .33, .012, lead, mid, Vector3(90, 0, 0), 18)
	if which == 0:  # petals around a golden heart
		for ring in 2:
			for i in 8 - ring * 3:
				var a := TAU * i / (8 - ring * 3) + ring * .4
				var far := .215 - ring * .115
				b.cyl(.074 - ring * .012, .074 - ring * .012, .012, Color(.85, .07, .10).darkened(ring * .3), mid + Vector3(cos(a) * far, sin(a) * far, .010 + ring * .004), Vector3(90, 0, 0), 9, true)
		b.cyl(.052, .052, .012, Color(1.0, .70, .20), mid + Vector3(0, 0, .020), Vector3(90, 0, 0), 10, true)
	else:  # a crescent, and stars
		b.cyl(.29, .29, .012, Color(.07, .08, .34), mid + Vector3(0, 0, .008), Vector3(90, 0, 0), 18, true)
		b.cyl(.21, .21, .012, Color(.85, .88, 1.0), mid + Vector3(-.03, 0, .014), Vector3(90, 0, 0), 16, true)
		b.cyl(.18, .18, .012, Color(.07, .08, .34), mid + Vector3(.05, .035, .020), Vector3(90, 0, 0), 16, true)
		for q in [[.10, .08], [.16, -.06], [.05, -.02]]:
			b.box(Vector3(.035, .035, .012), Color(.95, .90, .60), mid + Vector3(q[0], q[1], .028), Vector3(0, 0, 45), true)
	b.stuff = Bake.STONE  # its frame
	for side in [-1, 1]:
		b.limb(p + Vector3(side * .47, -1.02, .06), p + Vector3(side * .47, .56, .06), .070, .065, stone, 8)
		b.limb(p + Vector3(side * .47, .56, .06), p + Vector3(side * .30, .94, .06), .065, .060, stone, 8)
		b.limb(p + Vector3(side * .30, .94, .06), p + Vector3(0, 1.24, .06), .060, .055, stone, 8)
		b.box(Vector3(.18, .09, .18), stone.lightened(.06), p + Vector3(side * .47, .56, .07))
	b.box(Vector3(1.16, .12, .24), stone.lightened(.04), p + Vector3(0, -1.05, .08))
	b.stuff = -1


static func _banner(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	b.limb(p + Vector3(-.50, 2.40, .04), p + Vector3(.50, 2.40, .04), .025, .025, OLD_GOLD.darkened(.2), 7)
	for x in [-.52, .52]:
		b.ball(.05, OLD_GOLD, p + Vector3(x, 2.40, .04), Vector3.ONE, 8)
	b.stuff = Bake.CLOTH
	for i in 6:  # it hangs in folds
		var x := -.35 + i * .14
		var long := 1.42 + (.10 if i in [1, 4] else 0.0)
		b.box(Vector3(.145, long, .03), CRIMSON.lightened(.03 * (i % 2)), p + Vector3(x, 2.40 - long / 2, .015 * (i % 2)))
		b.prism(Vector3(.145, .16, .028), CRIMSON.lightened(.03 * (i % 2)), p + Vector3(x, 2.40 - long - .08, .015 * (i % 2)), Vector3(0, 0, 180))
	for x in [-.41, .41]:
		b.box(Vector3(.03, 1.42, .034), OLD_GOLD.darkened(.1), p + Vector3(x, 1.69, .008))
	b.stuff = Bake.STEEL  # a bat's wings around a thorn
	var mid := p + Vector3(0, 1.82, .045)
	b.prism(Vector3(.12, .42, .015), OLD_GOLD, mid + Vector3(0, -.04, 0), Vector3(0, 0, 180))
	for side in [-1, 1]:
		b.limb(mid + Vector3(side * .03, .10, 0), mid + Vector3(side * .26, .20, 0), .022, .014, OLD_GOLD, 5)
		for k in 3:
			b.limb(mid + Vector3(side * (.10 + k * .08), .13 + k * .03, 0), mid + Vector3(side * (.08 + k * .09), -.06 + k * .05, 0), .018, .006, OLD_GOLD.darkened(.08), 5)
	b.stuff = -1


static func _candelabra(b: Bake, p: Vector3) -> void:
	var iron := Color(.13, .115, .12)
	b.stuff = Bake.STEEL
	for i in 3:
		var a := TAU * i / 3 + .5
		b.limb(p + Vector3(0, .16, 0), p + Vector3(cos(a) * .24, .03, sin(a) * .24), .03, .022, iron, 6)
	b.limb(p + Vector3(0, .10, 0), p + Vector3(0, 1.22, 0), .030, .024, iron, 7)
	for y in [.40, .78, 1.10]:
		b.ball(.048, OLD_GOLD.darkened(.25), p + Vector3(0, y, 0), Vector3(1, .7, 1), 8)
	for i in 5:
		var a := TAU * i / 5 + .3
		var tip := p + (Vector3(cos(a) * .25, 1.24, sin(a) * .25) if i else Vector3(0, 1.38, 0))
		b.stuff = Bake.STEEL
		if i:
			b.limb(p + Vector3(0, 1.02, 0), p + Vector3(cos(a) * .16, 1.02, sin(a) * .16), .018, .018, iron, 5)
			b.limb(p + Vector3(cos(a) * .16, 1.02, sin(a) * .16), tip, .018, .016, iron, 5)
		else:
			b.limb(p + Vector3(0, 1.2, 0), tip, .022, .018, iron, 5)
		b.cyl(.065, .035, .035, OLD_GOLD.darkened(.2), tip, Vector3.ZERO, 8)
		b.stuff = Bake.PLAIN
		var tall := r(.13, .24)
		b.cyl(.032, .036, tall, Color(.82, .76, .60), tip + Vector3(0, tall / 2, 0), Vector3.ZERO, 7)
		b.cyl(0, .026, .10, Color(1, .70, .24), tip + Vector3(0, tall + .06, 0), Vector3.ZERO, 6, true)
	b.stuff = -1


## it stopped a long time ago
static func _tall_clock(b: Bake, p: Vector3) -> void:
	var wood := Color(.13, .070, .045)
	b.stuff = Bake.WOOD
	b.box(Vector3(.82, .36, .52), wood.darkened(.1), p + Vector3(0, .18, 0))
	b.box(Vector3(.62, 1.30, .40), wood, p + Vector3(0, 1.0, 0))
	b.box(Vector3(.80, .72, .48), wood.lightened(.03), p + Vector3(0, 1.98, 0))
	b.box(Vector3(.88, .06, .54), wood.lightened(.08), p + Vector3(0, 2.36, 0))
	b.prism(Vector3(.84, .50, .44), wood, p + Vector3(0, 2.63, 0))
	for x in [-.40, .40]:
		b.cyl(0, .06, .40, wood.lightened(.08), p + Vector3(x, 2.58, .14), Vector3(0, 45, 0), 4)
	b.stuff = Bake.GLAZE
	b.box(Vector3(.38, .98, .02), Color(.02, .02, .03), p + Vector3(0, 1.02, .205))
	b.stuff = Bake.STEEL
	b.limb(p + Vector3(0, 1.48, .23), p + Vector3(.05, .84, .23), .012, .012, OLD_GOLD, 5)
	b.cyl(.10, .10, .025, OLD_GOLD, p + Vector3(.055, .78, .23), Vector3(90, 0, 0), 14)
	b.cyl(.30, .30, .03, OLD_GOLD.darkened(.2), p + Vector3(0, 1.98, .245), Vector3(90, 0, 0), 20)
	b.stuff = Bake.PLAIN
	b.cyl(.26, .26, .03, Color(.66, .62, .48), p + Vector3(0, 1.98, .255), Vector3(90, 0, 0), 20)
	for i in 12:
		var a := TAU * i / 12
		b.box(Vector3(.016, .05, .008), Color(.05, .04, .04), p + Vector3(sin(a) * .215, 1.98 + cos(a) * .215, .274), Vector3(0, 0, -rad_to_deg(a)))
	for q in [[TAU * (3 + 7 / 60.0) / 12, .12, .026], [TAU * 7 / 60.0, .19, .016]]:  # 3:07
		b.box(Vector3(q[2], q[1], .008), Color(.05, .04, .04), p + Vector3(sin(q[0]) * q[1] / 2, 1.98 + cos(q[0]) * q[1] / 2, .280), Vector3(0, 0, -rad_to_deg(q[0])))
	b.stuff = -1


## two graves dug in a wall, one above the other. `p`: the foot of the wall
static func _burial_niche(b: Bake, p: Vector3) -> void:
	var stone := Color(.27, .255, .32)
	for row in 2:
		var y := .42 + row * 1.0
		b.stuff = Bake.STONE
		b.box(Vector3(1.62, .74, .02), Color(.020, .018, .024), p + Vector3(0, y + .40, .01))
		b.box(Vector3(1.80, .10, .30), stone, p + Vector3(0, y, .13))
		b.box(Vector3(1.80, .10, .16), stone.lightened(.04), p + Vector3(0, y + .82, .06))
		for x in [-.86, .86]:
			b.box(Vector3(.10, .76, .16), stone.lightened(.02), p + Vector3(x, y + .41, .06))
		b.stuff = Bake.CLOTH  # wrapped
		var c := Color(.36, .32, .25).darkened(r(0, .2))
		var flip := -1.0 if row else 1.0
		b.limb(p + Vector3(-.60 * flip, y + .16, .15), p + Vector3(-.05 * flip, y + .19, .15), .075, .13, c, 9)
		b.limb(p + Vector3(-.05 * flip, y + .19, .15), p + Vector3(.36 * flip, y + .20, .15), .13, .12, c, 9)
		for i in 7:
			var x := (-.56 + i * .15) * flip
			b.cyl(.095 + i * .008, .095 + i * .008, .035, c.darkened(.22), p + Vector3(x, y + .175, .15), Vector3(0, 0, 90 + r(-14, 14)), 9)
		b.stuff = Bake.PLAIN  # but for the skull
		var bone := Color(.52, .48, .38)
		var skull := p + Vector3(.55 * flip, y + .19, .16)
		b.ball(.105, bone, skull, Vector3(1.1, .95, .95), 10)
		b.box(Vector3(.08, .06, .09), bone.darkened(.08), skull + Vector3(-.01 * flip, -.085, .035))
		for side in [-1, 1]:
			b.ball(.027, Color(.02, .015, .015), skull + Vector3(side * .038, .0, .088), Vector3(1, 1.1, .6), 6)
	b.stuff = -1


## bones and black iron, on two steps
static func _throne(b: Bake, p: Vector3) -> void:
	var stone := Color(.19, .18, .24)
	var iron := Color(.10, .095, .12)
	var bone := Color(.50, .46, .36)
	b.stuff = Bake.STONE
	b.box(Vector3(1.66, .16, 1.60), stone.darkened(.2), p + Vector3(0, .08, 0))
	b.box(Vector3(1.36, .16, 1.24), stone, p + Vector3(0, .24, -.12))
	b.stuff = Bake.CLOTH
	b.box(Vector3(.62, .012, 1.62), CRIMSON, p + Vector3(0, .325, .05))
	b.stuff = Bake.STEEL
	b.box(Vector3(.92, .46, .74), iron, p + Vector3(0, .55, -.18))
	b.box(Vector3(.92, 1.60, .16), iron.lightened(.03), p + Vector3(0, 1.50, -.52))
	b.prism(Vector3(.92, .70, .16), iron.lightened(.03), p + Vector3(0, 2.65, -.52))
	for side in [-1, 1]:
		b.cyl(0, .10, .80, iron.lightened(.08), p + Vector3(side * .50, 2.62, -.52), Vector3(0, 45, 0), 4)
		b.box(Vector3(.16, 1.86, .20), iron.lightened(.06), p + Vector3(side * .50, 1.32, -.52))
		b.box(Vector3(.17, .14, .72), iron.lightened(.06), p + Vector3(side * .46, .98, -.14))
		b.box(Vector3(.15, .50, .15), iron, p + Vector3(side * .46, .66, .15))
	b.stuff = Bake.CLOTH
	b.box(Vector3(.70, .10, .60), CRIMSON.lightened(.02), p + Vector3(0, .82, -.14))
	b.box(Vector3(.58, 1.10, .05), CRIMSON.lightened(.02), p + Vector3(0, 1.48, -.43))
	b.stuff = Bake.PLAIN
	for side in [-1, 1]:  # ribs up its back, a skull under each hand
		for i in 6:
			b.limb(p + Vector3(side * .05, 1.02 + i * .17, -.39), p + Vector3(side * (.34 - i * .015), 1.12 + i * .17, -.40), .026, .012, bone.darkened(.05 * (i % 2)), 5)
	for at: Vector3 in [Vector3(-.46, 1.12, .17), Vector3(.46, 1.12, .17), Vector3(0, 2.42, -.40)]:
		b.ball(.13, bone, p + at, Vector3(.92, 1.0, 1.0), 10)
		b.box(Vector3(.12, .08, .10), bone.darkened(.1), p + at + Vector3(0, -.11, .06))
		for side in [-1, 1]:
			b.ball(.034, Color(.02, .01, .02), p + at + Vector3(side * .045, .0, .110), Vector3(1, 1.1, .6), 6)
			b.ball(.012, Color(.60, .35, 1.0), p + at + Vector3(side * .045, .0, .128), Vector3.ONE, 5, true)
	b.limb(p + Vector3(0, .98, -.40), p + Vector3(0, 2.10, -.40), .035, .030, bone.darkened(.1), 6)
	b.stuff = -1


## a chest that burst with it
static func _treasure(b: Bake, p: Vector3) -> void:
	var wood := Color(.19, .10, .055)
	b.stuff = Bake.WOOD
	b.box(Vector3(.90, .40, .52), wood, p + Vector3(0, .20, -.04))
	b.box(Vector3(.90, .06, .50), wood.lightened(.05), p + Vector3(0, .60, -.36), Vector3(-72, 0, 0))
	b.stuff = Bake.STEEL
	for x in [-.38, 0.0, .38]:
		b.box(Vector3(.07, .42, .54), OLD_GOLD.darkened(.35), p + Vector3(x, .20, -.04))
		b.box(Vector3(.07, .07, .52), OLD_GOLD.darkened(.35), p + Vector3(x, .605, -.355), Vector3(-72, 0, 0))
	b.box(Vector3(.14, .14, .04), OLD_GOLD, p + Vector3(0, .32, .24))
	b.ball(.34, OLD_GOLD.darkened(.1), p + Vector3(0, .38, -.04), Vector3(1.2, .38, .66), 12)
	for i in 46:
		var a := r(0, TAU)
		var inside := i < 26
		var at := p + (Vector3(cos(a) * r(0, .36), .47 + r(0, .05), -.04 + sin(a) * r(0, .18)) if inside else Vector3(cos(a) * r(.35, .72), .015, .16 + absf(sin(a)) * r(.12, .40)))
		b.cyl(.040, .040, .012, Color(.72, .50, .14).lightened(r(0, .2)), at, Vector3(r(-28, 28) if inside else 0.0, 0, r(-28, 28) if inside else 0.0), 9)
	b.stuff = Bake.GLAZE
	for q in [[-.18, .52, .05, Color(.60, .03, .06)], [.16, .54, -.02, Color(.05, .16, .60)], [.02, .55, .08, Color(.05, .45, .18)], [.44, .05, .40, Color(.60, .03, .06)]]:
		b.ball(.042, q[3], p + Vector3(q[0], q[1], q[2]), Vector3(1, .8, 1), 6)
	b.stuff = Bake.STEEL  # a cup
	b.cyl(.075, .035, .11, OLD_GOLD.lightened(.1), p + Vector3(-.28, .60, -.08), Vector3(0, 0, 24), 10)
	b.stuff = -1


# ------------------------------------------------------------------ the city

const RAIL := Color(.56, .58, .61)
const OLIVE := Color(.17, .19, .11)
const CHAR := Color(.045, .040, .036)


## the train nobody left in: three cars' worth of side, two of its doors wide open, seats and what's on them inside
static func _last_train(b: Bake, p: Vector3) -> void:
	var steel := Color(.32, .36, .43)
	var band := Color(.72, .52, .14)
	var half := 4.05
	b.stuff = Bake.STEEL
	b.box(Vector3(half * 2 - .1, .25, .9), Color(.06, .06, .08), p + Vector3(0, .12, 0))
	b.box(Vector3(half * 2, .06, 1.0), Color(.15, .155, .165), p + Vector3(0, .26, 0))  # its floor
	b.box(Vector3(half * 2, 1.45, .06), Color(.25, .27, .29), p + Vector3(0, .98, -.47))
	b.box(Vector3(half * 2, .08, 1.0), steel.lightened(.05), p + Vector3(0, 1.74, 0))
	b.box(Vector3(half * 2 - .2, .12, .84), steel.lightened(.1), p + Vector3(0, 1.83, 0))
	for x in [-half, half]:
		b.box(Vector3(.08, 1.5, 1.0), steel, p + Vector3(x, .98, 0))
	for x in [-1.35, 1.35]:  # between two cars
		b.box(Vector3(.10, 1.56, .98), Color(.07, .07, .075), p + Vector3(x, .98, 0))
		for i in 4:
			b.box(Vector3(.13, 1.52, .03), Color(.10, .10, .105), p + Vector3(x, .98, .50 - i * .03))
	var side := func(from: float, to: float) -> void:  # a stretch of the side with its windows
		var w := to - from
		var mid := (from + to) / 2
		b.stuff = Bake.PAINT
		b.box(Vector3(w, .70, .06), steel, p + Vector3(mid, .62, .47))
		b.box(Vector3(w, .15, .075), band, p + Vector3(mid, .66, .47))
		b.box(Vector3(w, .20, .06), steel, p + Vector3(mid, 1.62, .47))
		var n := maxi(1, roundi(w / .62))
		for i in n + 1:
			b.box(Vector3(.09, .58, .06), steel, p + Vector3(from + .045 + (w - .09) * i / n, 1.25, .47))
	for car: float in [-2.70, 0.0, 2.70]:
		side.call(car - 1.30, car - .46)
		side.call(car + .46, car + 1.30)
		b.stuff = Bake.STEEL
		b.box(Vector3(.98, .10, .09), steel.darkened(.3), p + Vector3(car, 1.67, .47))
		b.box(Vector3(.92, .03, .14), band, p + Vector3(car, .285, .50))
		for k in [-1, 1]:  # its two leaves, pushed back over the side; the last car's got stuck half way
			var gone := .62 if car < 2.0 else (.62 if k < 0 else .30)
			b.box(Vector3(.40, 1.36, .035), steel.darkened(.22), p + Vector3(car + k * gone, .96, .525))
			b.stuff = Bake.GLAZE
			b.box(Vector3(.24, .46, .04), Color(.06, .09, .10), p + Vector3(car + k * gone, 1.22, .528))
			b.stuff = Bake.STEEL
		for k in [-1, 1]:  # seats along the back, a pole
			b.stuff = Bake.PAINT
			b.box(Vector3(.78, .07, .30), Color(.42, .13, .09), p + Vector3(car + k * .80, .56, -.26))
			b.box(Vector3(.78, .36, .06), Color(.42, .13, .09).darkened(.1), p + Vector3(car + k * .80, .78, -.42), Vector3(-8, 0, 0))
			b.stuff = Bake.STEEL
			b.limb(p + Vector3(car + k * .34, .28, -.05), p + Vector3(car + k * .34, 1.70, -.05), .018, .018, Color(.70, .62, .30), 6)
	b.stuff = Bake.CLOTH  # what they dropped
	b.box(Vector3(.34, .22, .20), Color(.13, .16, .22), p + Vector3(-2.52, .40, .12), Vector3(0, 24, 0))
	b.box(Vector3(.40, .30, .18), Color(.26, .15, .07), p + Vector3(.12, .43, -.02), Vector3(0, -14, 0))
	b.stuff = -1
	for q in [[Vector3(.80, .57, -.20), 0.0], [Vector3(-3.42, .57, -.20), 8.0]]:  # and two who are still waiting
		var who := Models.figure("zombie_medic" if q[1] else "zombie", {"leg_l": Vector3(-82, 0, 6), "leg_r": Vector3(-80, 0, -6), "shin_l": Vector3(78, 0, 0), "shin_r": Vector3(74, 0, 0),
			"arm_l": Vector3(40, 0, 10), "arm_r": Vector3(20, 0, -8), "head": Vector3(38, 0, q[1] * 2), "top": Vector3(10, 0, 0)}, Color(.62, .62, .64))
		b.merge(who, Transform3D(Basis.from_scale(Vector3(.72, .72, .72)), p + q[0] + Vector3(0, -.62, 0)))


static func _cart_big(b: Bake, p: Vector3, turn: Basis) -> void:
	var q := Bake.new()
	_cart(q, Vector3.ZERO)
	b.merge(q, Transform3D(turn * Basis.from_scale(Vector3.ONE * 1.3), p))


static func _cart(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	var wire := RAIL.darkened(r(.05, .25))
	var red := Color(.50, .07, .05)
	var corner := func(k: float, h: float, z: float) -> Vector3:  # the basket: wider at the top, deeper by the handle
		return p + Vector3(lerpf(-.40, .46, k) + (.05 if k > .5 else -.03) * h, lerpf(lerpf(.34, .46, k), .86, h), z * lerpf(.20, .27, h))
	for h: float in [0.0, .33, .66, 1.0]:
		var thick := .020 if h in [0.0, 1.0] else .010
		for z in [-1, 1]:
			b.limb(corner.call(0.0, h, z), corner.call(1.0, h, z), thick, thick, wire, 4)
		for k in [0.0, 1.0]:
			b.limb(corner.call(k, h, -1), corner.call(k, h, 1), thick, thick, wire, 4)
	for i in 9:
		for z in [-1, 1]:
			b.limb(corner.call(i / 8.0, 0.0, z), corner.call(i / 8.0, 1.0, z), .008, .008, wire, 3)
		b.limb(corner.call(i / 8.0, 0.0, -1), corner.call(i / 8.0, 0.0, 1), .008, .008, wire, 3)
	for i in 5:
		for k in [0.0, 1.0]:
			b.limb(corner.call(k, 0.0, -1 + i * .5), corner.call(k, 1.0, -1 + i * .5), .008, .008, wire, 3)
	for z in [-1, 1]:  # its frame, its handle, its wheels
		b.limb(p + Vector3(-.50, .98, z * .24), p + Vector3(-.36, .14, z * .20), .020, .020, wire.darkened(.1), 5)
		b.limb(p + Vector3(-.36, .14, z * .20), p + Vector3(.42, .14, z * .17), .020, .020, wire.darkened(.1), 5)
		b.limb(p + Vector3(.42, .14, z * .17), p + Vector3(.36, .46, z * .18), .016, .016, wire.darkened(.1), 5)
	b.stuff = Bake.PAINT
	b.limb(p + Vector3(-.50, .98, -.27), p + Vector3(-.50, .98, .27), .034, .034, red, 7)
	b.stuff = Bake.RUBBER
	for x in [-.34, .40]:
		for z in [-.19, .19]:
			b.cyl(.065, .065, .04, Color(.05, .05, .052), p + Vector3(x, .065, z), Vector3(90, 0, 0), 9)
	b.stuff = -1
	if _rng.randf() < .7:  # what they had piled in it
		b.stuff = Bake.PAINT
		for i in 6:
			var c: Color = [Color(.52, .10, .07), Color(.16, .30, .14), Color(.60, .50, .20), Color(.18, .24, .40), Color(.55, .53, .48)][_rng.randi() % 5]
			b.box(Vector3(r(.13, .24), r(.12, .22), r(.12, .18)), c.darkened(r(0, .25)), p + Vector3(r(-.24, .30), .52 + i * .035, r(-.10, .10)), Vector3(r(-14, 14), r(0, 90), r(-14, 14)))
		b.stuff = -1


## one side of the cell, along its longest way; the front one has a gate and its lock
static func _cell_bars(b: Bake, p: Vector3, s: Vector2, gate: bool) -> void:
	var long := maxf(s.x, s.y)
	var along := Vector3(1, 0, 0) if s.x > s.y else Vector3(0, 0, 1)
	var iron := IRON.lightened(.10)
	var tall := 2.1
	b.stuff = Bake.STEEL
	for i in roundi(long / .2) + 1:
		b.limb(p + along * (-long / 2 + i * .2), p + along * (-long / 2 + i * .2) + Vector3(0, tall, 0), .024, .024, iron, 5)
	for y: float in [.10, 1.05, tall]:
		b.box(along * long + (Vector3.ONE - along) * Vector3(.06, .07, .06), iron.darkened(.15), p + Vector3(0, y, 0))
	for k in [-1, 1]:
		b.box(Vector3(.12, tall + .06, .12), iron.darkened(.25), p + along * k * long / 2 + Vector3(0, tall / 2, 0))
	if gate:
		for x in [.55, 1.55]:
			b.box(Vector3(.08, tall, .10), iron.darkened(.25), p + Vector3(x, tall / 2, 0))
		b.box(Vector3(.26, .34, .12), Color(.20, .205, .21), p + Vector3(.66, 1.05, .03))
		b.box(Vector3(.05, .10, .02), Color(.02, .02, .02), p + Vector3(.66, 1.03, .095))
		b.stuff = Bake.PAINT
		b.box(Vector3(.52, .24, .02), Color(.60, .58, .50), p + Vector3(-.9, 1.52, .05), Vector3(0, 0, -3))  # who's in there
		for i in 3:
			b.box(Vector3(.36 - i * .07, .022, .006), Color(.10, .10, .11), p + Vector3(-.92, 1.58 - i * .055, .063), Vector3(0, 0, -3))
	b.stuff = -1


const SWING_H := 1.86


## the Brood Queen's: an egg of dirty silk as high as a man, held to the floor by its threads, something dark curled up
## in it. Torn: an empty shell
static func cocoon(torn: bool) -> ArrayMesh:
	var b := Bake.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var silk := Color(.27, .265, .215)
	var hide := Color(.13, .05, .19)
	var slime := Color(.55, .95, .20)
	# its outline: how wide it is at each height
	var wide := func(h: float) -> float: return .70 * pow(sin(PI * pow(clampf(.05 + .95 * h / 2.3, 0, 1), .72)), .8)
	var sides := 18
	var rows := 16
	b.stuff = Bake.CLOTH
	for k in rows:
		for i in sides:
			var mid := TAU * (i + .5) / sides
			var open := absf(angle_difference(mid, PI / 2))  # the tear faces the room
			var h0 := .02 + 2.28 * k / rows
			var h1 := .02 + 2.28 * (k + 1) / rows
			if torn and (h1 > 1.75 - .30 * sin(i * 2.3) or (open < .30 + .55 * h0 / 2.2 and h0 > .25)):
				continue
			var p: Array[Vector3] = []
			for q: Array in [[i, h0], [i + 1, h0], [i + 1, h1], [i, h1]]:
				var a := TAU * float(q[0]) / sides
				var bump := 1.0 + .07 * sin(float(int(q[0]) % sides) * 2.7 + q[1] * 5.0)
				p.append(Vector3(cos(a) * wide.call(q[1]) * bump, q[1], sin(a) * wide.call(q[1]) * bump * .82))
			var shade := .78 + .30 * dice.randf() - .22 * maxf(0.0, 1.0 - h0 / .5)
			b.face(p, Vector3(cos(mid), .25, sin(mid)), silk * Color(shade, shade, shade))
			if torn:  # and its inside
				var back: Array[Vector3] = []
				for v in p:
					back.append(v * Vector3(.96, 1, .96))
				b.face(back, -Vector3(cos(mid), 0, sin(mid)), Color(.07, .09, .04))
	if not torn:  # stretched from its tip to the floor
		for i in 7:
			var a := TAU * (i + .5) / 7
			b.limb(Vector3(0, 2.16, 0), Vector3(cos(a) * 1.25, .01, sin(a) * 1.05), .030, .012, silk.lightened(.10), 5)
	# threads wound around it
	for i in 24 if not torn else 8:
		var h := .22 + (1.70 if not torn else .8) * dice.randf()
		var tilt := dice.randf_range(-.22, .22)
		var from := dice.randf() * TAU
		var last := Vector3.INF
		for s in 12:
			var a := from + s * .36
			var y := h + tilt * sin(a)
			var v := Vector3(cos(a) * (wide.call(y) + .02), y, sin(a) * (wide.call(y) * .82 + .02))
			if last != Vector3.INF and not (torn and absf(angle_difference(a, PI / 2)) < .9):
				b.limb(last, v, .016, .016, silk.lightened(.16), 4)
			last = v
	# threads that hold it to the floor
	for i in 20:
		var a := TAU * i / 20 + dice.randf_range(-.12, .12)
		var y := dice.randf_range(.25, 1.25 if not torn else 1.0)
		var foot := dice.randf_range(.80, 1.30)
		b.limb(Vector3(cos(a) * wide.call(y) * .97, y, sin(a) * wide.call(y) * .8), Vector3(cos(a) * foot, .01, sin(a) * foot * .85), .010, .022, silk.lightened(.06), 4)
	b.stuff = Bake.RESIN
	if not torn:  # legs and a head pushing against the silk, and what glows through it
		for q: Array in [[-.62, .45, 1.20], [-.34, .40, 1.05], [.10, .42, 1.10], [.36, .50, 1.30], [-.20, 1.55, 1.15], [.16, 1.15, 1.60]]:
			var a := PI / 2 + float(q[0]) * 1.6
			var v0 := Vector3(cos(a) * wide.call(q[1]) * .97, q[1], sin(a) * wide.call(q[1]) * .80)
			var a1 := a + .30
			var v1 := Vector3(cos(a1) * wide.call(q[2]) * .97, q[2], sin(a1) * wide.call(q[2]) * .80)
			b.limb(v0, (v0 + v1) / 2 * Vector3(1.10, 1, 1.12), .028, .045, hide, 6)
			b.limb((v0 + v1) / 2 * Vector3(1.10, 1, 1.12), v1, .045, .018, hide, 6)
		for q: Array in [[-.16, 1.42, .030], [-.05, 1.47, .036], [.07, 1.47, .036], [.18, 1.42, .030], [-.09, 1.37, .022], [.11, 1.37, .022]]:
			var a := PI / 2 + float(q[0])
			b.ball(q[2], slime, Vector3(cos(a) * wide.call(q[1]) * 1.02, q[1], sin(a) * wide.call(q[1]) * .85), Vector3(1.3, .7, 1), 6, true)
	else:  # flaps that hang on each side of the tear, slime at the bottom
		b.stuff = Bake.CLOTH
		for s in [-1.0, 1.0]:
			for i in 4:
				var y := 1.15 - i * .24
				b.limb(Vector3(s * (.34 + i * .02), y, .40), Vector3(s * (.52 + dice.randf() * .14), y - .30, .62 + dice.randf() * .12), .055, .012, silk.darkened(.1), 5)
		b.stuff = Bake.RESIN
		b.ball(.42, slime.darkened(.55), Vector3(0, .10, .10), Vector3(1.0, .22, .9), 10)
		for i in 5:
			b.ball(.03 + .03 * dice.randf(), slime.darkened(.15), Vector3(dice.randf_range(-.3, .3), .16, dice.randf_range(-.1, .4)), Vector3(1.2, .6, 1), 6, true)
	return b.mesh()


## its frame: the seats are apart (swing_seat), they move
static func swing() -> ArrayMesh:
	var b := Bake.new()
	b.stuff = Bake.PAINT
	var c := Color(.40, .13, .08)
	b.limb(Vector3(-1.62, SWING_H + .02, 0), Vector3(1.62, SWING_H + .02, 0), .05, .05, c, 8)
	for x in [-1.55, 1.55]:
		for z in [-1, 1]:
			b.limb(Vector3(x, SWING_H + .02, 0), Vector3(x * 1.04, 0, z * .52), .045, .045, c.darkened(.12), 7)
		b.limb(Vector3(x * 1.02, .85, -.28), Vector3(x * 1.02, .85, .28), .03, .03, c.darkened(.2), 6)
	return b.mesh()


static func swing_seat() -> ArrayMesh:
	var b := Bake.new()
	b.stuff = Bake.STEEL
	for x in [-.23, .23]:
		b.hoop(.05, .012, RAIL, Vector3(x, -.02, 0), Vector2.ONE, 7)
		for i in 12:  # a chain
			b.limb(Vector3(x, -.05 - i * .113, 0), Vector3(x, -.15 - i * .113, 0), .016 if i % 2 else .010, .010 if i % 2 else .016, RAIL.darkened(.2), 4)
	b.stuff = Bake.WOOD
	b.box(Vector3(.56, .05, .22), WOOD.darkened(.05), Vector3(0, -1.42, 0))
	return b.mesh()


static func _slide(b: Bake, p: Vector3) -> void:  # its ladder to the north
	var c := Color(.13, .25, .34)
	var top := 1.5
	b.stuff = Bake.STEEL
	for x in [-.24, .24]:
		b.limb(p + Vector3(x, 0, -1.10), p + Vector3(x, top + .42, -.72), .028, .028, RAIL.darkened(.3), 6)
		b.limb(p + Vector3(x, 0, -.36), p + Vector3(x, top, -.44), .028, .028, RAIL.darkened(.3), 6)
		b.limb(p + Vector3(x, top + .42, -.72), p + Vector3(x, top + .10, -.30), .024, .024, RAIL.darkened(.3), 6)
	for i in 6:
		b.box(Vector3(.50, .035, .09), RAIL.darkened(.35), p + Vector3(0, .22 + i * .24, -1.05 + i * .055))
	b.box(Vector3(.50, .04, .36), RAIL.darkened(.2), p + Vector3(0, top, -.56))
	b.stuff = Bake.PAINT
	var points := [Vector2(-.40, top), Vector2(-.05, 1.20), Vector2(.35, .72), Vector2(.72, .34), Vector2(1.10, .22)]
	for i in 4:
		var a: Vector2 = points[i]
		var e: Vector2 = points[i + 1]
		var tilt := rad_to_deg(atan2(a.y - e.y, e.x - a.x))
		var mid := p + Vector3(0, (a.y + e.y) / 2, (a.x + e.x) / 2)
		b.box(Vector3(.50, .035, a.distance_to(e) + .03), RAIL.darkened(.05), mid, Vector3(tilt, 0, 0))
		for x in [-.26, .26]:
			b.box(Vector3(.04, .17, a.distance_to(e) + .05), c, mid + Vector3(x, .06, 0), Vector3(tilt, 0, 0))
	b.box(Vector3(.40, .22, .05), c.darkened(.2), p + Vector3(0, .11, 1.0))
	b.stuff = -1


static func _roundabout(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.PAINT
	b.cyl(.80, .80, .07, Color(.46, .35, .10), p + Vector3(0, .24, 0), Vector3.ZERO, 16)
	b.cyl(.82, .82, .035, Color(.32, .10, .07), p + Vector3(0, .21, 0), Vector3.ZERO, 16)
	b.stuff = Bake.STEEL
	b.cyl(.10, .16, .22, IRON.darkened(.2), p + Vector3(0, .11, 0), Vector3.ZERO, 9)
	b.cyl(.05, .05, .80, RAIL.darkened(.2), p + Vector3(0, .62, 0), Vector3.ZERO, 8)
	for i in 4:
		var way := Vector3(cos(i * PI / 2 + .4), 0, sin(i * PI / 2 + .4))
		b.limb(p + Vector3(0, .98, 0), p + way * .66 + Vector3(0, .84, 0), .026, .026, RAIL.darkened(.15), 6)
		b.limb(p + way * .66 + Vector3(0, .84, 0), p + way * .74 + Vector3(0, .26, 0), .026, .026, RAIL.darkened(.15), 6)
	b.stuff = -1


static func _spring_horse(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.STEEL
	for i in 14:
		var a := i * .9
		b.limb(p + Vector3(cos(a) * .12, .05 + i * .022, sin(a) * .12), p + Vector3(cos(a + .9) * .12, .07 + i * .022, sin(a + .9) * .12), .018, .018, IRON.darkened(.1), 4)
	b.stuff = Bake.PAINT
	var c := Color(.56, .50, .40)
	b.box(Vector3(.62, .26, .12), c, p + Vector3(0, .52, 0), Vector3(0, 0, 4))
	b.box(Vector3(.17, .40, .11), c, p + Vector3(.30, .78, 0), Vector3(0, 0, -24))
	b.box(Vector3(.30, .15, .10), c.lightened(.04), p + Vector3(.46, .94, 0), Vector3(0, 0, -14))
	b.box(Vector3(.09, .38, .115), Color(.30, .10, .06), p + Vector3(.21, .82, 0), Vector3(0, 0, -24))
	b.box(Vector3(.08, .30, .10), Color(.30, .10, .06), p + Vector3(-.34, .48, 0), Vector3(0, 0, -20))
	b.box(Vector3(.26, .06, .24), Color(.32, .08, .06), p + Vector3(-.06, .68, 0))
	b.ball(.022, Color(.02, .02, .02), p + Vector3(.48, .97, .055), Vector3.ONE, 5)
	b.stuff = Bake.STEEL
	b.limb(p + Vector3(.26, .80, -.17), p + Vector3(.26, .80, .17), .016, .016, RAIL, 5)
	b.stuff = -1


## black plastic, its zip and a tag. `which`: 0 = shut, 1 = open, with nobody in it, 2 = a hand out of it
static func _body_bag(b: Bake, p: Vector3, which: int) -> void:
	var c := Color(.105, .115, .120).lightened(r(0, .03))
	var q := Bake.new()
	q.stuff = Bake.GLAZE
	if which == 1:  # flat, folded back on both sides
		q.box(Vector3(.66, .03, 1.80), c, Vector3(0, .02, 0))
		q.box(Vector3(.50, .012, 1.50), Color(.09, .075, .07), Vector3(0, .042, 0))
		for k in [-1, 1]:
			for i in 5:
				q.ball(.17, c.lightened(.02), Vector3(k * r(.29, .34), .07, -.70 + i * .35), Vector3(.62, .42, 1.25), 7)
		q.stuff = Bake.RUBBER
		q.ball(.20, Color(.16, .012, .010), Vector3(.02, .05, -.40), Vector3(1, .05, 1.3), 9)
	else:
		var form := Bake.new()  # head, shoulders, hips, knees, feet: one smooth shape, then flattened
		form.stuff = Bake.GLAZE
		var points := [[-.92, .10], [-.78, .20], [-.60, .24], [-.42, .36], [-.05, .34], [.30, .29], [.58, .22], [.74, .25], [.88, .13]]
		for k in points.size() - 1:
			form.limb(Vector3(0, 0, points[k][0]), Vector3(0, 0, points[k + 1][0]), points[k][1], points[k + 1][1], c, 12)
		for k in points.size():
			form.ball(points[k][1], c, Vector3(0, 0, points[k][0]), Vector3(1, 1, .5), 12)
		q.merge(form, Transform3D(Basis.from_scale(Vector3(1, .66, 1)), Vector3(0, .19, 0)))
		q.box(Vector3(.74, .05, 1.86), c.darkened(.15), Vector3(0, .025, 0))
		q.stuff = Bake.STEEL
		for i in 10:
			var z := -.76 + i * .168
			q.box(Vector3(.018, .012, .172), RAIL.darkened(.45), Vector3(0, .440 - absf(z + .12) * .17, z), Vector3(7 if z > 0 else -7, 0, 0))
		q.stuff = Bake.CLOTH
		q.box(Vector3(.13, .008, .20), Color(.66, .62, .48), Vector3(.08, .375, .76), Vector3(14, r(-30, 30), -20))
		if which == 2:
			q.stuff = Bake.RUBBER
			var skin := Color(.36, .37, .31)
			q.limb(Vector3(-.26, .28, -.22), Vector3(-.50, .10, -.06), .052, .040, skin, 7)
			q.limb(Vector3(-.50, .10, -.06), Vector3(-.60, .045, .02), .046, .040, skin, 7)
			for k in 4:
				q.limb(Vector3(-.60, .045, .02) + Vector3(k * .014 - .02, 0, k * .022 - .02), Vector3(-.69, .020, .03 + k * .034), .015, .011, skin.darkened(.1), 5)
	b.merge(q, Transform3D(Basis(Vector3.UP, deg_to_rad(r(-5, 5))), p - Vector3(0, 0, .12)))


## a folding screen on wheels, stained
static func _ward_screen(b: Bake, p: Vector3) -> void:
	for i in 3:
		var turn: float = [14.0, -12.0, 13.0][i]
		var at := p + Vector3(-.64 + i * .64, 0, 0)
		var way := Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(.31, 0, 0)
		b.stuff = Bake.STEEL
		for k in [-1, 1]:
			b.limb(at + way * k + Vector3(0, .05, 0), at + way * k + Vector3(0, 1.62, 0), .018, .018, RAIL, 6)
		for y in [.28, 1.60]:
			b.limb(at - way + Vector3(0, y, 0), at + way + Vector3(0, y, 0), .014, .014, RAIL, 5)
		b.stuff = Bake.CLOTH
		b.box(Vector3(.58, 1.28, .015), Color(.40, .50, .47).darkened(r(0, .12)), at + Vector3(0, .94, 0), Vector3(0, turn, 0))
		if i == 1:
			b.ball(.16, Color(.22, .018, .014), at + Vector3(.05, .80, 0), Vector3(1, 1.5, .09), 9)
	b.stuff = -1


## Its canvas burnt off its hoops, its cab black, and what somebody painted on its side since
static func _army_truck(b: Bake, p: Vector3) -> void:
	var burnt := OLIVE.lerp(CHAR, .40).lightened(.03)
	b.stuff = Bake.STEEL
	b.box(Vector3(5.2, .16, .62), CHAR, p + Vector3(-.05, .58, 0))
	for x in [-2.0, -1.15, 1.75]:  # on its rims: the tyres are gone
		for z in [-.66, .66]:
			b.cyl(.30, .30, .20, Color(.16, .11, .08), p + Vector3(x, .30, z), Vector3(90, 0, 0), 12)
			b.cyl(.14, .14, .22, CHAR, p + Vector3(x, .30, z), Vector3(90, 0, 0), 8)
	b.stuff = Bake.PAINT  # the bed: its two sides are one board each
	b.box(Vector3(3.55, .08, 1.56), burnt.darkened(.3), p + Vector3(-.95, .80, 0))
	for z in [-.80, .80]:
		b.box(Vector3(3.60, .92, .07), OLIVE.lerp(CHAR, .10).lightened(.04), p + Vector3(-.95, 1.22, z))
		b.box(Vector3(3.64, .07, .10), burnt, p + Vector3(-.95, 1.69, z))
	for x in [-2.72, .82]:
		b.box(Vector3(.07, .92, 1.60), burnt, p + Vector3(x, 1.22, 0))
	b.stuff = Bake.STEEL
	for i in 5:  # its hoops, one of them down
		var x := -2.62 + i * .84
		var last := p + Vector3(x, 1.68, -.78)
		for q in [[2.25, -.74], [2.50, -.42], [2.56, 0.0], [2.50, .42], [2.25, .74], [1.68, .78]]:
			var next := p + Vector3(x + (q[0] - 1.68) * (.55 if i == 3 else 0.0), q[0] - (.22 if i == 3 else 0.0) * (q[0] - 1.68), q[1])
			b.limb(last, next, .026, .026, Color(.15, .10, .075), 5)
			last = next
	b.stuff = Bake.CLOTH
	for q in [[-2.2, 2.16, -.60, 20], [-1.35, 2.36, -.36, 38], [.45, 2.1, -.70, 14]]:  # rags of canvas
		b.box(Vector3(.70, .02, .46), CHAR.lightened(.03), p + Vector3(q[0], q[1], q[2]), Vector3(-q[3] - 30, 0, r(-8, 8)))
	b.stuff = Bake.PAINT  # the cab, its bonnet up
	b.box(Vector3(.92, .72, 1.46), burnt, p + Vector3(1.38, 1.02, 0))
	b.box(Vector3(.10, .62, 1.40), burnt.darkened(.2), p + Vector3(.98, 1.68, 0))
	b.box(Vector3(.90, .06, 1.42), burnt.darkened(.1), p + Vector3(1.36, 2.00, 0), Vector3(0, 0, -3))
	for z in [-.68, .68]:
		b.limb(p + Vector3(1.80, 1.36, z), p + Vector3(1.72, 1.98, z), .035, .035, burnt, 5)
		b.box(Vector3(1.00, .10, .30), burnt.darkened(.25), p + Vector3(1.86, .72, z))
		b.box(Vector3(.06, .20, .20), Color(.10, .10, .10), p + Vector3(2.62, .88, z * .82))
	b.box(Vector3(.80, .50, 1.10), burnt.darkened(.15), p + Vector3(2.20, .92, 0))
	b.box(Vector3(.76, .05, 1.12), burnt, p + Vector3(2.10, 1.42, 0), Vector3(0, 0, 38))
	b.box(Vector3(.50, .30, .70), Color(.13, .08, .055), p + Vector3(2.26, 1.20, 0))
	b.stuff = Bake.STEEL
	b.box(Vector3(.10, .18, 1.56), CHAR.lightened(.04), p + Vector3(2.70, .60, 0))
	for i in 5:
		b.box(Vector3(.04, .34, .07), CHAR.lightened(.05), p + Vector3(2.62, .92, -.36 + i * .18))
	_painted(b, p + Vector3(-1.02, 0, .843), "COLONY'S", 1.25, .37, .42, Color(.78, .76, .70))  # in a hurry
	_painted(b, p + Vector3(-.62, 0, .843), "DEAD", .80, .39, .46, Color(.78, .76, .70))
	b.stuff = -1


## by hand, on something that faces south. `low`: where the letters stand, `tall`, `step`: from one to the next
static func _painted(b: Bake, p: Vector3, text: String, low: float, tall: float, step: float, c: Color) -> void:
	var q := Bake.new()
	q.stuff = Bake.PAINT
	var x := -(text.length() - 1) * step / 2 - step * .4
	for letter in text:
		var from := Vector2(x, low + r(-.02, .02))
		for stroke: Array in FINGER.get(letter, []):
			for i in stroke.size() - 1:
				var a: Vector2 = stroke[i]
				var e: Vector2 = stroke[i + 1]
				_stroke(q, from + a * Vector2(step * .78, tall), from + e * Vector2(step * .78, tall), r(0, .004), .062, c.darkened(r(0, .08)))
		if FINGER.has(letter) and _rng.randf() < .5:  # it ran
			var at := from + Vector2(step * r(.1, .6), 0)
			_stroke(q, at, at - Vector2(0, r(.06, .20)), .002, .016, c.darkened(.05))
		x += step
	b.merge(q, Transform3D(Basis.IDENTITY, p))


static func _sandbags(b: Bake, p: Vector3) -> void:
	b.stuff = Bake.CLOTH
	for row in 3:
		var n := 5 - row
		for i in n:
			b.ball(1.0, Color(.36, .31, .21).darkened(r(0, .22)), p + Vector3((i - (n - 1) / 2.0) * .46 + r(-.03, .03), .11 + row * .185, r(-.04, .04)), Vector3(.265, .115, .19), 8)
	b.stuff = -1


## around the pad, one every 22 degrees: red until the pod is ready
static func pad_lights(go: bool) -> ArrayMesh:
	var b := Bake.new()
	var far := Extraction.RADIUS / 16.0 + .75
	for i in 16:
		var at := Vector3(cos((i + .5) * TAU / 16), 0, sin((i + .5) * TAU / 16)) * far
		b.stuff = Bake.STEEL
		b.cyl(.17, .21, .09, Color(.13, .135, .14), at + Vector3(0, .045, 0), Vector3.ZERO, 9)
		b.ball(.125, Color(.25, 1.0, .50) if go else Color(1.0, .12, .07), at + Vector3(0, .10, 0), Vector3(1, .8, 1), 8, true)
	return b.mesh()


## a box with a round top, tubes of light around it, records behind the glass
static func jukebox() -> ArrayMesh:
	var b := Bake.new()
	var wood := Color(.27, .10, .045)
	b.stuff = Bake.WOOD
	b.box(Vector3(1.04, 1.10, .56), wood, Vector3(0, .55, 0))
	b.cyl(.52, .52, .56, wood, Vector3(0, 1.10, 0), Vector3(90, 0, 0), 18)
	b.stuff = Bake.STEEL
	b.box(Vector3(1.10, .10, .62), Color(.55, .56, .58), Vector3(0, .05, 0))
	b.box(Vector3(.74, .36, .03), Color(.12, .10, .09), Vector3(0, .34, .285))  # its loudspeaker
	for i in 7:
		b.box(Vector3(.022, .36, .02), Color(.62, .54, .34), Vector3(-.30 + i * .10, .34, .305))
	b.box(Vector3(.78, .03, .10), Color(.60, .61, .63), Vector3(0, .80, .33))
	for i in 10:  # its buttons, on a slope
		b.box(Vector3(.05, .022, .035), Color(.78, .72, .58) if i % 5 else Color(.75, .12, .08), Vector3(-.315 + i * .07, .73, .315), Vector3(-30, 0, 0))
	b.stuff = Bake.GLAZE
	b.cyl(.37, .37, .02, Color(.035, .030, .040), Vector3(0, 1.12, .285), Vector3(90, 0, 0), 18)
	b.box(Vector3(.74, .26, .02), Color(.035, .030, .040), Vector3(0, .98, .285))
	b.cyl(.23, .23, .016, Color(.015, .015, .017), Vector3(.02, 1.12, .300), Vector3(90, 0, 0), 18)  # the record on
	b.cyl(.075, .075, .018, Color(.62, .14, .09), Vector3(.02, 1.12, .303), Vector3(90, 0, 0), 12)
	b.stuff = Bake.STEEL
	b.limb(Vector3(.30, 1.30, .31), Vector3(.12, 1.16, .32), .012, .010, Color(.66, .67, .70), 5)
	var tube := func(x: float, c: Color) -> void:  # up one side, round the top
		var last := Vector3(-x, .16, .29)
		for i in 13:
			var a := PI - i * PI / 12
			var next := Vector3(cos(a) * x, 1.10 + sin(a) * x, .29)
			b.limb(last, next, .026, .026, c, 6, true)
			last = next
		b.limb(last, Vector3(x, .16, .29), .026, .026, c, 6, true)
	tube.call(.465, Color(1.0, .36, .16))
	tube.call(.405, Color(.95, .74, .30))
	return b.mesh()


## a supermarket's till: its belt, what was left on it, the scanner, the register and the lane's number
static func _checkout(b: Bake, p: Vector3) -> void:
	var grey := Color(.52, .54, .55)
	b.stuff = Bake.PAINT
	b.box(Vector3(2.86, .74, .62), grey, p + Vector3(0, .37, 0))
	b.box(Vector3(2.90, .12, .66), Color(.52, .08, .06), p + Vector3(0, .62, 0))
	b.box(Vector3(2.90, .10, .66), Color(.12, .125, .13), p + Vector3(0, .05, 0))
	b.stuff = Bake.STEEL
	b.box(Vector3(2.92, .05, .70), RAIL, p + Vector3(0, .77, 0))
	b.stuff = Bake.RUBBER
	b.box(Vector3(1.55, .02, .48), Color(.045, .045, .05), p + Vector3(-.58, .802, 0))  # the belt
	for i in 9:
		b.box(Vector3(.012, .004, .48), Color(.09, .09, .095), p + Vector3(-1.28 + i * .175, .813, 0))
	b.stuff = Bake.STEEL
	b.box(Vector3(.05, .05, .50), Color(.62, .12, .08), p + Vector3(-.34, .835, 0))  # "next customer"
	for q in [[-1.12, Color(.60, .50, .18), .15, .20], [-.92, Color(.16, .30, .46), .11, .17], [-.70, Color(.50, .12, .09), .16, .11], [-.10, Color(.56, .54, .48), .14, .19]]:
		b.stuff = Bake.PAINT
		b.box(Vector3(q[2], q[3], .12), q[1], p + Vector3(q[0], .81 + q[3] / 2, r(-.12, .12)), Vector3(0, r(-35, 35), 0))
	b.stuff = Bake.GLAZE
	b.box(Vector3(.30, .012, .30), Color(.03, .035, .04), p + Vector3(.40, .80, .02))  # the scanner
	b.box(Vector3(.20, .014, .018), Color(1.0, .10, .06), p + Vector3(.40, .802, .02), Vector3.ZERO, true)
	b.stuff = Bake.PAINT
	b.box(Vector3(.42, .16, .40), Color(.14, .145, .15), p + Vector3(.98, .88, -.06))  # the register, its drawer open
	b.box(Vector3(.36, .06, .20), Color(.24, .25, .26), p + Vector3(.98, .85, .20))
	b.box(Vector3(.34, .26, .04), Color(.10, .105, .11), p + Vector3(.98, 1.16, -.10), Vector3(-12, 0, 0))
	b.stuff = Bake.GLAZE
	b.box(Vector3(.28, .20, .01), Color(.04, .07, .06), p + Vector3(.98, 1.165, -.076), Vector3(-12, 0, 0))
	b.stuff = Bake.STEEL
	b.limb(p + Vector3(1.34, .78, -.20), p + Vector3(1.34, 1.78, -.20), .025, .025, RAIL, 6)
	b.stuff = Bake.PAINT
	b.box(Vector3(.30, .30, .10), Color(.84, .82, .74), p + Vector3(1.34, 1.90, -.20))
	b.stuff = -1
	_digits(b, "3", p + Vector3(1.34, 1.90, -.145), .20, Color(.52, .08, .06))


## A long wooden bar, `w` tiles: its taps in the middle, and the glasses nobody will fill again
static func _pub_counter(b: Bake, p: Vector3, w: float) -> void:
	var wood := Color(.25, .11, .045)
	b.stuff = Bake.WOOD
	b.box(Vector3(w - .1, .92, .58), wood, p + Vector3(0, .46, 0))
	b.box(Vector3(w + .06, .08, .84), wood.lightened(.10), p + Vector3(0, .96, 0))
	b.box(Vector3(w - .02, .10, .64), wood.darkened(.35), p + Vector3(0, .05, 0))
	var n := roundi(w / .9)
	for i in n:  # its panels
		var x := -w / 2 + (i + .5) * w / n
		b.box(Vector3(w / n - .16, .56, .03), wood.lightened(.05), p + Vector3(x, .50, .295))
		b.box(Vector3(w / n - .30, .40, .02), wood.darkened(.12), p + Vector3(x, .50, .315))
	b.stuff = Bake.STEEL
	var brass := Color(.58, .42, .15)
	b.limb(p + Vector3(-w / 2 + .1, .20, .44), p + Vector3(w / 2 - .1, .20, .44), .028, .028, brass, 7)  # for the feet
	for i in 5:
		var x := -w / 2 + .3 + i * (w - .6) / 4
		b.limb(p + Vector3(x, .20, .44), p + Vector3(x, .20, .28), .020, .020, brass, 5)
	b.box(Vector3(1.0, .012, .26), Color(.34, .35, .36), p + Vector3(0, 1.006, .16))  # what drips from the taps
	b.cyl(.055, .070, .34, brass, p + Vector3(-.32, 1.17, -.06), Vector3.ZERO, 9)
	b.cyl(.055, .070, .34, brass, p + Vector3(.32, 1.17, -.06), Vector3.ZERO, 9)
	b.limb(p + Vector3(-.42, 1.34, -.06), p + Vector3(.42, 1.34, -.06), .060, .060, brass, 9)
	for i in 3:
		var at := p + Vector3(-.28 + i * .28, 1.34, -.06)
		b.limb(at, at + Vector3(0, -.10, .15), .020, .016, brass.lightened(.1), 6)
		b.stuff = Bake.PAINT
		b.limb(at + Vector3(0, .05, .02), at + Vector3(0, .27, .05), .020, .034, [Color(.50, .07, .05), Color(.10, .24, .13), Color(.70, .56, .18)][i], 7)
		b.stuff = Bake.STEEL
	for i in 17:
		var x := -w / 2 + .35 + i * (w - .7) / 16 + r(-.10, .10)
		if absf(x) < .62:
			continue
		_beer_glass(b, p + Vector3(x, 1.0, r(-.08, .28)), _rng.randf() < .22)
	b.stuff = Bake.CLOTH
	b.box(Vector3(.42, .012, .24), Color(.55, .52, .44), p + Vector3(-1.02, 1.008, -.18), Vector3(0, 18, 0))
	b.stuff = -1


## a mug with its handle, the foam dried on its sides
static func _beer_glass(b: Bake, at: Vector3, fallen: bool) -> void:
	var q := Bake.new()
	q.stuff = Bake.GLAZE
	var glass := Color(.50, .57, .57)
	q.cyl(.082, .074, .21, glass, Vector3(0, .105, 0), Vector3.ZERO, 10)
	q.cyl(.066, .066, .004, Color(.10, .10, .085), Vector3(0, .212, 0), Vector3.ZERO, 10)  # down to its bottom
	q.cyl(.085, .084, .030, Color(.72, .68, .56), Vector3(0, .165, 0), Vector3.ZERO, 10)
	for i in 5:
		var a := -PI / 2 + i * PI / 5
		q.limb(Vector3(.075 + cos(a) * .058, .11 + sin(a) * .065, 0), Vector3(.075 + cos(a + PI / 5) * .058, .11 + sin(a + PI / 5) * .065, 0), .014, .014, glass.lightened(.08), 5)
	var turn := Basis(Vector3.UP, r(0, TAU))
	b.merge(q, Transform3D(turn * Basis(Vector3.RIGHT, PI / 2), at + Vector3(0, .083, 0)) if fallen else Transform3D(turn, at))


## what the tyres left on the road: two pairs of tracks, wider apart the more the car slid sideways
static func _skid_marks(b: Bake, path: Array[Vector2]) -> void:
	b.stuff = Bake.CLOTH
	var curve := Curve2D.new()
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) * .25
		curve.add_point(path[i], -way, way)
	var long := curve.get_baked_length()
	var n := int(long / .12)
	for i in n:
		var k := float(i) / n
		var at := curve.sample_baked(k * long)
		var turned := smoothstep(.15, .95, k) * deg_to_rad(-74)  # how far round the car had gone
		var ahead := Vector2(-1, 0).rotated(turned)
		var next := curve.sample_baked(minf(k * long + .12, long)) - at
		for axle: float in [-.72, .72]:
			for side: float in [-.40, .40]:
				if _rng.randf() < .06 or (axle > 0.0 and k < .22):
					continue
				var q := at + ahead * axle + ahead.orthogonal() * side
				b.box(Vector3(.19, .003, lerpf(.13, .20, k) * r(.8, 1.1)), Color(.16, .125, .085).lerp(Color(.030, .027, .024), smoothstep(0.0, .45, k)).lightened(r(0, .02)), Vector3(q.x, .024 + (i % 5) * .0004, q.y), Vector3(0, rad_to_deg(-next.angle()) + r(-3, 3), 0))
	b.stuff = -1
