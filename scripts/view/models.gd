class_name Models
extends RefCounted
## Every character and monster. The people, monsters and tools are scenes in assets/models (made by
## tools/models, see its README), cut into parts hung on their joints ("head", "arm_r", "leg_l", "shin_l"...)
## so Actor and Hero3D can move them; a few machines and props are drawn here, with Bake.
## They all face +Z. Their right is -X. Meshes are shared.

const DIR := "res://assets/models/%s.scn"

static var _parts: Dictionary = {}  ## "kind/part" -> ArrayMesh, for what's drawn here
static var _scenes: Dictionary = {}  ## name -> PackedScene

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
	"death": {"move": "float", "size": 1.25}, "dog": {"move": "run"}, "mutant": {"move": "run", "size": 1.3}, "ravener": {"move": "run", "size": 2.0}, "wolf": {"move": "run"},
	"pup": {"move": "run", "size": .7}, "rogue_wolf": {"move": "run"}, "baby": {"move": "run"}, "spitter": {"move": "run", "aim": true},
	"mimic": {"move": "run"}, "queen": {"move": "run", "aim": true}, "spider": {"move": "run"}, "drone": {"move": "still", "aim": true},
	"conquest": {"move": "ride", "aim": true}, "war": {"move": "ride", "aim": true}, "famine": {"move": "ride", "aim": true},
	"pale_rider": {"move": "ride", "aim": true}, "rogue_turret": {"move": "still"}, "rogue_mine": {"move": "still"},
}
## what a kind is drawn as, when it isn't its own model
const SAME := {"banshee_boss": "banshee", "prisoner_boss": "prisoner", "fury_baby": "baby", "mech_spider": "spider", "alpha": "wolf"}
const SIZES := {"banshee_boss": 1.5, "prisoner_boss": 1.6, "purple_boss": 1.45, "purple_clone": 1.0, "green_boss": 1.25, "white_boss": 1.25, "alpha": 1.55}

## the zombies aren't all alike (only for the eye: each player may see another one)
const ZOMBIES := ["zombie", "zombie_big", "zombie_medic"]

## kind -> pose (the number in Pose.frame) -> part -> how it's turned (radians) from the way it was modelled.
## "rest" is added all the time.
const POSES := {
	"zombie": {4: {"arm_r": Vector3(-1.6, 0, -.15), "arm_l": Vector3(-.5, 0, 0), "top": Vector3(-.22, 0, 0), "head": Vector3(-.2, 0, 0)}},
	"prisoner": {4: {"arm_r": Vector3(-2.1, 0, -.1), "top": Vector3(-.2, -.5, 0)}, 5: {"arm_r": Vector3(-.5, 0, .5), "top": Vector3(.4, .6, 0)}},
	"robot": {4: {"arm_r": Vector3(-.3, 0, 0)}, 5: {"arm_r": Vector3(-.45, 0, 0), "top": Vector3(-.1, 0, 0)}},
	"boss": {4: {"arm_l": Vector3(.3, 0, .4), "arm_r": Vector3(.3, 0, -.4), "top": Vector3(-.12, 0, 0)}, 5: {"arm_l": Vector3(-1.9, 0, .3), "arm_r": Vector3(-1.9, 0, -.3)}},
	"foreman": {4: {"arm_r": Vector3(-.12, 0, 0), "top": Vector3(-.06, 0, 0)}, 5: {"leg_r": Vector3(-1.0, 0, 0), "shin_r": Vector3(.9, 0, 0), "top": Vector3(-.15, 0, .12), "arm_l": Vector3(-.8, 0, .4)}},
	"patient": {4: {"top": Vector3(.25, 0, 0)}, 5: {"top": Vector3(.95, 0, 0), "head": Vector3(-.4, 0, 0)}, 6: {"top": Vector3(-.2, 0, -.18), "head": Vector3(0, 0, -.35)}},
	"screamer": {4: {"arm_l": Vector3(-.3, 0, 1.2), "arm_r": Vector3(-.3, 0, -1.2), "head": Vector3(-.4, 0, 0), "top": Vector3(-.12, 0, 0)}},
	"doctor": {4: {"arm_l": Vector3(-1.1, 0, -.1)}, 5: {"arm_r": Vector3(-1.4, 0, 0), "top": Vector3(-.15, 0, 0)}},
	"skeleton": {"rest": {"arm_l": Vector3(.6, 0, .15), "arm_r": Vector3(.7, 0, -.1)}, 4: {"arm_l": Vector3(-.6, 0, -.15), "arm_r": Vector3(-.7, 0, .1)},
		5: {"arm_l": Vector3(-.6, 0, -.15), "arm_r": Vector3(-.5, 0, -.6)}},
	"skeleton_mage": {4: {"arm_r": Vector3(-.5, 0, 0), "arm_l": Vector3(-.9, 0, 0)}},
	"lich": {4: {"arm_r": Vector3(-.5, 0, 0), "arm_l": Vector3(-1.0, 0, .4), "top": Vector3(-.12, 0, 0)}},
	"wraith": {4: {"arm_l": Vector3(-.8, 0, -.2), "arm_r": Vector3(-.8, 0, .2), "top": Vector3(.3, 0, 0)}},
	"banshee": {4: {"arm_l": Vector3(-.5, 0, .5), "arm_r": Vector3(-.5, 0, -.5), "head": Vector3(-.4, 0, 0)}},
	"death": {4: {"arm_r": Vector3(-1.1, 0, -.1), "arm_l": Vector3(-.8, 0, 0), "top": Vector3(-.2, -.4, 0)}, 5: {"arm_r": Vector3(.2, 0, .8), "top": Vector3(.35, .7, 0)},
		6: {"top": Vector3(.8, 0, 0), "arm_r": Vector3(.6, 0, 0), "head": Vector3(.4, 0, 0)}},
	"spitter": {4: {"head": Vector3(-.6, 0, 0), "top": Vector3(-.25, 0, 0)}},
	"ravener": {4: {"top": Vector3(.16, 0, 0), "head": Vector3(-.35, 0, 0)}, 5: {"top": Vector3(-.3, 0, 0), "head": Vector3(-.3, 0, 0)},
		6: {"top": Vector3(.12, 0, 0), "head": Vector3(.25, 0, .3)}},
	"queen": {4: {"head": Vector3(-.5, 0, 0)}, 5: {"top": Vector3(-.4, 0, 0), "head": Vector3(-.2, 0, 0)}},
	"mimic": {1: {"lid": Vector3(-.7, 0, 0)}, 6: {"lid": Vector3(-1.1, 0, 0), "top": Vector3(-.3, 0, 0)}},
	"drone": {4: {"top": Vector3(.25, 0, 0)}},
	"conquest": {4: {"arm_l": Vector3(-.25, 0, 0), "arm_r": Vector3(-.3, 0, -.4), "man": Vector3(0, -.25, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
	"war": {4: {"arm_r": Vector3(-1.3, 0, -.2), "man": Vector3(-.15, -.4, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
	"famine": {4: {"arm_r": Vector3(-.6, 0, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
	"pale_rider": {4: {"arm_r": Vector3(-1.0, 0, -.3), "man": Vector3(-.1, -.5, 0)}, 5: {"horse": Vector3(-.5, 0, 0)}},
}

const HEROES := ["red", "green", "white", "purple", "gold"]


## a model from assets/models, its materials set the first time
static func _load(id: String) -> Node3D:
	if _scenes.has(id):
		return (_scenes[id] as PackedScene).instantiate()
	var scene := load(DIR % id) as PackedScene
	_scenes[id] = scene
	var r := scene.instantiate() as Node3D
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var mesh := m.mesh as ArrayMesh
		for i in mesh.get_surface_count():
			if id.begins_with("tool_") and mesh.surface_get_name(i) == "thing":
				mesh.surface_set_name(i, "steel")
			mesh.surface_set_material(i, Bake.mat(mesh.surface_get_name(i)))
	return r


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
		"zombie":
			r = _load(ZOMBIES[randi() % ZOMBIES.size()])
		"pup":
			r = _load("wolf")
		"rogue_turret":
			r = turret(true)
		"rogue_mine":
			r = mine(true)
		"lich":
			r = _load("lich")
			_part(r, "lich", "blink", Vector3(0, .95, 0), func(b: Bake) -> void:  # what's left of him while he vanishes
				b.ball(.3, Color(.65, .35, .95), Vector3.ZERO, Vector3(1, 1.3, 1), 9, true)
				for i in 3:
					b.hoop(.42 + i * .14, .02, Color(.55, .28, .85), Vector3.ZERO, Vector2(1, 1.45), 14, true))
		_:
			r = _load(id if KINDS.has(id) else "zombie")
	r.scale = Vector3.ONE * float(SIZES.get(kind, (KINDS.get(id, {}) as Dictionary).get("size", 1.0)))
	return r


# ------------------------------------------------------------------ figures that never move
## How a body lies: the angles of its parts (degrees), and which side is up (-90: on its back, 90: face down)
const LYING := [
	{"up": -90, "arm_l": Vector3(75, 0, 35), "arm_r": Vector3(75, 0, -80), "leg_l": Vector3(0, 0, 14), "leg_r": Vector3(0, 0, -6), "shin_r": Vector3(8, 0, 0), "head": Vector3(0, 40, 0)},
	{"up": 90, "arm_l": Vector3(-80, 0, -30), "arm_r": Vector3(78, 0, -30), "leg_l": Vector3(0, 0, 8), "leg_r": Vector3(-6, 0, -26), "shin_r": Vector3(0, 0, 40), "head": Vector3(0, 65, 0)},
	{"up": -90, "arm_l": Vector3(-70, 0, 40), "arm_r": Vector3(75, 0, -20), "leg_l": Vector3(-30, 0, 28), "shin_l": Vector3(62, 0, 0), "leg_r": Vector3(0, 0, -4), "head": Vector3(0, -50, 0), "top": Vector3(0, 0, 8)},
	{"up": 90, "arm_l": Vector3(-75, 0, 35), "arm_r": Vector3(-80, 0, 15), "leg_l": Vector3(0, 0, 22), "leg_r": Vector3(0, 0, -5), "head": Vector3(0, -70, 0), "top": Vector3(0, 0, -10)},
]
static var _figures: Dictionary = {}


## A character of assets/models as a piece of decor, standing on the floor, to merge into another Bake. `only`:
## that part alone. `tint`: its colours times this one
static func figure(id: String, pose: Dictionary = {}, tint: Color = Color.WHITE, only: String = "") -> Bake:
	var key := str(id, pose, tint, only)
	if _figures.has(key):
		return _figures[key]
	var root := _load(id)
	for part: String in pose:
		if part != "up" and root.find_child(part, true, false):
			(root.find_child(part, true, false) as Node3D).rotation_degrees = pose[part]
	var b := Bake.new()
	var lie := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pose.get("up", 0))), Vector3.ZERO)
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if (only == "") == (m.name == "pile") or (only != "" and m.name != only):
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		xf = lie * xf
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var eyes := (m.mesh as ArrayMesh).surface_get_name(i) == "glow"  # out, now
			for k in v.size():
				c[k] = BLACK if eyes else c[k] * tint
			var uv := PackedVector2Array()
			uv.resize(v.size())
			b._v[0].append_array(v)
			b._n[0].append_array(Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			b._c[0].append_array(c)
			b._u[0].append_array(uv)
	root.free()
	var box := AABB(b._v[0][0], Vector3.ZERO)
	for v: Vector3 in b._v[0]:
		box = box.expand(v)
	var mid := box.get_center() if pose.has("up") else Vector3.ZERO  # lying: around its middle
	b._v[0] = Transform3D(Basis.IDENTITY, -Vector3(mid.x, box.position.y, mid.z)) * (b._v[0] as PackedVector3Array)
	_figures[key] = b
	return b


# ------------------------------------------------------------------ the players
## Their arms are loose pieces Hero3D lays from joint to joint. The model's meta says where the shoulders
## are ("sh_l", from "top") and how long each piece is ("len_upper_l"). "gun" is the pivot of what he holds
static func hero(who: String) -> Node3D:
	var r := _load("hero_" + who)
	_pivot(r.get_node("top"), "gun", Vector3(-.08, .24, .42))
	return r


## a tool, by its "icon" in Game's tables. It points at +Z; the right hand holds it at its origin
static func tool(icon: int) -> Dictionary:
	# [name, left hand, where shots leave it]
	match icon:
		0:
			return {"id": "pistol", "l": Vector3(.05, -.04, .06), "tip": .44}
		1:
			return {"id": "shotgun", "l": Vector3(0, .0, .44), "tip": .88}
		2:
			return {"id": "grapple", "l": Vector3(.02, 0, .30), "tip": .66}
		3:
			return {"id": "grenade", "l": Vector3(.14, .05, .10), "tip": .12}
		4:
			return {"id": "chainsaw", "l": Vector3(.04, .20, .30), "tip": 1.2}
		5:
			return {"id": "syringe", "l": Vector3(.12, -.05, .14), "tip": .46}
		6:
			return {"id": "shocker", "l": Vector3(.05, -.02, .22), "tip": .46}
		7:
			return {"id": "vacuum", "l": Vector3(.05, -.03, .26), "tip": .54}
		10:
			return {"id": "net", "l": Vector3(.16, 0, .10), "tip": .25}
		18:
			return {"id": "eagle", "l": Vector3(.02, 0, .40), "tip": 1.26}
		20:
			return {"id": "machinegun", "l": Vector3(.03, .02, .34), "tip": .82}
		15:
			return {"id": "saber", "l": Vector3(.03, 0, -.12), "tip": 1.15}
		21:
			return {"id": "shackle", "l": Vector3(.05, -.03, .20), "tip": .76}
		22:
			return {"id": "medkit", "l": Vector3(.40, 0, .02), "tip": .3}
		23:
			return {"id": "ammo", "l": Vector3(.36, 0, .02), "tip": .3}
		24, 25, 26:
			return {"id": "forge", "l": Vector3(.03, 0, -.10), "tip": .5}
	return {"id": "none", "l": Vector3(.42, .02, .0), "tip": .3}  # bare hands


static func tool_mesh(root: Node3D, t: Dictionary) -> void:
	if t["id"] in ["medkit", "ammo"]:  # what he's making, between his hands
		var m := MeshInstance3D.new()
		m.name = "body"
		m.mesh = Props3D.medpack() if t["id"] == "medkit" else Props3D.ammo()
		m.scale = Vector3.ONE * .72
		m.position = Vector3(.19, -.08, .06)
		root.add_child(m)
	elif t["id"] != "none":
		root.add_child(_load("tool_" + str(t["id"])))
		_cut(root.get_child(-1), str(t["id"]))


## The pieces of a tool that move or come off (Hero3D, Moves): cut out of its model by where they are
const PARTS := {"pistol": "slide", "shotgun": "pump", "machinegun": "mag", "eagle": "mag", "syringe": "plunger", "shackle": "lead", "grapple": "lead"}
## how far the moving one goes back
const TRAVEL := {"slide": Vector3(0, 0, -.085), "pump": Vector3(0, 0, -.14), "bolt": Vector3(0, 0, -.14), "plunger": Vector3(0, 0, .11)}
static var _cuts: Dictionary = {}  ## tool -> [what's left of it, the piece]


static func _in_part(id: String, c: Vector3, color: Color) -> bool:
	match id:
		"pistol":
			return c.y > .015 and c.z > -.03
		"shotgun":
			return c.z > .33 and color.r > color.b * 1.6
		"machinegun":
			return Vector2(c.z - .06, c.y + .10).length() < .122 and c.y < .02 and absf(c.x) < .12 and color.r < .2
		"eagle":
			return c.y < -.012 and c.z > .05 and c.z < .20
		"syringe":
			return c.z < -.092
		"shackle":
			return c.z > .255
		"grapple":
			return c.z > .50
	return false


static func _cut(tool_root: Node3D, id: String) -> void:
	if not PARTS.has(id):
		return
	var whole := tool_root.get_node("body") as MeshInstance3D
	if not _cuts.has(id):
		var out := [ArrayMesh.new(), ArrayMesh.new()]
		for s in whole.mesh.get_surface_count():
			var a := whole.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var split := [PackedInt32Array(), PackedInt32Array()]
			for i in range(0, order.size(), 3):
				var mid := (v[order[i]] + v[order[i + 1]] + v[order[i + 2]]) / 3.0
				var side := int(_in_part(id, mid, a[Mesh.ARRAY_COLOR][order[i]]))
				split[side].append_array(order.slice(i, i + 3))
			for side in 2:
				if (split[side] as PackedInt32Array).is_empty():
					continue
				var piece := []
				piece.resize(Mesh.ARRAY_MAX)
				for kind in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
					var from: Variant = a[kind]
					var to: Variant = from.duplicate()
					to.resize(split[side].size())
					for k in split[side].size():
						to[k] = from[split[side][k]]
					piece[kind] = to
				var m: ArrayMesh = out[side]
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece)
				var look := (whole.mesh as ArrayMesh).surface_get_name(s)
				m.surface_set_name(m.get_surface_count() - 1, look)
				m.surface_set_material(m.get_surface_count() - 1, Bake.mat(look))
		_cuts[id] = out
	whole.mesh = _cuts[id][0]
	var piece := MeshInstance3D.new()
	piece.name = PARTS[id]
	piece.mesh = _cuts[id][1]
	tool_root.add_child(piece)
	if id == "eagle":
		_part(tool_root, "eagle", "bolt", Vector3.ZERO, func(b: Bake) -> void:
			b.limb(Vector3(-.03, .07, .10), Vector3(-.11, .05, .09), .014, .012, STEEL, 5)
			b.ball(.024, BLACK, Vector3(-.12, .048, .09), Vector3.ONE, 5))


## what his left hand brings to a tool being reloaded
static func round_for(id: String) -> Mesh:
	if id in ["machinegun", "eagle"]:
		return _cuts[id][1]
	if not _parts.has("round/" + id):
		var b := Bake.new()
		if id == "shotgun":
			b.cyl(.042, .042, .13, Color(.80, .13, .10), Vector3(0, 0, .03), Vector3(90, 0, 0), 7)
			b.cyl(.045, .045, .045, Color(.92, .72, .28), Vector3(0, 0, -.055), Vector3(90, 0, 0), 7)
		else:
			b.box(Vector3(.07, .24, .10), Color(.17, .17, .20), Vector3.ZERO)
			b.box(Vector3(.05, .05, .08), Color(.92, .72, .28), Vector3(0, .13, 0))
		_parts["round/" + id] = b.mesh()
	return _parts["round/" + id]


# ------------------------------------------------------------------ White's creations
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


# ------------------------------------------------------------------ props that look like, or come from, a monster
## the Prisoner's cleaver, once thrown
static func cleaver(b: Bake, at: Vector3) -> void:
	var blade := Color(.55, .57, .60)
	b.limb(at + Vector3(0, .16, -.12), at + Vector3(0, -.2, .02), .045, .045, Color(.25, .15, .09), 6)
	b.box(Vector3(.05, .78, .46), blade, at + Vector3(0, -.58, .16))
	b.box(Vector3(.03, .78, .06), blade.lightened(.4), at + Vector3(0, -.58, .41))
	b.box(Vector3(.056, .2, .2), BLOOD, at + Vector3(0, -.72, .26))


## a crate. The mimic is one until someone comes close: its model has the same size and colours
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


## the devil deal merchant behind his stall
static func merchant() -> Node3D:
	var b := Bake.new()
	b.box(Vector3(3.0, .1, .9), Color(.30, .17, .09), Vector3(0, .72, 1.05))
	b.box(Vector3(2.7, .42, .94), Color(.33, .05, .09), Vector3(0, .57, 1.05))
	for x in [-1.35, 1.35]:
		b.box(Vector3(.16, .7, .8), Color(.24, .13, .07), Vector3(x, .35, 1.05))
	for q in [[-1.0, 5], [-.7, 8], [-.42, 3], [1.0, 7], [.75, 2]]:
		for i in int(q[1]):
			b.cyl(.12, .12, .045, Color(.88, .68, .22).darkened(.12 * (i % 2)), Vector3(q[0], .79 + i * .05, 1.0 + .1 * sin(q[1])), Vector3.ZERO, 8)
	for i in 3:
		b.box(Vector3(.42, .06, .24), Color(.34, .48, .32).darkened(.1 * (i % 2)), Vector3(.2, .80 + i * .06, 1.05), Vector3(0, 8 - i * 9, 0))
	var stall := b.node()
	stall.add_child(_load("monk"))
	return stall
