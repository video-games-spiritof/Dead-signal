class_name Models
extends RefCounted
## Every character and monster, in parts hung on their joints ("head", "arm_r", "leg_l"...) so Actor can
## pose them. They all face +Z. Each part's mesh is built once and shared.
## Arms are drawn hanging down: -1.57 (x) holds one straight ahead, -2.8 above the head.

static var _parts: Dictionary = {}  ## "kind/part" -> ArrayMesh

const BONE := Color(.88, .85, .70)
const BLOOD := Color(.50, .04, .04)
const BLACK := Color(.03, .03, .04)
const STEEL := Color(.58, .58, .60)

## how each kind moves: "walk" (two legs), "run" (four or more), "float", "ride" (a horse), "still".
## size: scale; aim: it faces whoever it fights rather than where it goes
const KINDS := {
	"zombie": {"move": "walk"}, "prisoner": {"move": "walk", "size": 1.35}, "robot": {"move": "walk", "aim": true},
	"boss": {"move": "walk", "aim": true}, "foreman": {"move": "walk", "aim": true}, "patient": {"move": "walk"},
	"screamer": {"move": "walk", "aim": true}, "doctor": {"move": "walk", "aim": true, "size": 1.3},
	"skeleton": {"move": "walk", "aim": true}, "skeleton_mage": {"move": "float", "aim": true},
	"lich": {"move": "float", "aim": true, "size": 1.35}, "wraith": {"move": "float"}, "banshee": {"move": "float", "aim": true},
	"death": {"move": "float", "size": 1.25}, "dog": {"move": "run"}, "mutant": {"move": "run", "size": 1.3}, "wolf": {"move": "run"},
	"pup": {"move": "run", "size": .7}, "rogue_wolf": {"move": "run"}, "baby": {"move": "run"}, "spitter": {"move": "run", "aim": true},
	"mimic": {"move": "run"}, "queen": {"move": "run", "aim": true}, "spider": {"move": "run"}, "drone": {"move": "still", "aim": true},
	"conquest": {"move": "ride", "aim": true}, "war": {"move": "ride", "aim": true}, "famine": {"move": "ride", "aim": true},
	"pale_rider": {"move": "ride", "aim": true}, "rogue_turret": {"move": "still"}, "rogue_mine": {"move": "still"},
}
## what a kind is drawn as, when it isn't its own model
const SAME := {"banshee_boss": "banshee", "prisoner_boss": "prisoner", "fury_baby": "baby", "mech_spider": "spider", "alpha": "wolf"}
const SIZES := {"banshee_boss": 1.5, "prisoner_boss": 1.6, "purple_boss": 1.45, "purple_clone": 1.0, "green_boss": 1.25, "white_boss": 1.25, "alpha": 1.55}

## kind -> pose (the number in Pose.frame) -> part -> how it's turned (radians) from rest.
## "rest" is added all the time.
const POSES := {
	"zombie": {"rest": {"arm_l": Vector3(-1.0, 0, -.1), "arm_r": Vector3(-.75, 0, .1), "top": Vector3(.2, 0, 0)}, 4: {"arm_r": Vector3(-1.9, 0, 0), "top": Vector3(-.25, 0, 0)}},
	"prisoner": {"rest": {"arm_r": Vector3(-.35, 0, .12), "arm_l": Vector3(-.1, 0, -.12)}, 4: {"arm_r": Vector3(-2.4, 0, .1), "top": Vector3(-.2, .5, 0)},
		5: {"arm_r": Vector3(-.8, 0, -.5), "top": Vector3(.45, -.6, 0)}},
	"robot": {"rest": {"arm_r": Vector3(-.4, 0, 0)}, 4: {"arm_r": Vector3(-1.17, 0, 0)}, 5: {"arm_r": Vector3(-1.3, 0, 0), "top": Vector3(-.1, 0, 0)}},
	"boss": {"rest": {"arm_l": Vector3(-.2, 0, -.35), "arm_r": Vector3(-.2, 0, .35)}, 4: {"arm_l": Vector3(.3, 0, -.4), "arm_r": Vector3(.3, 0, .4), "top": Vector3(-.12, 0, 0)},
		5: {"arm_l": Vector3(-2.2, 0, -.3), "arm_r": Vector3(-2.2, 0, .3)}},
	"foreman": {"rest": {"arm_r": Vector3(-1.2, 0, 0), "arm_l": Vector3(-.25, 0, -.1)}, 4: {"arm_r": Vector3(-.37, 0, 0), "top": Vector3(-.06, 0, 0)},
		5: {"leg_r": Vector3(-1.0, 0, 0), "top": Vector3(-.15, 0, -.12), "arm_l": Vector3(-.8, 0, -.4)}},
	"patient": {4: {"top": Vector3(.25, 0, 0)}, 5: {"top": Vector3(1.15, 0, 0), "head": Vector3(-.5, 0, 0)}, 6: {"top": Vector3(-.2, 0, .18), "head": Vector3(0, 0, .35)}},
	"screamer": {"rest": {"arm_l": Vector3(0, 0, -.7), "arm_r": Vector3(0, 0, .7)}, 4: {"arm_l": Vector3(-.4, 0, -1.7), "arm_r": Vector3(-.4, 0, 1.7), "head": Vector3(-.4, 0, 0)}},
	"doctor": {"rest": {"arm_r": Vector3(-1.0, 0, 0), "arm_l": Vector3(-.15, 0, -.1)}, 4: {"arm_l": Vector3(-1.45, 0, .1)}, 5: {"arm_r": Vector3(-1.7, 0, 0), "top": Vector3(-.15, 0, 0)}},
	"skeleton": {"rest": {"arm_l": Vector3(-.5, 0, -.1), "arm_r": Vector3(-.2, 0, .1)}, 4: {"arm_l": Vector3(-1.05, 0, .1), "arm_r": Vector3(-1.3, 0, .3), "top": Vector3(0, .35, 0)},
		5: {"arm_l": Vector3(-1.05, 0, .1), "arm_r": Vector3(-.9, 0, .9)}},
	"skeleton_mage": {"rest": {"arm_r": Vector3(-1.1, 0, .1), "arm_l": Vector3(-.4, 0, 0)}, 4: {"arm_r": Vector3(-.9, 0, 0), "arm_l": Vector3(-1.1, 0, 0)}},
	"lich": {"rest": {"arm_r": Vector3(-1.1, 0, .2), "arm_l": Vector3(-.4, 0, -.1)}, 4: {"arm_r": Vector3(-.7, 0, 0), "arm_l": Vector3(-1.7, 0, -.4), "top": Vector3(-.12, 0, 0)}},
	"wraith": {"rest": {"arm_l": Vector3(-.9, 0, -.2), "arm_r": Vector3(-.9, 0, .2)}, 4: {"arm_l": Vector3(-.8, 0, .2), "arm_r": Vector3(-.8, 0, -.2), "top": Vector3(.3, 0, 0)}},
	"banshee": {"rest": {"arm_l": Vector3(0, 0, -1.2), "arm_r": Vector3(0, 0, 1.2)}, 4: {"arm_l": Vector3(-.5, 0, -1.2), "arm_r": Vector3(-.5, 0, 1.2), "head": Vector3(-.45, 0, 0)}},
	"death": {"rest": {"arm_r": Vector3(-1.0, 0, .25), "arm_l": Vector3(-.7, 0, 0)}, 4: {"arm_r": Vector3(-1.6, 0, .1), "arm_l": Vector3(-1.4, 0, 0), "top": Vector3(-.2, .4, 0)},
		5: {"arm_r": Vector3(.2, 0, -.8), "top": Vector3(.35, -.7, 0)}, 6: {"top": Vector3(.8, 0, 0), "arm_r": Vector3(.6, 0, 0), "head": Vector3(.4, 0, 0)}},
	"spitter": {4: {"head": Vector3(-.6, 0, 0), "top": Vector3(-.25, 0, 0)}},
	"queen": {4: {"head": Vector3(-.5, 0, 0)}, 5: {"top": Vector3(-.4, 0, 0), "head": Vector3(-.2, 0, 0)}},
	"mimic": {1: {"lid": Vector3(-.7, 0, 0)}, 6: {"lid": Vector3(-1.1, 0, 0), "top": Vector3(-.3, 0, 0)}},
	"drone": {4: {"top": Vector3(.25, 0, 0)}},
	"conquest": {"rest": {"arm_l": Vector3(-.8, 0, 0), "arm_r": Vector3(-.6, 0, 0)}, 4: {"arm_l": Vector3(-.75, 0, 0), "arm_r": Vector3(-.95, 0, .4), "man": Vector3(0, .25, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
	"war": {"rest": {"arm_r": Vector3(-.7, 0, .15), "arm_l": Vector3(-.8, 0, 0)}, 4: {"arm_r": Vector3(-1.9, 0, .2), "man": Vector3(-.15, .4, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
	"famine": {"rest": {"arm_r": Vector3(-1.1, 0, .1), "arm_l": Vector3(-.8, 0, 0)}, 4: {"arm_r": Vector3(-1.2, 0, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
	"pale_rider": {"rest": {"arm_r": Vector3(-.9, 0, .2), "arm_l": Vector3(-.8, 0, 0)}, 4: {"arm_r": Vector3(-1.5, 0, .3), "man": Vector3(-.1, .5, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
}

const HEROES := {
	"red": {"main": Color(.50, .36, .23), "suit": Color(.36, .27, .19), "dark": Color(.20, .15, .12), "badge": Color(.85, .34, .12), "eye": Color(.25, .95, 1)},
	"green": {"main": Color(.20, .42, .20), "suit": Color(.17, .30, .17), "dark": Color(.09, .15, .10), "badge": Color(.80, .62, .15), "eye": Color(1, .80, .20)},
	"white": {"main": Color(.80, .79, .84), "suit": Color(.60, .59, .67), "dark": Color(.30, .28, .38), "badge": Color(.55, .30, .80), "eye": Color(.70, .50, 1)},
	"purple": {"main": Color(.36, .15, .50), "suit": Color(.25, .11, .36), "dark": Color(.12, .06, .18), "badge": Color(.85, .40, 1), "eye": Color(1, .45, .95)},
}


## one part: `draw` fills a Bake the first time
static func _part(root: Node3D, id: String, name: String, joint: Vector3, draw: Callable) -> MeshInstance3D:
	var key := id + "/" + name
	if not _parts.has(key):
		var b := Bake.new()
		draw.call(b)
		_parts[key] = b.mesh()
	var n := MeshInstance3D.new()
	n.name = name
	n.mesh = _parts[key]
	n.position = joint
	root.add_child(n)
	return n


static func _pivot(root: Node3D, name: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = at
	root.add_child(n)
	return n


static func model_of(kind: String) -> String:
	return SAME.get(kind, kind)


static func make(kind: String) -> Node3D:
	var id := model_of(kind)
	var r: Node3D
	match id:
		"dog", "mutant":
			r = dog(id == "mutant")
		"wolf", "pup", "rogue_wolf":
			r = wolf(id == "rogue_wolf")
		"conquest", "war", "famine", "pale_rider":
			r = rider(id)
		"boss":
			r = meatbag()
		"death":
			r = death()
		"rogue_turret":
			r = turret(true)
		"rogue_mine":
			r = mine(true)
		_:
			var maker := Callable(Models, id)
			r = maker.call() if KINDS.has(id) else zombie()
	r.scale = Vector3.ONE * float(SIZES.get(kind, (KINDS.get(id, {}) as Dictionary).get("size", 1.0)))
	return r


static func _legs(r: Node3D, id: String, y: float, dx: float, thick: float, cloth: Color, boot: Color) -> Node3D:
	var hips := _pivot(r, "hips", Vector3(0, y, 0))
	for side in [-1, 1]:
		_part(hips, id, "leg_l" if side < 0 else "leg_r", Vector3(dx * side, 0, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -y + .12, 0), thick, thick * .82, cloth)
			b.box(Vector3(thick * 1.7, .14, thick * 2.7), boot, Vector3(0, -y + .07, thick * .5)))
	return hips


# ------------------------------------------------------------------ the players
## "gun" is the pivot of what he holds; each arm is three pieces stretched from joint to joint (Hero3D)
static func hero(who: String) -> Node3D:
	var r := Node3D.new()
	var pal: Dictionary = HEROES[who]
	var main: Color = pal["main"]
	var dark: Color = pal["dark"]
	var suit: Color = pal["suit"]
	var id := "hero_" + who
	var hips := _pivot(r, "hips", Vector3(0, .52, 0))
	for side in [-1, 1]:
		_part(hips, id, "leg_l" if side < 0 else "leg_r", Vector3(.15 * side, 0, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.36, 0), .13, .12, suit)
			b.box(Vector3(.21, .16, .34), STEEL, Vector3(0, -.44, .05)))
	var top := _pivot(r, "top", Vector3(0, .52, 0))
	_part(top, id, "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.30, .24, .5, suit, Vector3(0, .20, 0), Vector3.ZERO, 8)
		b.box(Vector3(.34, .22, .1), main, Vector3(0, .28, .24))
		b.box(Vector3(.16, .09, .04), pal["badge"], Vector3(0, .28, .30))
		b.cyl(.27, .28, .09, dark, Vector3.ZERO, Vector3.ZERO, 8)
		b.box(Vector3(.3, .36, .16), dark, Vector3(0, .24, -.27))
		for x in [-.33, .33]:
			b.ball(.15, main, Vector3(x, .40, 0), Vector3(1, .8, 1), 7))
	_part(top, "hero", "rig", Vector3(0, .24, -.36), func(b: Bake) -> void:  # recoloured by health
		for i in 5:
			b.box(Vector3(.1, .05, .03), Color.WHITE, Vector3(0, -.15 + i * .075, 0), Vector3.ZERO, true))
	_part(top, id, "head", Vector3(0, .50, 0), func(b: Bake) -> void:
		b.ball(.44, main, Vector3(0, .32, 0), Vector3(1.05, .98, 1), 10)
		b.box(Vector3(.58, .26, .2), BLACK, Vector3(0, .29, .34))
		for x in [-.13, .13]:
			b.box(Vector3(.13, .09, .03), pal["eye"], Vector3(x, .31, .45), Vector3.ZERO, true)
		b.box(Vector3(.09, .1, .5), dark, Vector3(0, .72, -.02))
		b.box(Vector3(.95, .16, .16), dark, Vector3(0, .28, -.02)))
	for side in ["l", "r"]:
		_part(top, id, "upper_" + side, Vector3.ZERO, func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, 0, 1), .115, .095, suit))
		_part(top, id, "fore_" + side, Vector3.ZERO, func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, 0, 1), .10, .08, main.darkened(.15)))
		_part(top, id, "hand_" + side, Vector3.ZERO, func(b: Bake) -> void:
			b.ball(.095, STEEL, Vector3.ZERO, Vector3(1, .9, 1.15), 6))
	_pivot(top, "gun", Vector3(.06, .26, .30))  # held in front of the chest
	return r


## a tool, by its "icon" in Game's tables. It points at +Z from the hand
static func tool(icon: int) -> Dictionary:
	# [name, where, left hand, right hand]
	match icon:
		0:
			return {"id": "pistol", "at": Vector3(0, .06, .32), "l": Vector3(.05, -.07, .19), "r": Vector3(-.04, -.05, .15), "tip": .55}
		1:
			return {"id": "shotgun", "at": Vector3(0, .02, .34), "l": Vector3(.02, -.06, .58), "r": Vector3(-.01, -.04, .02), "tip": .9}
		2:
			return {"id": "grapple", "at": Vector3(0, .02, .30), "l": Vector3(.03, -.06, .46), "r": Vector3(-.01, -.05, .05), "tip": .75}
		3:
			return {"id": "grenade", "at": Vector3(0, 0, .22), "l": Vector3(.08, .10, .22), "r": Vector3(-.07, -.04, .20), "tip": .3}
		4:
			return {"id": "chainsaw", "at": Vector3(0, -.02, .25), "l": Vector3(.04, .10, .34), "r": Vector3(-.02, .02, .02), "tip": 1.3}
		5:
			return {"id": "syringe", "at": Vector3(0, .02, .26), "l": Vector3(.12, -.04, .22), "r": Vector3(-.05, 0, .16), "tip": .4}
		6:
			return {"id": "shocker", "at": Vector3(0, .02, .28), "l": Vector3(.07, -.04, .30), "r": Vector3(-.04, -.04, .10), "tip": .6}
		7:
			return {"id": "vacuum", "at": Vector3(0, .02, .32), "l": Vector3(.05, -.07, .42), "r": Vector3(-.02, -.06, .06), "tip": .8}
		10:
			return {"id": "net", "at": Vector3(0, .02, .30), "l": Vector3(.12, 0, .28), "r": Vector3(-.12, 0, .26), "tip": .4}
		18:
			return {"id": "eagle", "at": Vector3(0, .04, .42), "l": Vector3(.02, -.04, .60), "r": Vector3(-.01, -.03, .02), "tip": 1.35}
		20:
			return {"id": "machinegun", "at": Vector3(0, .02, .36), "l": Vector3(.03, -.05, .46), "r": Vector3(-.02, -.10, .02), "tip": .95}
		15:
			return {"id": "saber", "at": Vector3(0, .02, .16), "l": Vector3(.02, 0, .02), "r": Vector3(-.02, 0, .16), "tip": 1.2}
	return {"id": "none", "at": Vector3.ZERO, "l": Vector3(.22, -.10, .22), "r": Vector3(-.26, -.10, .22), "tip": .3}  # bare hands


static func tool_mesh(root: Node3D, t: Dictionary) -> void:
	var dark := Color(.14, .14, .17)
	var gray := Color(.32, .34, .38)
	var wood := Color(.42, .26, .14)
	var draw := func(b: Bake) -> void:
		match str(t["id"]):
			"pistol":
				b.box(Vector3(.075, .12, .42), gray, Vector3.ZERO)
				b.box(Vector3(.065, .17, .09), dark, Vector3(0, -.11, -.14))
				b.box(Vector3(.05, .05, .2), dark, Vector3(0, -.09, .08))
			"shotgun":
				b.box(Vector3(.07, .09, .85), gray, Vector3(0, .04, .10))
				b.box(Vector3(.095, .09, .28), wood, Vector3(0, -.04, .22))
				b.box(Vector3(.075, .14, .36), wood, Vector3(0, -.04, -.40))
			"machinegun":
				b.box(Vector3(.10, .15, .52), gray, Vector3(0, .02, -.02))
				b.cyl(.045, .045, .46, dark, Vector3(0, .04, .44), Vector3(90, 0, 0), 7)
				b.cyl(.06, .06, .12, gray, Vector3(0, .04, .64), Vector3(90, 0, 0), 7)
				b.cyl(.13, .13, .11, dark, Vector3(0, -.13, .10), Vector3(0, 0, 90), 9)
				b.box(Vector3(.065, .17, .09), dark, Vector3(0, -.12, -.16))
				b.box(Vector3(.05, .05, .22), dark, Vector3(0, .13, -.02))
				b.box(Vector3(.07, .13, .28), dark, Vector3(0, -.02, -.40))
			"eagle":
				b.box(Vector3(.07, .10, .7), gray, Vector3(0, 0, -.1))
				b.cyl(.03, .03, .8, dark, Vector3(0, .02, .55), Vector3(90, 0, 0), 6)
				b.box(Vector3(.09, .1, .14), dark, Vector3(0, .02, .95))
				b.cyl(.05, .05, .32, dark, Vector3(0, .13, -.05), Vector3(90, 0, 0), 7)
				b.ball(.04, Color(1, .25, .2), Vector3(0, .13, .12), Vector3(1, 1, .3), 6, true)
				b.box(Vector3(.07, .16, .34), wood, Vector3(0, -.05, -.5))
			"grapple":
				b.box(Vector3(.1, .12, .5), gray, Vector3.ZERO)
				b.cyl(.11, .11, .1, dark, Vector3(0, -.02, -.12), Vector3(0, 0, 90), 8)
				b.limb(Vector3(0, 0, .2), Vector3(0, 0, .42), .03, .03, STEEL)
				for a in 3:
					var d := Vector3(cos(TAU * a / 3), sin(TAU * a / 3), 0)
					b.limb(Vector3(0, 0, .42), d * .13 + Vector3(0, 0, .52), .025, .02, STEEL, 4)
					b.limb(d * .13 + Vector3(0, 0, .52), d * .1 + Vector3(0, 0, .40), .02, .005, STEEL, 4)
			"grenade":
				b.ball(.12, Color(.30, .36, .20), Vector3.ZERO, Vector3(1, 1.2, 1), 6)
				b.box(Vector3(.05, .08, .05), STEEL, Vector3(0, .15, 0))
			"chainsaw":
				b.box(Vector3(.22, .22, .38), Color(.75, .20, .10), Vector3.ZERO)
				b.box(Vector3(.12, .1, .2), dark, Vector3(0, -.02, -.22))
				b.hoop(.12, .022, dark, Vector3(0, .13, .08), Vector2.ONE, 8)
				b.box(Vector3(.045, .15, .95), STEEL, Vector3(0, 0, .62))
				b.cyl(.075, .075, .045, STEEL, Vector3(0, 0, 1.09), Vector3(0, 0, 90), 8)
				for i in 9:
					for y in [-.09, .09]:
						b.box(Vector3(.03, .04, .05), dark, Vector3(0, y, .22 + i * .1))
			"syringe":
				b.cyl(.06, .06, .28, Color(.30, .95, .45), Vector3.ZERO, Vector3(90, 0, 0), 7, true)
				b.cyl(.075, .075, .05, STEEL, Vector3(0, 0, .15), Vector3(90, 0, 0), 7)
				b.cyl(.075, .075, .05, STEEL, Vector3(0, 0, -.15), Vector3(90, 0, 0), 7)
				b.limb(Vector3(0, 0, .17), Vector3(0, 0, .36), .015, .005, STEEL, 4)
			"shocker":
				b.box(Vector3(.14, .14, .34), Color(.25, .35, .20), Vector3.ZERO)
				b.ball(.09, Color(1, .90, .45), Vector3(0, 0, .26), Vector3.ONE, 7, true)
				for x in [-.07, .07]:
					b.limb(Vector3(x, 0, .15), Vector3(x * 1.6, 0, .34), .02, .015, STEEL, 4)
			"vacuum":
				b.box(Vector3(.14, .16, .4), gray, Vector3(0, 0, -.05))
				b.cyl(.17, .08, .26, dark, Vector3(0, 0, .28), Vector3(90, 0, 0), 8)
				b.cyl(.13, .13, .02, Color(.45, .80, 1), Vector3(0, 0, .40), Vector3(90, 0, 0), 8, true)
				b.cyl(.09, .09, .3, Color(.30, .45, .60), Vector3(0, .13, -.08), Vector3(90, 0, 0), 7)
			"net":
				b.ball(.14, Color(.75, .70, .50), Vector3.ZERO, Vector3(1, .8, 1), 6)
			"saber":
				b.limb(Vector3(0, 0, -.12), Vector3(0, 0, .12), .03, .03, Color(.20, .08, .28))
				b.box(Vector3(.12, .12, .03), Color(.80, .62, .20), Vector3(0, 0, .13))
				b.box(Vector3(.02, .07, .95), Color(.90, .92, 1), Vector3(0, .01, .62), Vector3(-2, 0, 0))
				b.box(Vector3(.024, .02, .95), Color(.85, .55, 1), Vector3(0, .05, .62), Vector3(-2, 0, 0), true)
	_part(root, "tool", t["id"], t["at"], draw)


# ------------------------------------------------------------------ White's creations
static func wolf(rogue: bool) -> Node3D:
	var r := Node3D.new()
	var id := "rogue_wolf" if rogue else "wolf"
	var hull := Color(.42, .30, .34) if rogue else Color(.38, .42, .50)
	var dark := hull.darkened(.5)
	var eye := Color(1, .25, .2) if rogue else Color(.35, .95, 1)
	var top := _pivot(r, "top", Vector3(0, .6, 0))
	_part(top, id, "body", Vector3.ZERO, func(b: Bake) -> void:
		b.box(Vector3(.36, .34, .5), hull, Vector3(0, .02, .22))
		b.box(Vector3(.28, .26, .5), hull.darkened(.15), Vector3(0, .02, -.24))
		b.box(Vector3(.12, .06, .8), dark, Vector3(0, .2, 0))
		for i in 3:
			b.box(Vector3(.05, .03, .1), eye, Vector3(0, .24, -.25 + i * .25), Vector3.ZERO, true))
	_part(top, id, "tail", Vector3(0, .1, -.48), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, .16, -.42), .05, .02, dark, 5))
	_part(top, id, "head", Vector3(0, .2, .46), func(b: Bake) -> void:
		b.box(Vector3(.3, .26, .3), hull, Vector3(0, .06, .1))
		b.box(Vector3(.17, .13, .26), dark, Vector3(0, .02, .34))
		for x in [-.1, .1]:
			b.prism(Vector3(.09, .2, .06), hull, Vector3(x, .28, .04))
			b.box(Vector3(.07, .04, .03), eye, Vector3(x, .1, .26), Vector3.ZERO, true))
	for q in [["leg_fl", -.16, .34], ["leg_fr", .16, .34], ["leg_bl", -.14, -.36], ["leg_br", .14, -.36]]:
		_part(r, id, q[0], Vector3(q[1], .55, q[2]), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.26, -.05), .07, .05, hull, 5)
			b.limb(Vector3(0, -.26, -.05), Vector3(0, -.5, .02), .04, .035, dark, 5)
			b.box(Vector3(.09, .05, .14), dark, Vector3(0, -.52, .05)))
	return r


## mechanical spider
static func spider() -> Node3D:
	var r := Node3D.new()
	var top := _pivot(r, "top", Vector3(0, .26, 0))
	_part(top, "spider", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(.17, Color(.42, .42, .50), Vector3.ZERO, Vector3(1, .7, 1.2), 7)
		b.box(Vector3(.08, .05, .1), Color(.9, .4, 1), Vector3(0, .05, .17), Vector3.ZERO, true))
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		_part(r, "spider", ["leg_fl", "leg_ml", "leg_bl", "leg_fr", "leg_mr", "leg_br"][i], Vector3(.1 * side, .26, .14 - .14 * (i % 3)), func(b: Bake) -> void:
			var k := Vector3(.22 * side, .12, .08 * (1 - i % 3))
			b.limb(Vector3.ZERO, k, .025, .02, STEEL, 4)
			b.limb(k, k + Vector3(.12 * side, -.36, .04 * (1 - i % 3)), .02, .008, STEEL, 4))
	return r


static func turret(rogue: bool) -> Node3D:
	var r := Node3D.new()
	var id := "rogue_turret" if rogue else "turret"
	var hull := Color(.45, .30, .32) if rogue else Color(.38, .42, .50)
	_part(r, id, "base", Vector3.ZERO, func(b: Bake) -> void:
		for a in 3:
			var d := Vector3(cos(TAU * a / 3 + .5), 0, sin(TAU * a / 3 + .5))
			b.limb(Vector3(0, .55, 0), d * .45 + Vector3(0, .04, 0), .05, .04, hull.darkened(.4), 5)
			b.box(Vector3(.14, .05, .14), hull.darkened(.5), d * .45 + Vector3(0, .03, 0))
		b.cyl(.12, .15, .2, hull.darkened(.3), Vector3(0, .55, 0)))
	var top := _pivot(r, "top", Vector3(0, .85, 0))
	_part(top, id, "gun", Vector3.ZERO, func(b: Bake) -> void:
		b.box(Vector3(.36, .34, .42), hull, Vector3.ZERO)
		for x in [-.09, .09]:
			b.cyl(.035, .035, .5, BLACK, Vector3(x, .02, .4), Vector3(90, 0, 0), 6)
		b.box(Vector3(.09, .06, .03), Color(1, .25, .2) if rogue else Color(.35, .95, 1), Vector3(0, .1, .22), Vector3.ZERO, true))
	return r


static func mine(rogue: bool) -> Node3D:
	var r := Node3D.new()
	var id := "rogue_mine" if rogue else "mine"
	var top := _pivot(r, "top", Vector3.ZERO)
	_part(top, id, "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.22, .34, .14, Color(.45, .30, .32) if rogue else Color(.36, .38, .44), Vector3(0, .1, 0), Vector3.ZERO, 9)
		b.cyl(.14, .2, .06, Color(.18, .19, .22), Vector3(0, .19, 0), Vector3.ZERO, 9)
		for a in 5:
			var d := Vector3(cos(TAU * a / 5), 0, sin(TAU * a / 5))
			b.limb(d * .26 + Vector3(0, .1, 0), d * .46 + Vector3(0, .0, 0), .035, .02, STEEL.darkened(.4), 4))
	_part(top, id, "eye", Vector3(0, .23, 0), func(b: Bake) -> void:
		b.ball(.07, Color(1, .2, .15), Vector3.ZERO, Vector3(1, .7, 1), 6, true))
	return r


static func mirror() -> Node3D:
	var r := Node3D.new()
	_part(r, "mirror", "frame", Vector3(0, .95, 0), func(b: Bake) -> void:
		b.hoop(.42, .06, Color(.45, .36, .20), Vector3.ZERO, Vector2(1, 1.75), 14)
		for x in [-.22, .22]:
			b.limb(Vector3(x, -.66, 0), Vector3(x * 1.5, -.94, 0), .04, .04, Color(.28, .22, .14), 5))
	_part(r, "mirror", "glass", Vector3(0, .95, 0), func(b: Bake) -> void:
		b.ball(.4, Color(.30, .52, .95), Vector3.ZERO, Vector3(1, 1.75, .08), 12, true)
		b.box(Vector3(.05, .5, .02), Color(.85, .95, 1), Vector3(-.12, .15, .04), Vector3(0, 0, -20), true)
		b.box(Vector3(.05, .5, .02), Color(.85, .95, 1), Vector3(-.12, .15, -.04), Vector3(0, 0, -20), true))
	return r


# ------------------------------------------------------------------ Dormitory
static func zombie() -> Node3D:
	var r := Node3D.new()
	var skin := Color(.74, .73, .60)
	var cloth := Color(.20, .24, .32)
	_legs(r, "zombie", .55, .14, .10, Color(.15, .17, .22), Color(.3, .29, .26))
	var top := _pivot(r, "top", Vector3(0, .55, 0))
	_part(top, "zombie", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.30, .20, .55, cloth, Vector3(0, .28, 0), Vector3.ZERO, 7)
		b.box(Vector3(.2, .22, .06), BLOOD, Vector3(.05, .30, .25), Vector3(0, 0, 14))
		for i in 3:
			b.box(Vector3(.18, .025, .03), BONE, Vector3(.05, .24 + i * .06, .285), Vector3(0, 0, 14)))
	_part(top, "zombie", "head", Vector3(0, .58, .04), func(b: Bake) -> void:
		b.ball(.37, skin, Vector3(0, .30, .02), Vector3(1, 1.02, .98), 9)
		b.ball(.11, BLACK, Vector3(-.14, .35, .32), Vector3(1, 1, .5), 7)
		b.ball(.08, BLACK, Vector3(.15, .37, .33), Vector3(1, 1, .5), 7)
		b.ball(.028, Color(1, .75, .2), Vector3(-.14, .35, .385), Vector3.ONE, 6, true)
		b.ball(.028, Color(1, .75, .2), Vector3(.15, .37, .385), Vector3.ONE, 6, true)
		b.box(Vector3(.30, .15, .14), BLOOD, Vector3(0, .08, .28), Vector3(10, 0, 0))
		for i in 4:
			b.cyl(0.0, .03, .08, BONE, Vector3(-.105 + i * .07, .12, .36), Vector3(180, 0, 0), 4))
	_part(top, "zombie", "arm_l", Vector3(-.3, .48, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.44, 0), .09, .07, skin)
		b.ball(.08, skin, Vector3(0, -.48, 0), Vector3.ONE, 6))
	_part(top, "zombie", "arm_r", Vector3(.3, .48, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.36, 0), .09, .07, skin)
		b.prism(Vector3(.16, .85, .06), BONE, Vector3(0, -.72, 0), Vector3(180, 0, 0)))
	return r


## hell dog; `mutant`: the bigger, brighter vent hound
static func dog(mutant: bool) -> Node3D:
	var r := Node3D.new()
	var id := "mutant" if mutant else "dog"
	var red := Color(.78, .12, .07) if mutant else Color(.55, .09, .07)
	var dark := red.darkened(.3)
	var top := _pivot(r, "top", Vector3(0, .55, 0))
	_part(top, id, "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.2, .26, .95, red, Vector3.ZERO, Vector3(90, 0, 0), 7)
		for i in 5:
			b.cyl(0, .06, .24, BONE, Vector3(0, .28, -.36 + i * .18), Vector3(-15, 0, 0), 4)
		for i in 3:
			for x in [-.22, .22]:
				b.box(Vector3(.03, .22, .05), BONE.darkened(.2), Vector3(x, .02, -.1 + i * .16)))
	_part(top, id, "tail", Vector3(0, .05, -.45), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, .25, -.45), .06, .01, red))
	_part(top, id, "head", Vector3(0, .16, .48), func(b: Bake) -> void:
		b.ball(.22, red, Vector3(0, .05, .18), Vector3(.9, .85, 1.1), 7)
		b.box(Vector3(.2, .1, .34), red.darkened(.2), Vector3(0, .03, .44))
		for x in [-.09, .09]:
			b.cyl(0, .06, .2, dark, Vector3(x * 1.4, .27, .12), Vector3(-10, 0, 0), 4)
			b.ball(.035, Color(1, .8, .2), Vector3(x, .12, .38), Vector3.ONE, 6, true)
			b.cyl(0.0, .025, .1, BONE, Vector3(x * .8, -.05, .56), Vector3(180, 0, 0), 4))
	_part(top, id, "jaw", Vector3(0, .10, .70), func(b: Bake) -> void:
		b.box(Vector3(.17, .05, .30), Color(.2, .02, .02), Vector3(0, -.03, .12)))
	for q in [["leg_fl", -.17, .36], ["leg_fr", .17, .36], ["leg_bl", -.17, -.36], ["leg_br", .17, -.36]]:
		_part(r, id, q[0], Vector3(q[1], .5, q[2]), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.46, .04), .09, .05, dark)
			b.box(Vector3(.1, .05, .16), BONE.darkened(.35), Vector3(0, -.47, .08)))
	return r


## the Meat-bag guardian
static func meatbag() -> Node3D:
	var r := Node3D.new()
	var flesh := Color(.68, .44, .39)
	var dark := Color(.46, .26, .24)
	var hips := _pivot(r, "hips", Vector3(0, .6, 0))
	for side in [-1, 1]:
		_part(hips, "meatbag", "leg_l" if side < 0 else "leg_r", Vector3(.75 * side, 0, 0), func(b: Bake) -> void:
			b.limb(Vector3(0, .3, 0), Vector3(0, -.42, 0), .45, .34, dark)
			b.box(Vector3(.72, .24, .85), Color(.42, .06, .06), Vector3(0, -.48, .1)))
	var top := _pivot(r, "top", Vector3(0, 1.75, 0))
	_part(top, "meatbag", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(1.5, flesh, Vector3.ZERO, Vector3(1.05, .98, .95), 13)
		b.ball(1.1, flesh.lightened(.18), Vector3(-.25, .5, .52), Vector3(.8, .55, .7), 9)
		for q in [[-1.0, .15, .98, .16], [1.0, .3, .94, .17], [-.8, -.65, .98, .15], [.75, -.6, 1.05, .16], [.45, .85, 1.0, .19],
				[-1.2, .5, -.5, .2], [1.1, -.2, -.8, .2], [0.0, .6, -1.3, .22]]:
			b.ball(q[3], Color(.85, .78, .36), Vector3(q[0], q[1], q[2]), Vector3.ONE, 6)
		for q in [[-.7, .75, 1.0, 20], [-.45, .3, 1.32, -40], [.5, .15, 1.32, 30], [.35, -.95, 1.05, -25], [-.6, -1.0, .92, 15]]:
			b.box(Vector3(.05, .5, .05), Color(.36, .14, .28), Vector3(q[0], q[1], q[2]), Vector3(0, 0, q[3])))
	_part(top, "meatbag", "maw", Vector3(0, -.05, 1.36), func(b: Bake) -> void:  # stitched shut, opens for the volley
		b.box(Vector3(.12, 1.25, .16), Color(.48, .03, .04), Vector3.ZERO)
		for i in 7:
			for x in [-.09, .09]:
				b.cyl(0, .04, .12, BONE, Vector3(x, -.5 + i * .17, .08), Vector3(0, 0, 90 if x < 0 else -90), 4))
	_part(top, "meatbag", "head", Vector3(0, 1.35, .1), func(b: Bake) -> void:
		b.ball(.55, flesh.darkened(.08), Vector3(0, .12, .1), Vector3(1.1, .85, 1), 9)
		for x in [-.2, .2]:
			b.box(Vector3(.13, .13, .06), BLACK, Vector3(x, .22, .60))
			b.box(Vector3(.05, .05, .03), Color(1, .85, .3), Vector3(x, .24, .645), Vector3.ZERO, true)
		b.box(Vector3(.12, .1, .06), BLACK, Vector3(0, .02, .64)))
	for side in [-1, 1]:
		_part(top, "meatbag", "arm_l" if side < 0 else "arm_r", Vector3(1.4 * side, .35, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.95, 0), .36, .24, dark)
			b.ball(.28, dark.lightened(.08), Vector3(0, -1.05, 0), Vector3.ONE, 7))
	return r


# ------------------------------------------------------------------ Laboratory
static func baby() -> Node3D:
	var r := Node3D.new()
	var skin := Color(.70, .68, .75)
	var top := _pivot(r, "top", Vector3(0, .24, 0))
	_part(top, "baby", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(.2, skin.darkened(.12), Vector3(0, 0, -.1), Vector3(.9, .8, 1.25), 7)
		for i in 3:
			b.box(Vector3(.05, .05, .05), skin.darkened(.3), Vector3(0, .16, -.26 + i * .12)))
	_part(top, "baby", "head", Vector3(0, .12, .16), func(b: Bake) -> void:
		b.ball(.22, skin, Vector3(0, .08, .06), Vector3(1, 1, 1), 8)
		for x in [-.09, .09]:
			b.ball(.055, BLACK, Vector3(x, .10, .24), Vector3(1, 1, .5), 6)
			b.ball(.018, Color(1, .3, .3), Vector3(x, .10, .27), Vector3.ONE, 5, true)
		b.box(Vector3(.12, .05, .05), BLOOD, Vector3(0, -.03, .25)))
	for q in [["leg_fl", -.14, .12], ["leg_fr", .14, .12], ["leg_bl", -.13, -.24], ["leg_br", .13, -.24]]:
		_part(r, "baby", q[0], Vector3(q[1], .22, q[2]), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(signf(q[1]) * .06, -.2, .04), .055, .04, skin, 5))
	return r


## white shroud, long black hair
static func banshee() -> Node3D:
	var r := Node3D.new()
	var white := Color(.84, .84, .90)
	var hair := Color(.05, .05, .07)
	var top := _pivot(r, "top", Vector3(0, .35, 0))
	_part(top, "banshee", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.22, .46, .9, white, Vector3(0, .35, 0), Vector3.ZERO, 8)
		for i in 8:
			var a := TAU * i / 8
			b.cyl(.13, 0, .34, white.darkened(.12 * (i % 2)), Vector3(cos(a) * .36, -.2, sin(a) * .36), Vector3.ZERO, 4))
	_part(top, "banshee", "head", Vector3(0, .85, 0), func(b: Bake) -> void:
		b.ball(.26, white.darkened(.1), Vector3(0, .2, .07), Vector3(.9, 1.15, .9), 8)
		for x in [-.09, .09]:
			b.ball(.055, BLACK, Vector3(x, .25, .28), Vector3(.9, 1.4, .5), 6)
			b.ball(.016, Color.WHITE, Vector3(x, .25, .31), Vector3.ONE, 5, true)
		b.ball(.06, BLACK, Vector3(0, .07, .28), Vector3(.9, 1.7, .5), 6)
		b.ball(.33, hair, Vector3(0, .27, -.05), Vector3(1.02, 1, 1), 9)
		b.box(Vector3(.5, .8, .12), hair, Vector3(0, -.1, -.27), Vector3(8, 0, 0))
		for x in [-.25, .25]:
			b.box(Vector3(.12, .75, .2), hair, Vector3(x, -.08, .06), Vector3(0, 0, x * 16)))
	for side in [-1, 1]:
		_part(top, "banshee", "arm_l" if side < 0 else "arm_r", Vector3(.2 * side, .68, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.5, 0), .09, .11, white)
			b.limb(Vector3(0, -.46, 0), Vector3(0, -.68, 0), .045, .035, white.darkened(.2), 5)
			for f in 3:
				b.limb(Vector3(-.03 + f * .03, -.68, 0), Vector3(-.06 + f * .06, -.84, .02), .015, .004, BLACK, 4))
	return r


# ------------------------------------------------------------------ Prison
## the executioner: caged head, leather apron, giant cleaver ("cleaver" is hidden once thrown)
static func prisoner() -> Node3D:
	var r := Node3D.new()
	var skin := Color(.62, .60, .50)
	var apron := Color(.38, .21, .11)
	var iron := Color(.25, .26, .29)
	_legs(r, "prisoner", .5, .19, .15, Color(.20, .18, .17), BLACK.lightened(.06))
	var top := _pivot(r, "top", Vector3(0, .5, 0))
	_part(top, "prisoner", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.44, .36, .72, skin, Vector3(0, .38, 0), Vector3.ZERO, 8)
		b.box(Vector3(.62, .8, .12), apron, Vector3(0, .14, .33), Vector3(-4, 0, 0))
		b.box(Vector3(.74, .1, .74), apron.darkened(.4), Vector3(0, .12, 0))
		for q in [[-.15, .3], [.12, .05], [.2, .42]]:
			b.box(Vector3(.12, .09, .02), BLOOD, Vector3(q[0], q[1], .40))
		for x in [-.45, .45]:
			b.ball(.2, skin, Vector3(x, .66, 0), Vector3.ONE, 7))
	_part(top, "prisoner", "head", Vector3(0, .78, 0), func(b: Bake) -> void:
		b.ball(.2, skin.darkened(.35), Vector3(0, .2, 0), Vector3.ONE, 7)
		for x in [-.08, .08]:
			b.box(Vector3(.06, .035, .02), Color(1, .55, .2), Vector3(x, .24, .2), Vector3.ZERO, true)
		b.box(Vector3(.62, .09, .62), iron, Vector3(0, .52, 0))
		b.box(Vector3(.62, .07, .62), iron, Vector3(0, .02, 0))
		for i in 5:
			var k := -.27 + i * .135
			for s in [-.28, .28]:
				b.box(Vector3(.035, .5, .035), iron.lightened(.12), Vector3(k, .27, s))
				b.box(Vector3(.035, .5, .035), iron.lightened(.12), Vector3(s, .27, k)))
	_part(top, "prisoner", "arm_l", Vector3(-.52, .64, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.62, 0), .16, .13, skin, 7)
		b.ball(.14, skin.darkened(.1), Vector3(0, -.68, 0), Vector3.ONE, 6))
	var arm := _part(top, "prisoner", "arm_r", Vector3(.52, .64, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.62, 0), .16, .13, skin, 7)
		b.ball(.14, skin.darkened(.1), Vector3(0, -.68, 0), Vector3.ONE, 6))
	_part(arm, "prisoner", "cleaver", Vector3(0, -.68, 0), func(b: Bake) -> void:
		cleaver(b, Vector3(0, -.05, .12)))
	return r


## held by the handle, its blade forward and down
static func cleaver(b: Bake, at: Vector3) -> void:
	var blade := Color(.55, .57, .60)
	b.limb(at + Vector3(0, .16, -.12), at + Vector3(0, -.2, .02), .045, .045, Color(.25, .15, .09), 6)
	b.box(Vector3(.05, .78, .46), blade, at + Vector3(0, -.58, .16))
	b.box(Vector3(.03, .78, .06), blade.lightened(.4), at + Vector3(0, -.58, .41))
	b.box(Vector3(.056, .2, .2), BLOOD, at + Vector3(0, -.72, .26))


# ------------------------------------------------------------------ Junkyard
static func robot() -> Node3D:
	var r := Node3D.new()
	var hull := Color(.56, .51, .38)
	var dark := Color(.20, .19, .16)
	_legs(r, "robot", .5, .17, .09, dark, dark.lightened(.08))
	var top := _pivot(r, "top", Vector3(0, .5, 0))
	_part(top, "robot", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.box(Vector3(.62, .58, .44), hull, Vector3(0, .32, 0))
		b.box(Vector3(.66, .08, .48), hull.darkened(.3), Vector3(0, .58, 0))
		for i in 4:
			b.box(Vector3(.07, .07, .02), Color(.78, .55, .15), Vector3(-.21 + i * .14, .12, .23))
		b.box(Vector3(.3, .3, .14), dark, Vector3(0, .34, -.27)))
	_part(top, "robot", "head", Vector3(0, .63, 0), func(b: Bake) -> void:
		b.box(Vector3(.4, .34, .38), dark.lightened(.1), Vector3(0, .19, 0))
		b.limb(Vector3(-.12, .34, 0), Vector3(-.16, .6, -.03), .015, .012, dark, 4)
		b.ball(.035, Color(1, .3, .2), Vector3(-.16, .62, -.03), Vector3.ONE, 5, true))
	_part(top, "robot", "eye", Vector3(0, .86, .2), func(b: Bake) -> void:
		b.box(Vector3(.24, .09, .03), Color(1, .22, .15), Vector3.ZERO, Vector3.ZERO, true))
	_part(top, "robot", "arm_l", Vector3(-.4, .5, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.48, 0), .08, .07, dark)
		b.box(Vector3(.14, .14, .14), hull.darkened(.2), Vector3(0, -.52, 0)))
	_part(top, "robot", "arm_r", Vector3(.4, .5, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.3, 0), .08, .08, dark)
		b.box(Vector3(.18, .36, .18), hull.darkened(.2), Vector3(0, -.42, 0))
		for x in [-.04, .04]:
			b.cyl(.03, .03, .2, BLACK, Vector3(x, -.66, 0), Vector3.ZERO, 5))
	return r


static func drone() -> Node3D:
	var r := Node3D.new()
	var hull := Color(.42, .45, .50)
	var top := _pivot(r, "top", Vector3(0, 1.35, 0))
	_part(top, "drone", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(.24, hull, Vector3.ZERO, Vector3(1, .75, 1.1), 8)
		b.box(Vector3(.9, .04, .07), hull.darkened(.4), Vector3(0, .1, 0))
		b.box(Vector3(.12, .1, .26), BLACK, Vector3(0, -.2, .1))
		b.cyl(.025, .025, .2, STEEL, Vector3(0, -.2, .3), Vector3(90, 0, 0), 5)
		b.ball(.07, Color(1, .25, .2), Vector3(0, .02, .24), Vector3.ONE, 6, true))
	for side in [-1, 1]:
		_part(top, "drone", "rotor_l" if side < 0 else "rotor_r", Vector3(.45 * side, .17, 0), func(b: Bake) -> void:
			b.cyl(.03, .03, .08, BLACK, Vector3(0, -.03, 0))
			for a in 3:
				b.box(Vector3(.34, .01, .05), hull.lightened(.2), Vector3(cos(TAU * a / 3), 0, -sin(TAU * a / 3)) * .17, Vector3(0, 120 * a, 0)))
	return r


## the cargo-loader mech
static func foreman() -> Node3D:
	var r := Node3D.new()
	var yellow := Color(.66, .53, .16)
	var iron := Color(.24, .25, .28)
	var hips := _pivot(r, "hips", Vector3(0, 1.05, 0))
	for side in [-1, 1]:
		_part(hips, "foreman", "leg_l" if side < 0 else "leg_r", Vector3(.52 * side, 0, 0), func(b: Bake) -> void:
			b.box(Vector3(.3, .85, .34), iron, Vector3(0, -.42, 0))
			b.cyl(.2, .2, .36, iron.lightened(.15), Vector3.ZERO, Vector3(0, 0, 90), 8)
			b.box(Vector3(.52, .24, .8), iron.darkened(.3), Vector3(0, -.93, .1)))
	var top := _pivot(r, "top", Vector3(0, 1.05, 0))
	_part(top, "foreman", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.box(Vector3(1.6, .95, 1.05), yellow, Vector3(0, .5, 0))
		b.box(Vector3(1.64, .1, 1.09), yellow.lightened(.2), Vector3(0, .95, 0))
		for i in 8:
			b.box(Vector3(.1, .2, .02), BLACK, Vector3(-.7 + i * .2, .13, .53), Vector3(0, 0, 30))
		b.box(Vector3(.9, .6, .3), iron, Vector3(0, .5, -.62))
		for x in [-.3, .3]:
			b.cyl(.07, .07, .7, iron, Vector3(x, 1.1, -.6), Vector3.ZERO, 6))
	_part(top, "foreman", "head", Vector3(-.12, .98, .1), func(b: Bake) -> void:
		b.box(Vector3(.85, .62, .7), yellow.darkened(.35), Vector3(0, .3, 0))
		b.box(Vector3(.56, .32, .04), Color(.10, .16, .20), Vector3(.06, .32, .36))
		b.box(Vector3(.2, .03, .02), Color(.6, .9, 1), Vector3(.12, .4, .385), Vector3.ZERO, true)
		b.cyl(.1, .1, .12, iron, Vector3(-.28, .66, 0))
		b.ball(.12, Color(1, .25, .18), Vector3(-.28, .75, 0), Vector3.ONE, 7, true))
	_part(top, "foreman", "arm_l", Vector3(-.98, .7, 0), func(b: Bake) -> void:  # the claw
		b.cyl(.2, .2, .3, iron, Vector3.ZERO, Vector3(0, 0, 90), 8)
		b.limb(Vector3.ZERO, Vector3(0, -.8, 0), .15, .13, iron)
		for x in [-.14, .14]:
			b.box(Vector3(.09, .5, .26), iron.darkened(.25), Vector3(x, -1.0, 0), Vector3(0, 0, x * 90)))
	_part(top, "foreman", "arm_r", Vector3(.98, .7, 0), func(b: Bake) -> void:  # the rotary gun
		b.cyl(.2, .2, .3, iron, Vector3.ZERO, Vector3(0, 0, 90), 8)
		b.limb(Vector3.ZERO, Vector3(0, -.45, 0), .16, .18, iron))
	_part(top.get_node("arm_r"), "foreman", "barrels", Vector3(0, -.45, 0), func(b: Bake) -> void:
		b.cyl(.2, .2, .2, iron.darkened(.3), Vector3(0, -.05, 0), Vector3.ZERO, 8)
		for a in 5:
			b.cyl(.045, .045, .7, STEEL.darkened(.2), Vector3(cos(TAU * a / 5) * .12, -.42, sin(TAU * a / 5) * .12), Vector3.ZERO, 5))
	return r


# ------------------------------------------------------------------ Bridge
const VIOLET := Color(.36, .21, .52)
const ACID := Color(.62, .95, .20)


static func spitter() -> Node3D:
	var r := Node3D.new()
	var top := _pivot(r, "top", Vector3(0, .62, 0))
	_part(top, "spitter", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(.36, VIOLET, Vector3(0, .05, -.12), Vector3(.9, .8, 1.25), 9)
		b.ball(.26, ACID.darkened(.1), Vector3(0, -.1, .1), Vector3(1, .95, 1), 8, true)
		for i in 4:
			b.cyl(0, .05, .24, VIOLET.darkened(.4), Vector3(0, .36 - i * .02, .1 - i * .17), Vector3(-20, 0, 0), 4))
	_part(top, "spitter", "head", Vector3(0, .24, .3), func(b: Bake) -> void:
		b.ball(.2, VIOLET.lightened(.08), Vector3(0, .04, .14), Vector3(1, .8, 1.3), 7)
		for x in [-.1, .1]:
			b.ball(.035, Color(1, .95, .4), Vector3(x, .1, .32), Vector3.ONE, 5, true)
			b.limb(Vector3(x * .7, -.04, .32), Vector3(x * .4, -.14, .46), .03, .01, BONE, 4))
	for q in [["leg_fl", -.24, .18], ["leg_fr", .24, .18], ["leg_bl", -.26, -.34], ["leg_br", .26, -.34]]:
		_part(r, "spitter", q[0], Vector3(q[1], .6, q[2]), func(b: Bake) -> void:
			var k := Vector3(signf(q[1]) * .16, .02, 0)
			b.limb(Vector3.ZERO, k, .06, .05, VIOLET.darkened(.35), 5)
			b.limb(k, k + Vector3(signf(q[1]) * .04, -.6, .06), .045, .015, VIOLET.darkened(.45), 5))
	return r


## a supply crate: the mimic's disguise must be the real thing
static func crate(b: Bake, y: float = 0.0, lid: bool = true) -> void:
	var c := Color(.36, .41, .50)
	b.box(Vector3(1.2, .62, .8), c, Vector3(0, y + .31, 0))
	for x in [-.56, .56]:
		b.box(Vector3(.1, .64, .84), c.darkened(.25), Vector3(x, y + .31, 0))
	b.box(Vector3(.3, .18, .03), Color(.72, .54, .14), Vector3(0, y + .42, .41))
	if lid:
		crate_lid(b, y + .62, -.4)


static func crate_lid(b: Bake, y: float, z: float) -> void:
	var c := Color(.42, .47, .56)
	b.box(Vector3(1.24, .26, .84), c, Vector3(0, y + .13, z + .4))
	b.box(Vector3(1.26, .05, .86), c.darkened(.4), Vector3(0, y + .02, z + .4))


static func mimic() -> Node3D:
	var r := Node3D.new()
	var top := _pivot(r, "top", Vector3.ZERO)
	_part(top, "mimic", "body", Vector3.ZERO, func(b: Bake) -> void: crate(b, 0.0, false))
	_part(top, "mimic", "mouth", Vector3(0, .6, 0), func(b: Bake) -> void:
		b.box(Vector3(1.06, .06, .68), Color(.35, .02, .05), Vector3(0, .03, 0))
		for i in 7:
			b.cyl(0, .06, .2, BONE, Vector3(-.45 + i * .15, .12, .34), Vector3.ZERO, 4)
		for x in [-.25, .25]:
			b.ball(.09, Color(1, .85, .3), Vector3(x, .14, 0), Vector3.ONE, 6, true)
		b.limb(Vector3(0, .05, .1), Vector3(.1, .1, .62), .1, .05, Color(.75, .15, .25)))
	_part(top, "mimic", "lid", Vector3(0, .62, -.4), func(b: Bake) -> void:
		crate_lid(b, 0.0, 0.0)
		for i in 7:
			b.cyl(.06, 0, .18, BONE, Vector3(-.45 + i * .15, -.05, .76), Vector3.ZERO, 4))
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		_part(r, "mimic", ["leg_fl", "leg_ml", "leg_bl", "leg_fr", "leg_mr", "leg_br"][i], Vector3(.5 * side, .5, .3 - .3 * (i % 3)), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(.24 * side, .1, 0), .05, .04, Color(.16, .07, .16), 5)
			b.limb(Vector3(.24 * side, .1, 0), Vector3(.3 * side, -.48, 0), .04, .012, Color(.16, .07, .16), 5))
	return r


## the Brood Queen
static func queen() -> Node3D:
	var r := Node3D.new()
	var c := VIOLET.lightened(.1)
	var top := _pivot(r, "top", Vector3(0, 1.25, 0))
	_part(top, "queen", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(.85, c, Vector3(0, .1, .1), Vector3(.85, .75, 1.1), 11)
		b.ball(.75, c.darkened(.25), Vector3(0, 0, -1.1), Vector3(.95, .85, 1.25), 10)
		for q in [[-.35, .38, -.8], [.35, .38, -.8], [-.4, .36, -1.3], [.4, .36, -1.3], [0.0, .5, -1.6]]:
			b.ball(.22, ACID, Vector3(q[0], q[1], q[2]), Vector3.ONE, 7, true)
		for i in 4:
			b.cyl(0, .1, .42, c.darkened(.5), Vector3(0, .72 - i * .03, .5 - i * .3), Vector3(-20, 0, 0), 4))
	_part(top, "queen", "head", Vector3(0, .5, .9), func(b: Bake) -> void:
		b.ball(.42, c.lightened(.1), Vector3(0, .12, .25), Vector3(.9, .85, 1.25), 9)
		for x in [-1, 1]:
			for k in 2:
				b.ball(.055, Color(1, .92, .35), Vector3(x * (.17 + k * .1), .26 - k * .06, .68 - k * .1), Vector3.ONE, 5, true)
			b.limb(Vector3(x * .15, -.1, .65), Vector3(x * .06, -.32, .85), .07, .01, BONE, 5)
			for k in 3:  # crown of horns
				b.limb(Vector3(x * (.08 + k * .11), .42, .1), Vector3(x * (.16 + k * .28), 1.05 - k * .14, -.2), .06, .015, c.darkened(.5), 5))
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		_part(r, "queen", ["leg_fl", "leg_ml", "leg_bl", "leg_fr", "leg_mr", "leg_br"][i], Vector3(.55 * side, 1.2, .65 - .65 * (i % 3)), func(b: Bake) -> void:
			var k := Vector3(.62 * side, .38, .16 * (1 - i % 3))
			b.limb(Vector3.ZERO, k, .13, .1, c.darkened(.4), 6)
			b.limb(k, k + Vector3(.26 * side, -1.56, .1 * (1 - i % 3)), .1, .02, c.darkened(.5), 6))
	return r


# ------------------------------------------------------------------ Asylum
static func patient() -> Node3D:
	var r := Node3D.new()
	var skin := Color(.72, .58, .48)
	var canvas := Color(.80, .76, .66)
	_legs(r, "patient", .5, .13, .10, skin.darkened(.25), skin.darkened(.35))
	var top := _pivot(r, "top", Vector3(0, .5, 0))
	_part(top, "patient", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.30, .25, .6, canvas, Vector3(0, .28, 0), Vector3.ZERO, 8)
		for i in 3:
			b.cyl(.31, .31, .05, Color(.40, .28, .18), Vector3(0, .12 + i * .17, 0), Vector3.ZERO, 8)
		b.limb(Vector3(-.32, .45, .05), Vector3(.2, .28, .3), .1, .09, canvas.darkened(.1))
		b.limb(Vector3(.32, .45, .05), Vector3(-.2, .22, .32), .1, .09, canvas.darkened(.06)))
	_part(top, "patient", "head", Vector3(0, .6, 0), func(b: Bake) -> void:
		b.ball(.27, skin, Vector3(0, .22, .02), Vector3(1, 1.05, 1), 8)
		b.ball(.28, Color(.17, .12, .09), Vector3(0, .32, -.05), Vector3(1.02, .8, 1), 8)
		for x in [-.1, .1]:
			b.ball(.05, Color(.9, .9, .85), Vector3(x, .25, .25), Vector3(1, 1, .5), 6)
			b.ball(.02, Color(1, .3, .2), Vector3(x, .25, .28), Vector3.ONE, 5, true)
		b.box(Vector3(.16, .04, .04), BLACK, Vector3(0, .1, .26)))
	return r


static func screamer() -> Node3D:
	var r := Node3D.new()
	var skin := Color(.68, .54, .47)
	var gown := Color(.50, .64, .60)
	_legs(r, "screamer", .42, .11, .08, skin, skin.darkened(.2))
	var top := _pivot(r, "top", Vector3(0, .42, 0))
	_part(top, "screamer", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.2, .36, .7, gown, Vector3(0, .27, 0), Vector3.ZERO, 8)
		b.box(Vector3(.12, .15, .03), BLOOD, Vector3(.08, .2, .3)))
	_part(top, "screamer", "head", Vector3(0, .64, 0), func(b: Bake) -> void:
		b.ball(.27, skin, Vector3(0, .2, 0), Vector3(.95, 1.15, .95), 8)
		for x in [-.1, .1]:
			b.ball(.05, BLACK, Vector3(x, .28, .23), Vector3(1, 1.2, .5), 6)
			b.ball(.016, Color.WHITE, Vector3(x, .28, .26), Vector3.ONE, 5, true))
	_part(top, "screamer", "mouth", Vector3(0, .74, .24), func(b: Bake) -> void:  # opens wide to scream
		b.ball(.075, Color(.20, .02, .03), Vector3.ZERO, Vector3(1, 1, .5), 7))
	for side in [-1, 1]:
		_part(top, "screamer", "arm_l" if side < 0 else "arm_r", Vector3(.22 * side, .5, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.45, 0), .06, .045, skin, 5)
			for f in 3:
				b.limb(Vector3(-.03 + f * .03, -.45, 0), Vector3(-.06 + f * .06, -.58, .02), .016, .008, skin, 4))
	return r


static func doctor() -> Node3D:
	var r := Node3D.new()
	var coat := Color(.84, .85, .82)
	_legs(r, "doctor", .55, .16, .10, Color(.16, .16, .19), BLACK)
	var top := _pivot(r, "top", Vector3(0, .5, 0))
	_part(top, "doctor", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.31, .44, .95, coat, Vector3(0, .28, 0), Vector3.ZERO, 9)
		b.box(Vector3(.04, .85, .03), coat.darkened(.35), Vector3(0, .3, .39), Vector3(7, 0, 0))
		for q in [[-.2, .02, .22], [.17, .3, .09], [-.08, .55, .07], [.24, -.05, .08]]:
			b.box(Vector3(q[2], q[2], .03), BLOOD, Vector3(q[0], q[1], .41 - q[1] * .1), Vector3(7, 0, 0)))
	_part(top, "doctor", "head", Vector3(0, .8, 0), func(b: Bake) -> void:
		b.ball(.24, Color(.72, .60, .52), Vector3(0, .2, 0), Vector3(.95, 1.1, 1), 8)
		b.box(Vector3(.34, .2, .16), Color(.62, .74, .74), Vector3(0, .1, .16))
		b.ball(.25, Color(.62, .62, .66), Vector3(0, .31, -.05), Vector3(1, .7, 1), 8)
		b.cyl(.14, .14, .04, STEEL, Vector3(0, .44, .17), Vector3(70, 0, 0), 9)
		b.cyl(.09, .09, .045, Color(.9, .95, 1), Vector3(0, .445, .18), Vector3(70, 0, 0), 9, true)
		for x in [-.09, .09]:
			b.box(Vector3(.07, .035, .02), Color(1, .75, .3), Vector3(x, .25, .235), Vector3.ZERO, true))
	_part(top, "doctor", "arm_l", Vector3(-.34, .64, 0), func(b: Bake) -> void:  # the dart gun
		b.limb(Vector3.ZERO, Vector3(0, -.5, 0), .11, .10, coat)
		b.ball(.07, Color(.6, .74, .74), Vector3(0, -.54, 0), Vector3.ONE, 6)
		b.box(Vector3(.09, .34, .12), BLACK, Vector3(0, -.7, 0))
		b.ball(.03, Color(.4, 1, .7), Vector3(0, -.86, 0), Vector3.ONE, 5, true))
	_part(top, "doctor", "arm_r", Vector3(.34, .64, 0), func(b: Bake) -> void:  # the orbitoclast
		b.limb(Vector3.ZERO, Vector3(0, -.5, 0), .11, .10, coat)
		b.ball(.07, Color(.6, .74, .74), Vector3(0, -.54, 0), Vector3.ONE, 6)
		b.limb(Vector3(0, -.5, 0), Vector3(0, -1.1, 0), .025, .006, STEEL.lightened(.3), 5)
		b.box(Vector3(.2, .04, .04), STEEL, Vector3(0, -.62, 0)))
	return r


# ------------------------------------------------------------------ Crypt
## "pile" is what's left of him until he gets back up
static func skeleton() -> Node3D:
	var r := Node3D.new()
	var hips := _pivot(r, "hips", Vector3(0, .58, 0))
	for side in [-1, 1]:
		_part(hips, "skeleton", "leg_l" if side < 0 else "leg_r", Vector3(.1 * side, 0, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.5, 0), .045, .035, BONE, 5)
			b.ball(.055, BONE, Vector3(0, -.26, 0), Vector3.ONE, 5)
			b.box(Vector3(.09, .05, .2), BONE.darkened(.1), Vector3(0, -.54, .05)))
	var top := _pivot(r, "top", Vector3(0, .58, 0))
	_part(top, "skeleton", "body", Vector3.ZERO, func(b: Bake) -> void:
		b.box(Vector3(.28, .1, .16), BONE.darkened(.1), Vector3.ZERO)
		b.limb(Vector3.ZERO, Vector3(0, .5, 0), .04, .04, BONE, 5)
		for i in 4:
			b.box(Vector3(.34 - i * .03, .035, .2), BONE.darkened(.08 * (i % 2)), Vector3(0, .42 - i * .09, .02))
		b.box(Vector3(.46, .05, .08), BONE, Vector3(0, .5, 0))
		b.box(Vector3(.14, .5, .12), Color(.33, .20, .12), Vector3(-.08, .28, -.18), Vector3(0, 0, 18))
		for i in 3:
			b.limb(Vector3(-.16 + i * .03, .5, -.18), Vector3(-.2 + i * .05, .74, -.18), .012, .012, BONE.darkened(.2), 4))
	_part(top, "skeleton", "head", Vector3(0, .56, 0), func(b: Bake) -> void:
		b.ball(.23, BONE, Vector3(0, .2, 0), Vector3(1, 1, 1.05), 8)
		b.box(Vector3(.2, .1, .18), BONE.darkened(.1), Vector3(0, .03, .08))
		for x in [-.09, .09]:
			b.ball(.06, BLACK, Vector3(x, .22, .2), Vector3(1, 1, .5), 6)
			b.ball(.024, Color(.35, .95, 1), Vector3(x, .22, .235), Vector3.ONE, 5, true)
		b.box(Vector3(.03, .06, .03), BLACK, Vector3(0, .12, .23)))
	var bow := _part(top, "skeleton", "arm_l", Vector3(-.24, .48, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.5, 0), .035, .03, BONE, 5))
	_part(bow, "skeleton", "bow", Vector3(0, -.52, 0), func(b: Bake) -> void:
		for s in [-1, 1]:  # drawn for an arm held ahead: the bow is upright then
			b.limb(Vector3(0, -.06, 0), Vector3(0, .04, .3 * s), .025, .02, Color(.42, .26, .14), 5)
			b.limb(Vector3(0, .04, .3 * s), Vector3(0, .16, .48 * s), .02, .012, Color(.42, .26, .14), 5)
			b.limb(Vector3(0, .16, .48 * s), Vector3(0, .16, 0), .006, .006, Color(.85, .85, .8), 3))
	_part(top, "skeleton", "arm_r", Vector3(.24, .48, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.5, 0), .035, .03, BONE, 5)
		b.ball(.045, BONE, Vector3(0, -.52, 0), Vector3.ONE, 5))
	_part(r, "skeleton", "pile", Vector3.ZERO, func(b: Bake) -> void:
		b.ball(.2, BONE, Vector3(0, .26, .05), Vector3.ONE, 8)
		for x in [-.08, .08]:
			b.ball(.05, BLACK, Vector3(x, .28, .22), Vector3(1, 1, .5), 6)
		for i in 7:
			var a := i * 2.4
			b.limb(Vector3(cos(a) * .45, .05, sin(a) * .35), Vector3(-cos(a + .5) * .25, .1, -sin(a + .5) * .25), .035, .03, BONE.darkened(.06 * (i % 3)), 5))
	return r


## a hooded robe that floats: the skeleton mage, the Lich, the Death and the wraith are cut from it
static func _robe(top: Node3D, id: String, cloth: Color, tall: float, wide: float) -> void:
	_part(top, id, "body", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.24, wide, tall, cloth, Vector3(0, tall / 2, 0), Vector3.ZERO, 8)
		for i in 8:
			var a := TAU * i / 8 + .2
			b.cyl(.14, 0, .22, cloth.darkened(.15 + .1 * (i % 2)), Vector3(cos(a) * wide * .84, -.06, sin(a) * wide * .84), Vector3.ZERO, 4)
		b.box(Vector3(.05, tall * .9, .04), cloth.darkened(.35), Vector3(0, tall * .48, wide * .66), Vector3(-rad_to_deg(atan2(wide - .24, tall)), 0, 0)))


static func _hood(b: Bake, cloth: Color, y: float) -> void:
	b.ball(.3, cloth.lightened(.05), Vector3(0, y, -.05), Vector3(1, 1.12, 1), 8)
	b.cyl(0, .17, .26, cloth, Vector3(0, y + .3, -.12), Vector3(-25, 0, 0), 6)
	b.ball(.24, BLACK, Vector3(0, y - .02, .08), Vector3(.95, 1, .95), 8)


static func skeleton_mage() -> Node3D:
	var r := Node3D.new()
	var cloth := Color(.16, .29, .48)
	var top := _pivot(r, "top", Vector3(0, .14, 0))
	_robe(top, "mage", cloth, .95, .36)
	_part(top, "mage", "head", Vector3(0, .95, 0), func(b: Bake) -> void:
		_hood(b, cloth, .18)
		b.ball(.18, BONE, Vector3(0, .15, .22), Vector3(1, 1.1, .7), 7)
		for x in [-.07, .07]:
			b.ball(.045, BLACK, Vector3(x, .18, .335), Vector3(1, 1, .5), 6)
			b.ball(.02, Color(.5, .85, 1), Vector3(x, .18, .36), Vector3.ONE, 5, true))
	_part(top, "mage", "arm_l", Vector3(-.26, .8, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.38, 0), .08, .11, cloth)
		b.ball(.05, BONE, Vector3(0, -.44, 0), Vector3.ONE, 5))
	_part(top, "mage", "arm_r", Vector3(.26, .8, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.38, 0), .08, .11, cloth)
		b.ball(.05, BONE, Vector3(0, -.44, 0), Vector3.ONE, 5)
		# upright when the arm is held at its rest angle
		b.limb(Vector3(0, -.44, 0) - Vector3(0, .45, .89) * .75, Vector3(0, -.44, 0) + Vector3(0, .45, .89) * .75, .025, .025, Color(.40, .26, .15), 5)
		b.ball(.12, Color(.65, .90, 1), Vector3(0, -.44, 0) + Vector3(0, .45, .89) * .85, Vector3(1, 1.3, 1), 6, true))
	return r


static func lich() -> Node3D:
	var r := Node3D.new()
	var cloth := Color(.24, .12, .33)
	var gold := Color(.76, .60, .22)
	var top := _pivot(r, "top", Vector3(0, .14, 0))
	_robe(top, "lich", cloth, 1.15, .46)
	_part(top, "lich", "collar", Vector3(0, 1.05, 0), func(b: Bake) -> void:
		b.cyl(.2, .34, .18, gold, Vector3.ZERO, Vector3.ZERO, 8)
		b.prism(Vector3(.3, .34, .05), gold, Vector3(0, -.2, .3), Vector3(170, 0, 0)))
	_part(top, "lich", "head", Vector3(0, 1.14, 0), func(b: Bake) -> void:
		b.ball(.25, BONE, Vector3(0, .2, 0), Vector3(1, 1.1, 1), 8)
		b.box(Vector3(.2, .1, .16), BONE.darkened(.12), Vector3(0, .0, .1))
		for x in [-.1, .1]:
			b.ball(.065, BLACK, Vector3(x, .22, .21), Vector3(1, 1, .5), 6)
			b.ball(.03, Color(.75, .35, 1), Vector3(x, .22, .25), Vector3.ONE, 5, true)
		b.cyl(.27, .25, .1, gold, Vector3(0, .4, 0), Vector3.ZERO, 9)
		for i in 6:
			b.cyl(0, .055, .17, gold, Vector3(cos(TAU * i / 6) * .23, .52, sin(TAU * i / 6) * .23), Vector3.ZERO, 4))
	_part(top, "lich", "arm_l", Vector3(-.32, .98, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.44, 0), .09, .14, cloth)
		b.ball(.055, BONE, Vector3(0, -.52, 0), Vector3.ONE, 5))
	_part(top, "lich", "arm_r", Vector3(.32, .98, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.44, 0), .09, .14, cloth)
		b.ball(.055, BONE, Vector3(0, -.52, 0), Vector3.ONE, 5)
		var u := Vector3(0, .45, .89)
		b.limb(Vector3(0, -.52, 0) - u * .95, Vector3(0, -.52, 0) + u * .9, .03, .03, Color(.36, .24, .14), 5)
		b.ball(.16, Color(.72, .38, 1), Vector3(0, -.52, 0) + u * 1.02, Vector3(1, 1.1, 1), 7, true))
	_part(r, "lich", "blink", Vector3(0, .95, 0), func(b: Bake) -> void:  # what's left of him while he vanishes
		b.ball(.3, Color(.65, .35, .95), Vector3.ZERO, Vector3(1, 1.3, 1), 9, true)
		for i in 3:
			b.hoop(.42 + i * .14, .02, Color(.55, .28, .85), Vector3.ZERO, Vector2(1, 1.45), 14, true))
	return r


static func wraith() -> Node3D:
	var r := Node3D.new()
	var cloth := Color(.34, .50, .56)
	var top := _pivot(r, "top", Vector3(0, .3, 0))
	_robe(top, "wraith", cloth, .85, .36)
	_part(top, "wraith", "head", Vector3(0, .85, 0), func(b: Bake) -> void:
		_hood(b, cloth, .16)
		for x in [-.08, .08]:
			b.ball(.03, Color(.95, .98, 1), Vector3(x, .18, .3), Vector3.ONE, 5, true))
	for side in [-1, 1]:
		_part(top, "wraith", "arm_l" if side < 0 else "arm_r", Vector3(.24 * side, .7, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.42, 0), .07, .12, cloth)
			for f in 3:
				b.limb(Vector3(-.04 + f * .04, -.44, 0), Vector3(-.08 + f * .08, -.66, .02), .02, .005, cloth.darkened(.5), 4))
	return r


static func death() -> Node3D:
	var r := Node3D.new()
	var cloth := Color(.07, .06, .09)
	var top := _pivot(r, "top", Vector3(0, .12, 0))
	_robe(top, "death", cloth, 1.25, .5)
	_part(top, "death", "head", Vector3(0, 1.22, 0), func(b: Bake) -> void:
		_hood(b, cloth, .18)
		b.ball(.18, BONE, Vector3(0, .15, .18), Vector3(1, 1.15, .7), 8)
		for x in [-.07, .07]:
			b.ball(.045, BLACK, Vector3(x, .19, .29), Vector3(1, 1, .5), 6)
			b.ball(.022, Color(1, .15, .1), Vector3(x, .19, .315), Vector3.ONE, 5, true)
		b.box(Vector3(.12, .03, .03), BLACK, Vector3(0, .04, .29)))
	_part(top, "death", "arm_l", Vector3(-.3, 1.06, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.45, 0), .09, .13, cloth.lightened(.04))
		b.ball(.05, BONE, Vector3(0, -.52, 0), Vector3.ONE, 5))
	_part(top, "death", "arm_r", Vector3(.3, 1.06, 0), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.45, 0), .09, .13, cloth.lightened(.04))
		b.ball(.05, BONE, Vector3(0, -.52, 0), Vector3.ONE, 5)
		_scythe(b, Vector3(0, -.52, 0), Vector3(0, .54, .84)))
	return r


## `u`: which way its shaft points, from the hand
static func _scythe(b: Bake, at: Vector3, u: Vector3) -> void:
	var side := Vector3(-1, 0, 0)
	b.limb(at - u * .85, at + u * 1.05, .03, .03, Color(.32, .20, .12), 5)
	var tip := at + u * 1.02
	var steel := Color(.72, .76, .80)
	b.limb(tip, tip + side * .4 + u * .06, .075, .07, steel, 4)
	b.limb(tip + side * .4 + u * .06, tip + side * .78 - u * .12, .07, .045, steel, 4)
	b.limb(tip + side * .78 - u * .12, tip + side * 1.02 - u * .42, .045, .003, steel, 4)


# ------------------------------------------------------------------ the riders
const RIDERS := {
	"conquest": {"horse": Color(.60, .59, .65), "mane": Color(.44, .42, .50), "cloth": Color(.68, .68, .72), "trim": Color(.82, .62, .20), "eye": Color(1, .2, .15)},
	"war": {"horse": Color(.56, .12, .10), "mane": Color(.20, .05, .05), "cloth": Color(.46, .11, .11), "trim": Color(.25, .25, .28), "eye": Color(1, .55, .15)},
	"famine": {"horse": Color(.14, .13, .16), "mane": Color(.06, .06, .08), "cloth": Color(.27, .25, .17), "trim": Color(.42, .34, .18), "eye": Color(.75, 1, .2)},
	"pale_rider": {"horse": Color(.60, .70, .60), "mane": Color(.36, .46, .38), "cloth": Color(.08, .07, .10), "trim": Color(.28, .38, .30), "eye": Color(.3, 1, .75)},
}


## "horse" (which rears) carries everything but the hind legs; "man" is the rider
static func rider(id: String) -> Node3D:
	var r := Node3D.new()
	var pal: Dictionary = RIDERS[id]
	var coat: Color = pal["horse"]
	var mane: Color = pal["mane"]
	var cloth: Color = pal["cloth"]
	var trim: Color = pal["trim"]
	var eye: Color = pal["eye"]
	var horse := _pivot(r, "horse", Vector3(0, 1.15, -.75))
	_part(horse, id, "body", Vector3(0, .1, .75), func(b: Bake) -> void:
		b.ball(.5, coat, Vector3(0, .05, .4), Vector3(.85, .95, 1.15), 9)
		b.ball(.5, coat, Vector3(0, .05, -.5), Vector3(.88, .95, 1.1), 9)
		b.cyl(.42, .42, 1.0, coat, Vector3(0, .02, -.05), Vector3(90, 0, 0), 9)
		b.cyl(.45, .45, .12, trim, Vector3(0, .02, .32), Vector3(90, 0, 0), 9)
		b.box(Vector3(.96, .3, .7), trim.darkened(.25), Vector3(0, .12, -.1))
		b.limb(Vector3(0, .25, .72), Vector3(0, .95, 1.12), .3, .2, coat, 8)
		for i in 5:
			b.box(Vector3(.08, .26, .18), mane, Vector3(0, .62 + i * .13, .68 + i * .075), Vector3(-30, 0, 0)))
	_part(horse, id, "neigh", Vector3(0, 1.08, 1.88), func(b: Bake) -> void:  # the horse's head
		b.box(Vector3(.27, .32, .4), coat, Vector3(0, .02, .06), Vector3(25, 0, 0))
		b.box(Vector3(.2, .22, .44), coat.darkened(.1), Vector3(0, -.13, .38), Vector3(28, 0, 0))
		b.box(Vector3(.3, .05, .5), trim, Vector3(0, -.05, .22), Vector3(28, 0, 0))
		for x in [-.1, .1]:
			b.prism(Vector3(.1, .24, .06), coat, Vector3(x, .3, -.08))
			b.box(Vector3(.03, .05, .08), eye, Vector3(x * 1.42, .05, .16), Vector3.ZERO, true))
	_part(horse, id, "tail", Vector3(0, .35, -.28), func(b: Bake) -> void:
		b.limb(Vector3.ZERO, Vector3(0, -.05, -.3), .1, .12, mane, 5)
		b.limb(Vector3(0, -.05, -.3), Vector3(0, -.8, -.45), .12, .03, mane, 5))
	for q in [["leg_fl", -.26, 1.15], ["leg_fr", .26, 1.15]]:
		_part(horse, id, q[0], Vector3(q[1], -.05, q[2]), func(b: Bake) -> void: _hoof(b, coat, mane))
	for q in [["leg_bl", -.26, -.62], ["leg_br", .26, -.62]]:
		_part(r, id, q[0], Vector3(q[1], 1.1, q[2]), func(b: Bake) -> void: _hoof(b, coat, mane))
	var man := _pivot(horse, "man", Vector3(0, .55, .68))
	_part(man, id, "torso", Vector3.ZERO, func(b: Bake) -> void:
		b.cyl(.3, .36, .75, cloth, Vector3(0, .4, 0), Vector3.ZERO, 8)
		b.cyl(.34, .36, .08, trim, Vector3(0, .15, 0), Vector3.ZERO, 8)
		for x in [-.38, .38]:  # his legs, on both sides of the saddle
			b.limb(Vector3(x * .7, .05, .05), Vector3(x * 1.35, -.45, .2), .14, .11, cloth.darkened(.2))
			b.box(Vector3(.17, .15, .32), BLACK.lightened(.05), Vector3(x * 1.38, -.52, .26))
			b.ball(.17, cloth.lightened(.06), Vector3(x * .86, .72, 0), Vector3.ONE, 7)
		var cape: Color = {"conquest": Color(.55, .10, .14), "war": Color(.16, .10, .10)}.get(id, cloth)
		b.box(Vector3(.62, 1.05, .07), cape, Vector3(0, .25, -.42), Vector3(14, 0, 0)))
	_part(man, id, "head", Vector3(0, .82, 0), func(b: Bake) -> void: _rider_head(b, id, cloth, eye))
	for side in [-1, 1]:
		var hand := _part(man, id, "arm_l" if side < 0 else "arm_r", Vector3(.36 * side, .7, 0), func(b: Bake) -> void:
			b.limb(Vector3.ZERO, Vector3(0, -.55, 0), .11, .1, cloth.darkened(.08))
			b.ball(.09, BONE if id in ["famine", "pale_rider"] else trim, Vector3(0, -.6, 0), Vector3.ONE, 6))
		if side > 0 or id == "conquest":
			_part(hand, id, "held_l" if side < 0 else "held_r", Vector3(0, -.6, 0), func(b: Bake) -> void: _rider_arms(b, id, side))
	return r


static func _hoof(b: Bake, coat: Color, mane: Color) -> void:
	b.limb(Vector3.ZERO, Vector3(0, -.5, .04), .16, .1, coat)
	b.limb(Vector3(0, -.5, .04), Vector3(0, -.95, 0), .085, .075, coat.darkened(.1))
	b.cyl(.09, .12, .14, mane.darkened(.4), Vector3(0, -1.02, .02), Vector3.ZERO, 6)


static func _rider_head(b: Bake, id: String, cloth: Color, eye: Color) -> void:
	match id:
		"conquest", "war":
			var helm := Color(.86, .86, .90) if id == "conquest" else Color(.24, .08, .08)
			b.cyl(.22, .24, .42, helm, Vector3(0, .24, 0), Vector3.ZERO, 8)
			b.box(Vector3(.34, .07, .06), BLACK, Vector3(0, .27, .2))
			for x in [-.08, .08]:
				b.box(Vector3(.09, .035, .02), eye, Vector3(x, .27, .24), Vector3.ZERO, true)
			if id == "conquest":
				var gold := Color(.86, .66, .20)
				b.cyl(.27, .25, .1, gold, Vector3(0, .46, 0), Vector3.ZERO, 9)
				for i in 6:
					b.cyl(0, .06, .18, gold, Vector3(cos(TAU * i / 6) * .23, .58, sin(TAU * i / 6) * .23), Vector3.ZERO, 4)
			else:
				for x in [-1, 1]:
					b.limb(Vector3(.18 * x, .4, 0), Vector3(.42 * x, .5, 0), .08, .06, BONE, 5)
					b.limb(Vector3(.42 * x, .5, 0), Vector3(.52 * x, .74, .04), .06, .005, BONE, 5)
		_:
			_hood(b, cloth, .2)
			if id == "pale_rider":
				b.ball(.19, BONE, Vector3(0, .17, .22), Vector3(1, 1.15, .7), 8)
			for x in [-.075, .075]:
				b.ball(.03, eye, Vector3(x, .21, .35), Vector3.ONE, 5, true)


static func _rider_arms(b: Bake, id: String, side: int) -> void:
	var gold := Color(.80, .60, .20)
	match id:
		"conquest":
			if side < 0:  # the bow, upright when the arm is held ahead
				for s in [-1, 1]:
					b.limb(Vector3(0, -.08, 0), Vector3(0, .06, .5 * s), .035, .03, gold, 5)
					b.limb(Vector3(0, .06, .5 * s), Vector3(0, .24, .78 * s), .03, .012, gold, 5)
					b.limb(Vector3(0, .24, .78 * s), Vector3(0, .24, 0), .008, .008, Color.WHITE, 3)
			else:
				b.limb(Vector3(0, .2, 0), Vector3(0, -.75, 0), .015, .015, gold, 4)
		"war":
			b.limb(Vector3(0, .05, -.14), Vector3(0, -.05, .14), .04, .04, BLACK, 5)
			b.box(Vector3(.4, .06, .07), Color(.35, .33, .33), Vector3(0, -.08, .17))
			b.box(Vector3(.17, .05, 1.45), Color(.74, .75, .79), Vector3(0, -.3, .88), Vector3(17, 0, 0))
			b.box(Vector3(.05, .055, 1.4), Color(.95, .30, .15), Vector3(0, -.3, .88), Vector3(17, 0, 0), true)
		"famine":  # a pair of scales, hanging true when the arm is held ahead
			b.limb(Vector3(0, -.05, 0), Vector3(0, -.05, .5), .02, .02, gold, 4)
			b.limb(Vector3(-.42, -.05, .5), Vector3(.42, -.05, .5), .022, .022, gold, 4)
			for x in [-.42, .42]:
				for k in [-.12, .12]:
					b.limb(Vector3(x, -.05, .5), Vector3(x + k, -.05, .12), .008, .008, gold, 3)
				b.cyl(.17, .1, .06, gold, Vector3(x, -.05, .1), Vector3(-90, 0, 0), 8)
		"pale_rider":
			_scythe(b, Vector3.ZERO, Vector3(0, .54, .84))


static func merchant() -> Node3D:
	var b := Bake.new()
	var robe := Color(.17, .14, .19)
	b.cyl(.28, .62, 1.3, robe, Vector3(0, .65, 0), Vector3.ZERO, 7)
	b.ball(.42, robe.lightened(.06), Vector3(0, 1.55, -.03), Vector3(1, 1.15, 1), 8)
	b.ball(.33, BLACK, Vector3(0, 1.5, .14), Vector3(1, 1.1, .9), 8)
	b.cyl(.25, .25, .06, Color(.60, .44, .16), Vector3(0, 1.5, .44), Vector3(90, 0, 0), 10)
	b.box(Vector3(.13, .13, .05), BLACK, Vector3(0, 1.5, .455))
	b.box(Vector3(.06, .06, .03), Color(1, .35, .08), Vector3(0, 1.5, .48), Vector3.ZERO, true)
	b.box(Vector3(3.0, .1, .9), Color(.30, .17, .09), Vector3(0, .72, 1.05))
	b.box(Vector3(2.7, .42, .94), Color(.33, .05, .09), Vector3(0, .57, 1.05))
	for x in [-1.35, 1.35]:
		b.box(Vector3(.16, .7, .8), Color(.24, .13, .07), Vector3(x, .35, 1.05))
	for q in [[-1.0, 5], [-.7, 8], [-.42, 3], [1.0, 7], [.75, 2]]:
		for i in int(q[1]):
			b.cyl(.12, .12, .045, Color(.88, .68, .22).darkened(.12 * (i % 2)), Vector3(q[0], .79 + i * .05, 1.0 + .1 * sin(q[1])), Vector3.ZERO, 8)
	for i in 3:
		b.box(Vector3(.42, .06, .24), Color(.34, .48, .32).darkened(.1 * (i % 2)), Vector3(.2, .80 + i * .06, 1.05), Vector3(0, 8 - i * 9, 0))
	return b.node()
