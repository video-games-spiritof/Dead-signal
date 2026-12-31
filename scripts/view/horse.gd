class_name Horse
extends RefCounted
## How a rider's horse moves, for the eye only: it walks, trots and gallops on its own bones (tools/models/horse.py). Each
## hoof is given a place on the ground, and the leg bends to reach it: knees forward, hocks backward. The faster it goes, the
## longer and the lower its strides, and the more its back rocks. Rearing, it stands on its hind legs and paws the air.
## It also breathes, nods, swings its tail, and carries the end of its rider's cape.

const LEGS := {  # its bones from the top, and how far each joint folds for the same bend (a hind leg folds both ways at once)
	"fl": ["f1l", "f2l", "f3l"], "fr": ["f1r", "f2r", "f3r"], "bl": ["b1l", "b2l", "b3l", "b4l"], "br": ["b1r", "b2r", "b3r", "b4r"],
}
## when each hoof lands, as a part of the stride
const WALK := {"bl": 0.0, "fl": .25, "br": .5, "fr": .75}
const TROT := {"bl": 0.0, "fr": 0.0, "br": .5, "fl": .5}
const GALLOP := {"bl": 0.0, "br": .12, "fl": .50, "fr": .64}

var _sk: Skeleton3D
var _node: Node3D  ## the whole horse, rider included: it rocks and rears
var _home := Vector3.ZERO
var _legs: Array = []
var _ph := randf()
var _t := randf() * 20.0
var _go := 0.0  ## 0 at rest, 1 moving
var _run := 0.0  ## 0 trot, 1 gallop
var _slow := 1.0  ## 1 walk, 0 trot
var _swing := [0.0, 0.0]  ## what hangs lags behind: sideways, and how fast that changes
var _stream := 0.0  ## and is lifted by the wind
var _head: Node3D  ## the rider's: his long hair goes with it
var _head_was := Transform3D.IDENTITY


func _init(a: Actor) -> void:
	_node = a.parts["horse"]
	_sk = a.parts["bones"]
	_home = _node.position
	_head = a.parts.get("head")
	_head_was = _seen(_head) if _head else Transform3D.IDENTITY
	for m: MeshInstance3D in _sk.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0
	for k: String in LEGS:
		var ids := []
		var at: Array[Vector2] = []  # the joints seen from the side: x ahead, y up
		for b: String in LEGS[k]:
			var i := _sk.find_bone(b)
			ids.append(i)
			var p := _sk.get_bone_global_rest(i).origin
			at.append(Vector2(p.z, p.y))
		var len: Array[Vector2] = []
		for i in at.size() - 1:
			len.append(at[i + 1] - at[i])
		_legs.append({"name": k, "ids": ids, "top": at[0], "foot": at[-1], "len": len, "hind": k[0] == "b"})


## turns a side view of a leg: a positive angle sends its end backward
static func _turn(v: Vector2, a: float) -> Vector2:
	return Vector2(v.x * cos(a) + v.y * sin(a), v.y * cos(a) - v.x * sin(a))


## where the end of a leg is, from its top, when it's bent that much
static func _reach(leg: Dictionary, bend: float) -> Vector2:
	var l: Array = leg["len"]
	if leg["hind"]:
		return l[0] + _turn(l[1], bend * .9) + _turn(l[2], bend * .9 - bend * 1.15)
	return l[0] + _turn(l[1], bend)


## where a part of the rider is, for the bones
func _seen(n: Node3D) -> Transform3D:
	var at := n.transform
	while n.get_parent() != _sk.get_parent():
		n = n.get_parent() as Node3D
		at = n.transform * at
	return _sk.transform.affine_inverse() * at


func tick(delta: float, speed: float, turn: float, rear: float) -> void:
	_t += delta
	var quick := 1.0 - exp(-delta * 8.0)
	_go = lerpf(_go, clampf(speed / .8, 0.0, 1.0), quick)
	_run = lerpf(_run, smoothstep(5.0, 8.0, speed), quick)
	_slow = lerpf(_slow, 1.0 - smoothstep(1.2, 2.4, speed), quick)
	# half of what a hoof covers on the ground, how long it stays there, and the pace that goes with it
	var half := lerpf(clampf(.24 + speed * .06, .26, .46), .60, _run)
	var down := lerpf(lerpf(.48, .62, _slow), .30, _run)
	_ph = fposmod(_ph + delta * minf(speed * down / (2.0 * half), lerpf(2.2, 3.1, _run)), 1.0)
	var beat := TAU * _ph
	var still := 1.0 - _go
	# the back: two bounces a stride at the trot, one long rock at the gallop
	var up := _go * (lerpf(lerpf(.030, .014, _slow) * cos(beat * 2.0), .085 * sin(beat - .6), _run) - lerpf(.035, .11, _run)) + still * .006 * sin(_t * 1.6)
	var rock := _go * _run * .095 * sin(beat + .9)
	up *= 1.0 - rear
	rock *= 1.0 - rear
	_node.position = _home + Vector3(0, up, 0)
	_node.rotation.x += rock
	var tilt := _node.rotation.x
	for leg: Dictionary in _legs:
		_step(leg, half, down, tilt, up, rear)
	# the neck keeps the head level, and nods with the stride
	var nod := _go * lerpf(.05 * sin(beat * 2.0 + .5), .13 * sin(beat - .5), _run) + still * .025 * sin(_t * .8)
	var ahead := .30 * _run * _go  # stretched out at the gallop
	_bone("neck", Vector3(nod * .6 + ahead * .6 + rear * -.12, 0, 0))
	_bone("neck2", Vector3(nod * .5 + ahead * .5 + rear * .10 - tilt * .3, .06 * sin(_t * .5) * still, 0))
	_bone("head", Vector3(-nod * .7 - ahead * .9 + rear * .45, .08 * sin(_t * .5 - .4) * still, 0))
	_hang(delta, speed, turn, rear)


func _step(leg: Dictionary, half: float, down: float, tilt: float, up: float, rear: float) -> void:
	var k: String = leg["name"]
	var land := lerpf(lerpf(float(TROT[k]), float(WALK[k]), _slow), float(GALLOP[k]), _run)
	var p := fposmod(_ph - land, 1.0)
	var foot: Vector2 = leg["foot"]
	var lift := 0.0
	var curl := 0.0  # of the hoof, when it leaves the ground
	if p < down:  # on the ground: it goes back as the horse goes ahead
		foot.x += lerpf(half, -half, p / down) * _go
	else:
		var q := (p - down) / (1.0 - down)
		foot.x += lerpf(-half, half, smoothstep(0.0, 1.0, q)) * _go
		lift = sin(PI * pow(q, .8)) * lerpf(.17 if leg["hind"] else .22, .34, _run) * _go
		curl = sin(PI * minf(1.0, q * 1.25)) * lerpf(.9, 1.5, _run) * _go
	foot.y += lift
	# where that is for the horse, that rocks
	var pivot := Vector2(_home.z, _home.y)
	var to := _turn(foot + pivot - pivot - Vector2(0, up), -tilt) - (leg["top"] as Vector2)
	var low := -.45 if leg["hind"] else 0.0
	var high := 1.5 if leg["hind"] else 2.3
	var far := to.length()
	for i in 12:  # the more it's bent, the shorter it is
		var mid := (low + high) * .5
		if _reach(leg, mid).length() > far:
			low = mid
		else:
			high = mid
	var bend := low
	var end := _reach(leg, bend)
	var a := end.angle_to(to) * -1.0
	var hoof := curl - tilt
	if rear > .01 and not leg["hind"]:  # it paws the air
		var w := sin(_t * 8.0 + (0.0 if k == "fl" else 2.2))
		a = lerp_angle(a, -.95 + .28 * w, rear)
		bend = lerpf(bend, 1.55 - .45 * w, rear)
		hoof = lerpf(hoof, a + bend + .5, rear)
	var ids: Array = leg["ids"]
	var bends := [a, bend * .9, -bend * 1.15] if leg["hind"] else [a, bend]
	var sum := 0.0
	for i in bends.size():
		_sk.set_bone_pose_rotation(ids[i], Quaternion(Vector3.RIGHT, bends[i]))
		sum += bends[i]
	_sk.set_bone_pose_rotation(ids[-1], Quaternion(Vector3.RIGHT, wrapf(hoof - sum, -PI, PI)))


func _bone(b: String, turn: Vector3) -> void:
	_sk.set_bone_pose_rotation(_sk.find_bone(b), Quaternion.from_euler(turn))


## long hair: its roots go with the head, the rest lies on the cape, lags behind when he turns, and flies when he rides fast
func _hair(side: float, wave: float, late: float) -> void:
	var i := _sk.find_bone("hair")
	if i < 0 or _head == null:
		return
	var gone := _seen(_head) * _head_was.affine_inverse()
	var at := _sk.get_bone_global_rest(0).affine_inverse() * gone * _sk.get_bone_global_rest(i)
	_sk.set_bone_pose_position(i, at.origin)
	_sk.set_bone_pose_rotation(i, at.basis.get_rotation_quaternion())
	var turned := gone.basis.get_euler()
	_bone("hair2", Vector3(maxf(0.0, -turned.x) * .8 + .16 * _stream + .03 * wave * _stream, -turned.y * .6 + side * .15, side * .25))
	_bone("hair3", Vector3(.02 + .34 * _stream + (.015 + .12 * _stream) * late, -turned.y * .3 + side * .25, side * .35))


## the tail and the end of the cape: they stay behind when it turns, and fly when it runs
func _hang(delta: float, speed: float, turn: float, rear: float) -> void:
	var d := minf(delta, .05)
	_swing[1] += (-_swing[0] * 60.0 - _swing[1] * 6.0 - turn * 9.0) * d
	_swing[0] = clampf(_swing[0] + _swing[1] * d, -.6, .6)
	_stream = lerpf(_stream, clampf(speed / 14.0, 0.0, 1.0), 1.0 - exp(-delta * 4.0))
	var side: float = _swing[0]
	var wave := sin(_t * (2.0 + 9.0 * _stream))
	var late := sin(_t * (2.0 + 9.0 * _stream) - 1.1)
	_bone("tail1", Vector3(.10 + .75 * _stream + .10 * _go + rear * .25, 0, side * .5 + .05 * sin(_t * 1.1)))
	_bone("tail2", Vector3(.22 * _stream + .10 * wave * (.3 + _stream), 0, side * .6 + .08 * sin(_t * 1.1 - .7)))
	_bone("tail3", Vector3(-.10 * _stream + .16 * late * (.3 + _stream), 0, side * .6 + .10 * sin(_t * 1.1 - 1.4)))
	_bone("cape1", Vector3(.08 * _stream, 0, side * .10))
	_bone("cape2", Vector3(.26 * _stream + .04 * wave * _stream, side * .15, side * .25))
	_bone("cape3", Vector3(.62 * _stream + (.03 + .16 * _stream) * late, side * .20, side * .40))
	_hair(side, wave, late)
