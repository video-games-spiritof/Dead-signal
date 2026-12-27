class_name Props3D
extends RefCounted
## Every piece of furniture and decor (World's Prop nodes), added to the area's big meshes.
## `p` is the middle of its solid part on the floor, `s` the size of that part in tiles.

const IRON := Color(.30, .33, .36)
const WOOD := Color(.36, .23, .13)
const BLOOD := Color(.36, .03, .03)
const FINISH: Array[Color] = [Color(.22, .34, .42), Color(.36, .23, .13), Color(.38, .22, .13)]  ## Prop.variant of lockers, drawers and desks: steel, wood, rust

const ASLEEP := {"arm_l": Vector3(78, 0, 4), "arm_r": Vector3(78, 0, -4), "head": Vector3(14, 0, 0)}  ## Models.figure: in the cryo pods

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
static func _mess_table(b: Bake, p: Vector3, w: float) -> void:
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
		"desk":
			var c: Color = FINISH[prop.variant]
			b.box(Vector3(1.7, .07, .72), c.lightened(.16), p + Vector3(0, .80, 0))
			b.box(Vector3(1.5, .5, .05), c.darkened(.3), p + Vector3(0, .5, -.26))
			_drawers(b, p + Vector3(-.55, 0, 0), .5, 3, .76, c)
			_drawers(b, p + Vector3(.55, 0, 0), .5, 2, .76, c)
			match _rng.randi() % 3:
				0:  # a dead screen
					b.box(Vector3(.46, .34, .06), Color(.10, .11, .13), p + Vector3(.1, 1.08, -.12), Vector3(-6, r(-15, 15), 0))
					b.box(Vector3(.18, .08, .16), Color(.10, .11, .13), p + Vector3(.1, .87, -.12))
				1:
					for i in 3:
						b.box(Vector3(.26, .012, .34), Color(.72, .70, .62), p + Vector3(r(-.6, .5), .845 + i * .012, r(-.1, .1)), Vector3(0, r(-50, 50), 0))
				2:  # a lamp
					b.cyl(.1, .12, .04, IRON, p + Vector3(-.5, .86, -.1), Vector3.ZERO, 8)
					b.limb(p + Vector3(-.5, .86, -.1), p + Vector3(-.32, 1.2, -.1), .02, .02, IRON, 5)
					b.cyl(.05, .13, .12, Color(.20, .42, .30), p + Vector3(-.28, 1.18, -.08), Vector3(0, 0, 25), 8)
		"table":
			var w := maxf(s.x, 1.3)
			var top := Color(.40, .42, .45)
			b.box(Vector3(w, .08, .85), top, p + Vector3(0, .72, 0))
			b.box(Vector3(w - .1, .05, .75), top.darkened(.4), p + Vector3(0, .66, 0))
			for x in [-w / 2 + .1, w / 2 - .1]:
				for z in [-.32, .32]:
					b.box(Vector3(.08, .68, .08), IRON.darkened(.3), p + Vector3(x, .34, z))
			for i in _rng.randi_range(1, 3):  # trays, cups, what's left of a meal
				var at := p + Vector3(r(-w / 2 + .25, w / 2 - .25), .77, r(-.25, .25))
				if _rng.randf() < .5:
					b.box(Vector3(.36, .03, .26), Color(.55, .50, .36), at, Vector3(0, r(-30, 30), 0))
				else:
					b.cyl(.06, .05, .13, Color(.70, .68, .62), at + Vector3(0, .05, 0), Vector3.ZERO, 6)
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
			b.box(Vector3(w, 1.75, .08), IRON.darkened(.4), p + Vector3(0, .88, -.26))
			for x in [-w / 2, w / 2]:
				b.box(Vector3(.06, 1.8, .6), IRON, p + Vector3(x, .9, 0))
			for i in 4:
				var y := .12 + i * .5
				b.box(Vector3(w, .05, .58), IRON, p + Vector3(0, y, 0))
				if i == 3:
					continue
				var x := -w / 2 + .16
				while x < w / 2 - .1:
					var c: Color = [Color(.25, .60, .45), Color(.70, .30, .22), Color(.75, .70, .45), Color(.35, .45, .70), Color(.75, .76, .78)][_rng.randi() % 5]
					var h := r(.16, .34)
					if _rng.randf() < .75:
						b.box(Vector3(.15, h, r(.2, .4)), c, p + Vector3(x, y + .03 + h / 2, 0))
					x += r(.18, .26)
		"pew":
			for x in [-s.x / 2 + .06, s.x / 2 - .06]:
				b.box(Vector3(.08, .8, .6), WOOD.darkened(.2), p + Vector3(x, .4, 0))
			b.box(Vector3(s.x, .08, .5), WOOD, p + Vector3(0, .42, .05))
			b.box(Vector3(s.x, .5, .07), WOOD, p + Vector3(0, .65, .28), Vector3(-6, 0, 0))
		"pillar":
			var k := s.x / 2 / .82
			b.cyl(.78 * k, .82 * k, 2.3, Color(.40, .41, .43), p + Vector3(0, 1.15, 0), Vector3.ZERO, 10)
			b.cyl(.98 * k, 1.02 * k, .28, Color(.30, .31, .34), p + Vector3(0, .14, 0), Vector3.ZERO, 10)
			b.cyl(1.0 * k, .9 * k, .22, Color(.46, .47, .49), p + Vector3(0, 2.32, 0), Vector3.ZERO, 10)
		"console":
			_console(b, p, s)
		"chair":
			var c := Color(.33, .20, .20)
			b.cyl(.05, .22, .3, IRON, p + Vector3(0, .15, 0))
			b.box(Vector3(.56, .13, .52), c, p + Vector3(0, .38, 0))
			b.box(Vector3(.52, .7, .13), c.lightened(.05), p + Vector3(0, .78, .25), Vector3(-8, 0, 0))
			for x in [-.3, .3]:
				b.box(Vector3(.07, .07, .4), IRON, p + Vector3(x, .58, .02))
		"crate":
			_at(b, p, func(q: Bake) -> void: Models.crate(q, 0.0))
		"tank":
			_tank(b, p, prop.variant == 1)
		"cryo_pod":
			b.cyl(.44, .5, .3, IRON, p + Vector3(0, .15, 0), Vector3.ZERO, 9)
			b.cyl(.36, .36, 1.35, Color(.26, .42, .50), p + Vector3(0, .95, 0), Vector3.ZERO, 9)
			b.box(Vector3(.36, 1.1, .1), Color(.40, .72, .85), p + Vector3(0, .98, .32), Vector3.ZERO, true)
			b.merge(Models.figure(["zombie_medic", "zombie", "patient"][_rng.randi() % 3], ASLEEP, Color(.55, .8, 1.0)), Transform3D(Basis.from_scale(Vector3(.72, .72, .4)), p + Vector3(0, .32, .36)))
			b.cyl(.3, .44, .2, IRON.lightened(.15), p + Vector3(0, 1.72, 0), Vector3.ZERO, 9)
		"optable":
			var w := maxf(s.x, 1.5)
			b.box(Vector3(w, .1, .75), Color(.60, .63, .66), p + Vector3(0, .74, 0))
			b.box(Vector3(w - .1, .07, .66), Color(.76, .77, .74), p + Vector3(0, .82, 0))
			b.box(Vector3(.6, .02, .5), BLOOD, p + Vector3(.05, .865, 0), Vector3(0, 12, 0))
			for x in [-w * .28, w * .3]:
				b.box(Vector3(.07, .03, .8), WOOD.darkened(.2), p + Vector3(x, .87, 0))
			for x in [-w / 2 + .12, w / 2 - .12]:
				b.box(Vector3(.08, .7, .5), IRON, p + Vector3(x, .35, 0))
		"tray":
			b.box(Vector3(.5, .04, .42), Color(.66, .69, .72), p + Vector3(0, .72, 0))
			b.limb(p, p + Vector3(0, .7, 0), .03, .03, IRON, 5)
			b.cyl(.2, .22, .05, IRON, p + Vector3(0, .03, 0))
			for i in 3:
				b.box(Vector3(.03, .02, .26), Color(.85, .88, .9), p + Vector3(-.14 + i * .13, .75, 0), Vector3(0, r(-14, 14), 0))
		"hbed":
			var sheet := Color(.72, .71, .64)
			b.box(Vector3(1.7, .09, .74), IRON, p + Vector3(0, .42, 0))
			b.box(Vector3(1.64, .16, .68), sheet, p + Vector3(0, .54, 0))
			b.box(Vector3(.34, .12, .5), sheet.lightened(.3), p + Vector3(-.62, .66, 0), Vector3(0, r(-10, 10), 0))
			for x in [-.2, .2, .55]:
				b.box(Vector3(.09, .03, .74), WOOD, p + Vector3(x, .635, 0))
			b.box(Vector3(.3, .02, .4), BLOOD, p + Vector3(.1, .627, .08), Vector3(0, 20, 0))
			for x in [-.86, .86]:
				b.box(Vector3(.05, .8 if x < 0 else .6, .74), IRON.lightened(.08), p + Vector3(x, .45, 0))
			for x in [-.7, .7]:
				for z in [-.3, .3]:
					b.cyl(.07, .07, .05, Color(.1, .1, .1), p + Vector3(x, .07, z), Vector3(90, 0, 0), 7)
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
			b.box(Vector3(w + .1, .14, .95), c.darkened(.25), p + Vector3(0, .07, 0))
			b.box(Vector3(w, .6, .82), c, p + Vector3(0, .42, 0))
			var open := _rng.randf() < .4
			b.box(Vector3(w + .08, .14, .92), c.lightened(.1), p + Vector3(0, .8, .16 if open else 0.0), Vector3(0, 9 if open else 0, 0))
			b.box(Vector3(w * .5, .05, .12), c.darkened(.2), p + Vector3(0, .89, .16 if open else 0.0))
			b.box(Vector3(.12, .05, .5), c.darkened(.2), p + Vector3(-w * .12, .89, .16 if open else 0.0))
			if open:
				b.box(Vector3(w - .2, .02, .2), Color(.02, .02, .02), p + Vector3(0, .73, -.36))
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
		"glass":
			for i in 7:
				b.prism(Vector3(r(.08, .2), .02, r(.08, .2)), Color(.45, .70, .66), p + Vector3(r(-.4, .4), .02, r(-.3, .3)), Vector3(r(-8, 8), r(0, 180), 0))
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
			_corpse(b, floor_b, p, prop.variant)
		"car":
			_car(b, p, [Color(.32, .10, .09), Color(.16, .24, .34), Color(.40, .39, .36), Color(.12, .13, .14), Color(.42, .34, .12)][prop.variant], false)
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
		"junk_car":
			_car(b, p, Color(.45, .22, .11), true)
		"car_stack":
			for i in 3:
				var c: Color = [Color(.23, .30, .42), Color(.44, .14, .11), Color(.50, .46, .20)][i]
				b.box(Vector3(1.85 - i * .12, .5, 1.0), c.darkened(r(0, .2)), p + Vector3(r(-.06, .06), .27 + i * .52, 0), Vector3(r(-2, 2), r(-5, 5), r(-3, 3)))
				b.box(Vector3(1.6, .1, 1.04), c.darkened(.5), p + Vector3(0, .3 + i * .52, 0), Vector3(0, r(-4, 4), 0))
				b.box(Vector3(.5, .16, .03), Color(.12, .15, .17), p + Vector3(r(-.4, .4), .42 + i * .52, .52))
				b.box(Vector3(.12, .09, .04), Color(.75, .72, .55), p + Vector3(.75, .3 + i * .52, .51))
		"tires":
			for q in [[-.3, 0, .05], [.3, 0, -.02], [0, 0, -.3], [0, 1, -.05], [-.28, 1, 0]]:
				var at := p + Vector3(q[0], .13 + q[1] * .25, q[2])
				b.cyl(.3, .3, .23, Color(.075, .075, .08), at, Vector3(r(-4, 4), 0, r(-4, 4)), 10)
				b.cyl(.15, .15, .235, Color(.03, .03, .03), at, Vector3.ZERO, 8)
		"scrap_heap":
			b.cyl(.15, .85, .55, Color(.27, .19, .13), p + Vector3(0, .27, 0), Vector3.ZERO, 8)
			for i in 9:
				var a := r(0, TAU)
				var d := r(.1, .6)
				b.box(Vector3(r(.1, .55), r(.04, .2), r(.1, .35)), [Color(.45, .25, .14), Color(.33, .36, .40), Color(.24, .32, .42), Color(.55, .47, .30)][i % 4],
					p + Vector3(cos(a) * d, .6 - d * .6, sin(a) * d * .7), Vector3(r(-50, 50), r(0, 180), r(-40, 40)))
			b.limb(p + Vector3(.2, .4, .1), p + Vector3(.5, .95, .2), .04, .04, IRON.lightened(.2), 6)
		"rust_drum":
			var c := Color(.42, .21, .10).darkened(r(0, .25))
			b.cyl(.34, .34, .95, c, p + Vector3(0, .48, 0), Vector3.ZERO, 10)
			for y in [.12, .48, .84]:
				b.cyl(.365, .365, .06, c.darkened(.3), p + Vector3(0, y, 0), Vector3.ZERO, 10)
			b.cyl(.3, .3, .02, Color(.05, .05, .04), p + Vector3(0, .96, 0), Vector3.ZERO, 10)
		"workbench":
			var w := maxf(s.x, 1.2)
			b.box(Vector3(w, .1, .8), WOOD.lightened(.12), p + Vector3(0, .78, 0))
			for x in [-w / 2 + .1, w / 2 - .1]:
				b.box(Vector3(.12, .75, .7), WOOD.darkened(.1), p + Vector3(x, .37, 0))
			b.box(Vector3(.4, .22, .26), Color(.55, .12, .10), p + Vector3(w * .22, .94, -.1), Vector3(0, r(-15, 15), 0))
			b.limb(p + Vector3(-w * .3, .86, .1), p + Vector3(-w * .05, .86, -.1), .03, .03, IRON.lightened(.3), 5)
			b.box(Vector3(.16, .16, .16), IRON, p + Vector3(-w * .33, .92, -.2))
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
	for dx in [-.4, .4]:
		b.box(Vector3(.07, .75, .07), IRON, p + Vector3(dx, .37, -h * f))
		b.box(Vector3(.07, .5, .07), IRON, p + Vector3(dx, .25, h * f))
	b.box(Vector3(.8, .3, .05), IRON, p + Vector3(0, .55, -h * f))
	b.box(Vector3(.84, .08, h * 2 - .1), IRON, p + Vector3(0, .28, 0))
	b.box(Vector3(.76, .16, h * 2 - .16), Color(.62, .62, .56), p + Vector3(0, .4, 0))
	b.box(Vector3(.8, .12, h * 1.25), Color(.33, .41, .30), p + Vector3(0, .46, h * .3 * f), Vector3(0, r(-3, 3), 0))
	b.box(Vector3(.56, .12, .32), Color(.8, .79, .72), p + Vector3(0, .52, -(h - .25) * f), Vector3(6 * f, r(-12, 12), 0))
	if _rng.randf() < .4:
		b.box(Vector3(.3, .02, .4), BLOOD, p + Vector3(.1, .525, .2 * f), Vector3(0, 30, 0))


## `n` drawers one above the other, one of them left ajar now and then
static func _drawers(b: Bake, p: Vector3, w: float, n: int, tall: float, c: Color) -> void:
	b.box(Vector3(w, tall, .52), c, p + Vector3(0, tall / 2, 0))
	b.box(Vector3(w + .04, .05, .56), c.lightened(.12), p + Vector3(0, tall, 0))
	var h := (tall - .1) / n
	var ajar := _rng.randi() % (n * 2)
	for i in n:
		var out := .14 if i == ajar else 0.0
		var y := .08 + h * (i + .5)
		b.box(Vector3(w - .1, h - .06, .03 + out), c.lightened(.07), p + Vector3(0, y, .27 + out / 2))
		b.box(Vector3(minf(.24, w * .4), .04, .04), Color(.70, .68, .60), p + Vector3(0, y + h * .12, .30 + out))


static func _locker(b: Bake, p: Vector3, c: Color) -> void:
	b.box(Vector3(.8, 1.7, .5), c, p + Vector3(0, .85, 0))
	b.box(Vector3(.03, 1.6, .02), Color(.1, .15, .2), p + Vector3(0, .85, .26))
	for dx in [-.2, .2]:
		for i in 3:
			b.box(Vector3(.22, .03, .02), Color(.1, .15, .2), p + Vector3(dx, 1.45 - i * .08, .26))


static func _console(b: Bake, p: Vector3, s: Vector2) -> void:
	var w := maxf(s.x, 1.1)
	var c := Color(.17, .21, .31)
	b.box(Vector3(w, .75, .55), c, p + Vector3(0, .37, 0))
	b.box(Vector3(w, .1, .6), c.lightened(.15), p + Vector3(0, .8, .02), Vector3(16, 0, 0))
	b.box(Vector3(w, .6, .12), c.darkened(.2), p + Vector3(0, 1.12, -.24), Vector3(-10, 0, 0))
	b.box(Vector3(w - .16, .42, .02), Color(.03, .10, .15), p + Vector3(0, 1.13, -.17), Vector3(-10, 0, 0), true)
	for i in int(w / .16):
		var lamp: Color = [Color(.12, .4, .45), Color(.45, .3, .1), Color(.15, .42, .2), Color(.05, .06, .09)][_rng.randi() % 4]
		b.box(Vector3(.06, .03, .06), lamp, p + Vector3(-w / 2 + .12 + i * .16, .88, .1), Vector3(16, 0, 0), lamp.b < .9 or lamp.r < .2)
	for i in 3:
		b.box(Vector3(r(.15, w * .6), .025, .02), Color(.18, .42, .52), p + Vector3(-.1, 1.02 + i * .1, -.155), Vector3(-10, 0, 0), true)


static func _tank(b: Bake, p: Vector3, broken: bool) -> void:
	b.cyl(.46, .5, .26, IRON, p + Vector3(0, .13, 0), Vector3.ZERO, 9)
	if broken:
		for i in 7:
			var a := TAU * i / 7
			b.prism(Vector3(.3, r(.2, .75), .03), Color(.38, .62, .58), p + Vector3(cos(a) * .38, .42, sin(a) * .38), Vector3(0, 90 - rad_to_deg(a), 0))
		b.cyl(.37, .37, .06, Color(.20, .55, .30), p + Vector3(0, .28, 0), Vector3.ZERO, 9)
	else:
		b.cyl(.39, .39, 1.3, Color(.12, .50, .27), p + Vector3(0, .9, 0), Vector3.ZERO, 10, true)
		b.merge(Models.figure("baby", {"up": -60}, Color(.25, .75, .45)), Transform3D(Basis.from_euler(Vector3(0, r(-.6, .6), r(-.4, .4))).scaled(Vector3(.75, .75, .5)), p + Vector3(0, .68, .42)))
		b.cyl(.41, .41, .05, IRON.lightened(.2), p + Vector3(0, .85, 0), Vector3.ZERO, 10)
		b.cyl(.44, .46, .24, IRON.lightened(.08), p + Vector3(0, 1.67, 0), Vector3.ZERO, 9)
	for x in [-.44, .44]:
		b.box(Vector3(.07, 1.8, .07), IRON.darkened(.2), p + Vector3(x, .9, -.12))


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


static func _car(b: Bake, p: Vector3, c: Color, blocks: bool) -> void:
	c = c.lerp(Color(.35, .32, .28), r(0, .4))
	var f := 1.0 if _rng.randf() < .5 else -1.0
	b.box(Vector3(2.5, .42, 1.0), c, p + Vector3(0, .55, 0))
	b.box(Vector3(1.25, .4, .88), c.darkened(.08), p + Vector3(-.12 * f, .94, 0))
	b.box(Vector3(1.1, .28, .92), Color(.05, .06, .07), p + Vector3(-.12 * f, .95, 0))
	b.box(Vector3(.05, .42, .93), c.darkened(.1), p + Vector3(-.12 * f, .95, 0))
	for q in [[-.5, .3, .5], [.7, .62, .51], [.2, .4, .505]]:
		b.box(Vector3(.4, .16, .02), c.darkened(.45), p + Vector3(q[0], q[1] + .15, q[2]), Vector3(0, 0, r(-12, 12)))
	b.box(Vector3(.05, .12, .2), Color(.8, .78, .6), p + Vector3(1.26 * f, .6, .3))
	for x in [-.82, .82]:
		for z in [-.42, .42]:
			if blocks:
				b.box(Vector3(.3, .34, .22), Color(.38, .36, .33), p + Vector3(x, .17, z))
			b.cyl(.2, .2, .1, Color(.06, .06, .06), p + Vector3(x, .42, z * 1.12), Vector3(90, 0, 0), 8)


## who died there: Prop.variant
const DEAD := [["zombie", "zombie_big", "zombie_medic"], ["zombie_medic"], ["patient", "patient", "zombie_medic"], ["skeleton", "zombie_big"]]


static func _corpse(b: Bake, floor_b: Bake, p: Vector3, who: int) -> void:
	var kinds: Array = DEAD[who]
	var id: String = kinds[_rng.randi() % kinds.size()]
	for i in 3 if id != "skeleton" else 0:  # what he lost
		var k := .55 - i * .14
		floor_b.cyl(k, k, .004, BLOOD.darkened(.25 + i * .12), p + Vector3(r(-.3, .3), .008 + i * .004, r(-.2, .2)), Vector3(0, r(0, 360), 0), 9)
	var f := Models.figure(id, Models.LYING[_rng.randi() % Models.LYING.size()], Color(.8, .78, .78))
	b.merge(f, Transform3D(Basis(Vector3.UP, r(0, TAU)), p + Vector3(0, -.02, 0)))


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
static func rails(b: Bake, p: Vector3, len: float, rng: RandomNumberGenerator) -> void:
	b.quad(p.x, p.z - .5, p.x + len, p.z + .56, -.03, Color(.075, .07, .07))
	for i in int(len * 2.0):
		var x := p.x + .25 + i * .5
		b.box(Vector3(.2, .06, .98), Color(.20, .145, .10).darkened(rng.randf() * .3), Vector3(x, .0, p.z))
		b.box(Vector3(.12, .05, .1), Color(.17, .165, .16), Vector3(x + rng.randf_range(.15, .35), -.01, p.z + rng.randf_range(-.45, .45)), Vector3(0, rng.randf() * 90, 0))
	for z in [-.31, .31]:
		b.box(Vector3(len, .05, .13), Color(.17, .15, .14), Vector3(p.x + len / 2.0, .045, p.z + z))
		b.box(Vector3(len, .06, .06), Color(.52, .54, .58), Vector3(p.x + len / 2.0, .10, p.z + z))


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


## the Asylum's drug dispenser: a glass front with its shelves of bottles, a lit cross, a tray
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
	return b.mesh()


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


static func dispenser() -> ArrayMesh:
	var b := Bake.new()
	var shell := Color(.62, .68, .68)
	var glow := Color(.30, .95, .62)
	b.box(Vector3(1.4, .3, .7), shell.darkened(.55), Vector3(0, .15, 0))
	b.box(Vector3(1.36, 2.0, .62), shell, Vector3(0, 1.3, -.03))
	b.box(Vector3(1.46, .12, .72), shell.darkened(.35), Vector3(0, 2.34, -.01))
	b.box(Vector3(.86, 1.2, .04), Color(.03, .05, .05), Vector3(-.17, 1.55, .29))
	for i in 3:
		var y := 1.08 + i * .38
		b.box(Vector3(.84, .03, .10), shell.darkened(.2), Vector3(-.17, y - .1, .33))
		for k in 4:
			var c: Color = [Color(.85, .30, .22), Color(.90, .88, .80), Color(.25, .55, .85), Color(.85, .62, .18)][(i + k) % 4]
			b.cyl(.06, .06, .18, c, Vector3(-.47 + k * .2, y, .35), Vector3.ZERO, 7)
			b.cyl(.035, .035, .06, Color(.92, .92, .9), Vector3(-.47 + k * .2, y + .12, .35), Vector3.ZERO, 6)
	for q in [[Vector3(.3, .09, .04), 0.0], [Vector3(.09, .3, .04), 0.0]]:
		b.box(q[0], glow, Vector3(.46, 1.92, .30), Vector3.ZERO, true)
	b.box(Vector3(.24, .16, .04), glow.darkened(.2), Vector3(.46, 1.54, .30), Vector3.ZERO, true)
	for i in 6:
		b.box(Vector3(.06, .05, .03), Color(.9, .92, .9), Vector3(.38 + (i % 3) * .08, 1.36 - (i / 3) * .08, .30))
	b.box(Vector3(.9, .26, .06), Color(.03, .04, .04), Vector3(-.12, .62, .29))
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
