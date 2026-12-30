class_name Maul
extends RefCounted
## How dogs and wolves attack, for the eye only: low on their legs, then the lunge with open jaws, then the bite: they
## hold on, brace their legs and shake their head from side to side until something tears off. The body turns against
## the head, a moment later, and the tail whips. It comes on top of the way they run (Actor), from the pose they show.

enum {CROUCH = 4, LUNGE = 5, BITE = 6}
const SHAKES := 5.5  ## a second, one side and back
const HOLD := .05  ## the jaws have closed: then it shakes
const TEAR := .47  ## and there it tears it off

var on: Actor
var flesh := true  ## what it bites bleeds (or else it's a machine)
var _f := 0
var _t := 0.0  ## since this pose began
var _torn := false
var _side := 0.0
var _k := {}  ## what moves -> where it is now
var _home := {}
var _tilt := randf_range(-.25, .25)


func _init(a: Actor) -> void:
	on = a
	for q in ["top", "head", "jaw", "tail", "leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		_home[q] = (a.parts[q] as Node3D).position


## not back to the way it runs yet
func busy() -> bool:
	return _f != 0 or float(_k.get("braced", 0.0)) > .02


## a value that goes to `to`, `hard` times a second
func _ease(what: String, to: float, hard: float, delta: float) -> float:
	_k[what] = lerpf(_k.get(what, 0.0), to, 1.0 - exp(-delta * hard))
	return _k[what]


func tick(delta: float, f: int) -> void:
	_t += delta
	if f != _f:
		_f = f
		_t = 0.0
		_torn = false
		if f == BITE:
			_tilt = randf_range(-.25, .25)
			_side = 0.0
	# how low, how far back, nose down, neck, jaws, front and hind legs, tail
	var low := 0.0
	var back := 0.0
	var nose := 0.0
	var neck := 0.0
	var gape := -1.0  # (as it runs)
	var fore := 0.0
	var hind := 0.0
	var tail := 0.0
	var hard := 14.0
	var braced := 0.0
	var yaw := 0.0
	var roll := 0.0
	var twist := 0.0
	match f:
		CROUCH:
			low = .11
			back = .10
			nose = .10
			neck = .22
			gape = .22 + .05 * sin(_t * 38.0)  # it growls
			fore = -.30
			hind = -.35
			tail = .35
			braced = 1.0
		LUNGE:
			low = -.16 * sin(clampf(_t / .30, 0.0, 1.0) * PI)
			back = -.10
			nose = -.16
			neck = -.30
			gape = .85
			fore = -.95
			hind = .85
			tail = .20
			hard = 26.0
			braced = 1.0
		BITE:
			var going := clampf((_t - HOLD) / .06, 0.0, 1.0) * (1.0 - clampf((_t - TEAR) / .05, 0.0, 1.0))
			var turn := (_t - HOLD) * TAU * SHAKES
			yaw = sin(turn) * 1.15 * going
			roll = (sin(turn - .7) * .75 + _tilt) * going
			twist = -sin(turn - 1.0) * .34 * going
			low = .07
			back = (.08 + .05 * absf(sin(turn))) * going  # it pulls, each time a little
			nose = .10
			neck = .32
			gape = .10
			fore = -.55
			hind = .30
			hard = 30.0
			braced = 1.0
			if _t > TEAR:  # torn off: the head goes up and aside with it
				neck = -.62
				yaw = .55 * signf(_tilt + .001)
				roll = -.35 * signf(_tilt + .001)
				back = .24
				nose = -.12
				gape = .30
			_blood(turn, going)
	var top := on.parts["top"] as Node3D
	var head := on.parts["head"] as Node3D
	var jaw := on.parts["jaw"] as Node3D
	var brace := _ease("braced", braced, 18.0, delta)
	low = _ease("low", low, hard, delta)
	back = _ease("back", back, hard, delta)
	top.position = Vector3(0, top.position.y - low, (_home["top"] as Vector3).z - back)
	top.rotation = Vector3(_ease("nose", nose, hard, delta), _ease("twist", twist, 45.0, delta), twist * .5)
	head.rotation = Vector3(_ease("neck", neck, hard, delta), _ease("yaw", yaw, 60.0, delta), _ease("roll", roll, 60.0, delta))
	# the jaw hangs from the head, though it's not one of its parts
	var open := jaw.rotation.x if gape < 0.0 else gape
	open = _ease("gape", open, 30.0 if f >= CROUCH else 14.0, delta)
	jaw.position = head.position + head.basis * ((_home["jaw"] as Vector3) - (_home["head"] as Vector3))
	jaw.basis = head.basis * Basis(Vector3.RIGHT, open)
	var tail_ := on.parts["tail"] as Node3D
	tail_.rotation.x = _ease("tail", tail, 12.0, delta)
	tail_.rotation.y = lerpf(tail_.rotation.y, -twist * 4.0, brace)
	var a := _ease("fore", fore - (back if f == BITE else 0.0), hard, delta)  # (as they give way, its paws stay)
	var b := _ease("hind", hind, hard, delta)
	for leg in [["leg_fl", a, .10], ["leg_fr", a, -.10], ["leg_bl", b, .08], ["leg_br", b, -.08]]:
		var n := on.parts[leg[0]] as Node3D
		n.rotation.x = lerpf(n.rotation.x, leg[1] + leg[2] * signf(_tilt) + twist * leg[2] * 6.0, brace)
		n.rotation.z = brace * leg[2] * 1.2  # apart, to hold on
		var at := _home[leg[0]] as Vector3  # its paw stays on the ground, unless it jumps
		var short := at.y * (1.0 - cos(n.rotation.x)) if f != LUNGE else 0.0
		n.position = at + Vector3(top.rotation.y * at.z, -short * brace - minf(low, 0.0) - top.rotation.x * at.z * .7, -back)


## each time the head turns back, some of it flies off that side; and more once it's torn
func _blood(turn: float, going: float) -> void:
	var side := signf(cos(turn))
	var tears := _t > TEAR and not _torn
	if (going < .6 or side == _side) and not tears:
		return
	_side = side
	_torn = _torn or tears
	var head := on.parts["head"] as Node3D
	var at := head.global_transform * Vector3(0, -.02, .40)
	var out := head.global_basis.x * (-side if not tears else signf(_tilt + .001)) + head.global_basis.z * .25
	var way := Vector2(out.x, out.z).normalized()
	if not flesh:
		on.view.fx.burst(at, way, 5 if tears else 2, Color(1, .8, .4), 4.0, .05, true)
		return
	on.view.fx.burst(at, way, 5 if tears else 3, Color(.50, .03, .03), 3.6, .055)
	if tears:  # a piece of it
		on.view.fx.burst(at, way, 2, Color(.40, .05, .04), 3.0, .14)
