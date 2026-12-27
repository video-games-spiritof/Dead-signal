class_name Moves
extends RefCounted
## What the survivors do with their hands: each motion is a few key poses, and Hero3D glides from one to the next,
## whatever the frame rate. A key is [when (0 the start .. 1 the end), what differs from just holding the tool]:
##   p, r  the tool: moved (tiles), turned (radians: x < 0 its tip goes up, y > 0 to his left)
##   t     his chest, head and arms together: x leans forward, y turns to his left
##   b     his whole body turned
##   m     his left hand, from where it holds the tool; q: his right hand, the same
##   l     his left hand somewhere else (from his hips), lw: how much (0 .. 1)
##   s     the tool's moving part (Models.TRAVEL), 1: all the way back
##   j     how much it shakes
##   v     1: he has a magazine, a shell... in his left hand, o: the tool has lost that part. e: what happens then
##         ("casing", "drop", "spark"). These three don't glide.
## Durations are in LEN; a reload lasts as long as the game says.

const BELT := Vector3(.38, -.10, .16)
const GLIDE := ["p", "r", "t", "b", "m", "q", "l", "lw", "s", "j"]
const ZERO := {"p": Vector3.ZERO, "r": Vector3.ZERO, "t": Vector3.ZERO, "b": 0.0, "m": Vector3.ZERO, "q": Vector3.ZERO, "l": BELT, "lw": 0.0,
	"s": 0.0, "j": 0.0, "v": 0, "o": 0}

const LEN := {"fire0": .30, "fire1": .66, "fire20": .12, "fire18": .82, "fire2": .5, "throw": .5, "slash_a": .60, "slash_b": .60, "spin": .62,
	"inject": .95, "burst": .5, "suck": .95, "cast": .7, "sign": .7, "chain": .55, "draw": .24}

const TILT := {"p": Vector3(.04, .19, -.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.55, -.15, .55)}

const KEYS := {
	# ---------------------------------------------------------------- pistol
	"fire0": [[0, {}], [.13, {"p": Vector3(0, .02, -.08), "r": Vector3(-.34, 0, 0), "t": Vector3(-.05, 0, 0), "s": 1.0, "e": "casing"}],
		[.36, {"p": Vector3(0, .01, -.03), "r": Vector3(-.17, 0, 0)}], [1, {}]],
	"reload0": [[0, {}], [.10, TILT], [.17, {"p": Vector3(0.04, 0.21, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.70, -.15, .55), "e": "drop"}],
		[.32, {"p": Vector3(0.04, 0.19, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.55, -.15, .55), "lw": 1.0}],
		[.38, {"p": Vector3(0.04, 0.19, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.55, -.15, .55), "lw": 1.0, "v": 1}],
		[.52, {"p": Vector3(0.04, 0.19, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.55, -.15, .55), "m": Vector3(-.05, -.26, -.06), "v": 1}],
		[.60, {"p": Vector3(0.04, 0.24, -0.07), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.72, -.15, .5), "m": Vector3(-.05, -.10, -.06)}],
		[.70, {"p": Vector3(.02, .05, -.04), "r": Vector3(-.12, .1, -.2), "m": Vector3(-.05, .15, .08)}],
		[.78, {"p": Vector3(.02, .05, -.02), "r": Vector3(-.12, .1, -.2), "m": Vector3(-.05, .15, 0), "s": 1.0}],
		[.86, {"p": Vector3(.02, .03, 0), "r": Vector3(-.05, .05, -.1), "m": Vector3(0, .1, 0)}], [1, {}]],
	# ---------------------------------------------------------------- shotgun: the shot, then the pump
	"fire1": [[0, {}], [.07, {"p": Vector3(0, .04, -.17), "r": Vector3(-.46, 0, 0), "t": Vector3(-.13, 0, 0)}],
		[.28, {"p": Vector3(0, .01, -.04), "r": Vector3(-.12, 0, 0)}], [.40, {"r": Vector3(-.10, 0, .14)}],
		[.54, {"p": Vector3(0, -.03, -.02), "r": Vector3(-.16, 0, .18), "m": Vector3(0, 0, -.14), "s": 1.0, "e": "casing"}],
		[.70, {"p": Vector3(0, -.01, .03), "r": Vector3(-.04, 0, .06)}], [1, {}]],
	# ---------------------------------------------------------------- machine gun: the drum
	"fire20": [[0, {}], [.3, {"p": Vector3(0, .006, -.05), "r": Vector3(-.055, 0, 0), "t": Vector3(-.02, 0, 0), "j": .5, "e": "casing"}], [1, {}]],
	"reload20": [[0, {}], [.08, {"p": Vector3(0.05, 0.20, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.35, 0, .65)}],
		[.18, {"p": Vector3(0.05, 0.20, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.35, 0, .65), "m": Vector3(.02, -.17, -.28)}],
		[.22, {"p": Vector3(0.05, 0.22, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.42, 0, .65), "m": Vector3(.04, -.24, -.28), "v": 1, "o": 1}],
		[.33, {"p": Vector3(0.05, 0.20, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.35, 0, .65), "l": Vector3(.66, .16, .30), "lw": 1.0, "o": 1, "e": "drop"}],
		[.45, {"p": Vector3(0.05, 0.20, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.35, 0, .65), "lw": 1.0, "o": 1}],
		[.49, {"p": Vector3(0.05, 0.20, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.35, 0, .65), "lw": 1.0, "o": 1, "v": 1}],
		[.62, {"p": Vector3(0.05, 0.20, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.35, 0, .65), "m": Vector3(.04, -.27, -.28), "o": 1, "v": 1}],
		[.69, {"p": Vector3(0.05, 0.25, -0.04), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.48, 0, .6), "m": Vector3(.02, -.17, -.28)}],
		[.78, {"p": Vector3(.02, .04, -.02), "r": Vector3(-.1, 0, -.12), "m": Vector3(.06, .07, -.16)}],
		[.86, {"p": Vector3(.02, .04, -.05), "r": Vector3(-.16, 0, -.12), "m": Vector3(.06, .07, -.30)}],
		[.92, {"p": Vector3(0, .02, 0), "r": Vector3(-.03, 0, 0), "m": Vector3(.04, .05, -.14)}], [1, {}]],
	# ---------------------------------------------------------------- the Eagle: a hard kick, then the bolt
	"fire18": [[0, {}], [.05, {"p": Vector3(0, .05, -.20), "r": Vector3(-.44, 0, 0), "t": Vector3(-.18, 0, 0)}],
		[.26, {"p": Vector3(0, .02, -.05), "r": Vector3(-.12, 0, 0)}], [.40, {"r": Vector3(-.10, 0, .22), "q": Vector3(-.08, .09, .10)}],
		[.54, {"p": Vector3(0, 0, -.03), "r": Vector3(-.15, 0, .28), "q": Vector3(-.08, .09, -.04), "s": 1.0, "e": "casing"}],
		[.70, {"p": Vector3(0, 0, .02), "r": Vector3(-.06, 0, .16), "q": Vector3(-.08, .09, .10)}], [.84, {"r": Vector3(-.02, 0, .04)}], [1, {}]],
	"reload18": [[0, {}], [.08, {"p": Vector3(0.04, 0.18, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.4, 0, .5)}],
		[.18, {"p": Vector3(0.04, 0.18, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.4, 0, .5), "m": Vector3(-.02, -.12, -.28)}],
		[.22, {"p": Vector3(0.04, 0.20, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.46, 0, .5), "m": Vector3(-.02, -.20, -.28), "v": 1, "o": 1}],
		[.32, {"p": Vector3(0.04, 0.18, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.4, 0, .5), "l": Vector3(.66, .14, .28), "lw": 1.0, "o": 1, "e": "drop"}],
		[.42, {"p": Vector3(0.04, 0.18, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.4, 0, .5), "lw": 1.0, "o": 1}],
		[.46, {"p": Vector3(0.04, 0.18, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.4, 0, .5), "lw": 1.0, "o": 1, "v": 1}],
		[.58, {"p": Vector3(0.04, 0.18, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.4, 0, .5), "m": Vector3(-.02, -.22, -.28), "o": 1, "v": 1}],
		[.64, {"p": Vector3(0.04, 0.23, -0.06), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.5, 0, .45), "m": Vector3(-.02, -.12, -.28)}],
		[.74, {"r": Vector3(-.10, 0, .22), "q": Vector3(-.08, .09, .10)}],
		[.82, {"p": Vector3(0, 0, -.03), "r": Vector3(-.15, 0, .28), "q": Vector3(-.08, .09, -.04), "s": 1.0}],
		[.90, {"r": Vector3(-.06, 0, .12), "q": Vector3(-.08, .09, .10)}], [1, {}]],
	# ---------------------------------------------------------------- grapple
	"fire2": [[0, {}], [.10, {"p": Vector3(0, .03, -.15), "r": Vector3(-.24, 0, 0), "t": Vector3(-.10, 0, 0)}],
		[.4, {"p": Vector3(0, .02, .06), "r": Vector3(-.05, 0, 0), "t": Vector3(.06, 0, 0)}], [1, {}]],
	"towed": [[0, {"p": Vector3(.02, .13, .10), "r": Vector3(-.10, 0, 0), "t": Vector3(.22, 0, 0), "j": .4}]],
	# ---------------------------------------------------------------- grenade: arm back, over the shoulder, and the next one
	"cocked": [[0, {"p": Vector3(-.26, .52, -.58), "r": Vector3(-1.1, 0, 0), "t": Vector3(-.10, -.55, 0), "l": Vector3(.20, .46, .56), "lw": 1.0}]],
	"throw": [[0, {"p": Vector3(-.26, .55, -.58), "r": Vector3(-1.1, 0, 0), "t": Vector3(-.12, -.60, 0), "l": Vector3(.20, .46, .56), "lw": 1.0}],
		[.22, {"p": Vector3(-.10, .74, -.05), "r": Vector3(-.4, 0, 0), "t": Vector3(.08, -.05, 0), "l": Vector3(.34, .22, .34), "lw": 1.0, "o": 1}],
		[.40, {"p": Vector3(.06, .34, .22), "r": Vector3(.7, 0, 0), "t": Vector3(.30, .50, 0), "l": Vector3(.42, .02, .02), "lw": 1.0, "o": 1}],
		[.62, {"p": Vector3(.20, -.12, .04), "r": Vector3(1.2, 0, 0), "t": Vector3(.34, .55, 0), "l": Vector3(.42, .02, .0), "lw": 1.0, "o": 1}],
		[1, {"p": Vector3(-.14, -.16, -.24), "o": 1}]],
	"reload3": [[0, {"p": Vector3(-.14, -.16, -.24), "o": 1}], [.30, {"p": Vector3(-.16, -.30, -.30), "o": 1}], [.40, {"p": Vector3(-.16, -.30, -.30)}],
		[.62, {"p": Vector3(.06, .10, -.04)}], [.74, {"p": Vector3(.06, .12, -.04), "m": Vector3(-.10, .06, -.04)}],
		[.84, {"p": Vector3(.02, .10, -.02), "m": Vector3(.16, .16, -.02), "r": Vector3(0, 0, .3), "e": "spark"}], [1, {}]],
	# ---------------------------------------------------------------- katana: one way, then back the other; a whole turn after a charge
	"slash_a": [[0, {"p": Vector3(-.26, .16, -.20), "r": Vector3(.10, -1.9, -.35), "t": Vector3(-.03, -.65, 0)}],
		[.12, {"p": Vector3(-.10, .12, .14), "r": Vector3(.38, -.7, -.15), "t": Vector3(.10, -.15, 0)}],
		[.22, {"p": Vector3(.14, .06, .20), "r": Vector3(.46, .7, .05), "t": Vector3(.14, .35, 0)}],
		[.34, {"p": Vector3(.30, .04, -.02), "r": Vector3(.40, 1.75, .25), "t": Vector3(.10, .65, 0)}],
		[.56, {"p": Vector3(.31, .05, -.06), "r": Vector3(.34, 1.95, .30), "t": Vector3(.08, .68, 0)}], [1, {}]],
	"slash_b": [[0, {"p": Vector3(.30, .20, -.08), "r": Vector3(.10, 1.95, .35), "t": Vector3(-.03, .65, 0)}],
		[.12, {"p": Vector3(.20, .14, .16), "r": Vector3(.38, .8, .15), "t": Vector3(.10, .25, 0)}],
		[.22, {"p": Vector3(-.04, .08, .22), "r": Vector3(.46, -.6, -.05), "t": Vector3(.14, -.25, 0)}],
		[.34, {"p": Vector3(-.26, .04, -.02), "r": Vector3(.40, -1.6, -.25), "t": Vector3(.10, -.60, 0)}],
		[.56, {"p": Vector3(-.28, .05, -.08), "r": Vector3(.34, -1.8, -.30), "t": Vector3(.08, -.65, 0)}], [1, {}]],
	"ready": [[0, {"p": Vector3(-.28, .04, -.26), "r": Vector3(.35, -2.1, -.3), "t": Vector3(.16, -.70, 0), "j": .25}]],
	"spin": [[0, {"p": Vector3(-.26, .10, -.20), "r": Vector3(.35, -1.9, -.2), "t": Vector3(.05, -.5, 0)}],
		[.14, {"p": Vector3(.02, .08, .20), "r": Vector3(.45, .1, 0), "t": Vector3(.14, .1, 0), "b": 1.2}],
		[.30, {"p": Vector3(.12, .06, .16), "r": Vector3(.45, .9, 0), "t": Vector3(.14, .4, 0), "b": 3.9}],
		[.46, {"p": Vector3(.28, .04, 0), "r": Vector3(.40, 1.6, .2), "t": Vector3(.12, .6, 0), "b": 6.0}],
		[.66, {"p": Vector3(.30, .04, -.04), "r": Vector3(.36, 1.8, .25), "t": Vector3(.10, .62, 0), "b": TAU}], [1, {"b": TAU}]],
	# ---------------------------------------------------------------- the Bruiser's
	"inject": [[0, {}], [.18, {"p": Vector3(.02, .24, -.10), "r": Vector3(-1.2, .3, 0)}], [.26, {"p": Vector3(.02, .27, -.10), "r": Vector3(-1.3, .3, 0), "e": "spark"}],
		[.42, {"p": Vector3(-.10, .12, -.02), "r": Vector3(.2, 1.35, 0), "l": Vector3(.44, .22, .36), "lw": 1.0}],
		[.48, {"p": Vector3(.02, .02, -.04), "r": Vector3(.2, 1.35, 0), "l": Vector3(.42, .20, .36), "lw": 1.0, "t": Vector3(.10, .1, 0)}],
		[.70, {"p": Vector3(.02, .02, -.04), "r": Vector3(.2, 1.35, 0), "l": Vector3(.42, .20, .36), "lw": 1.0, "t": Vector3(.12, .1, 0), "s": 1.0, "j": .3}],
		[.82, {"p": Vector3(-.22, .10, -.10), "r": Vector3(-.4, .4, 0), "l": Vector3(.42, .30, .30), "lw": 1.0, "s": 1.0, "t": Vector3(-.12, 0, 0)}], [1, {"s": 1.0}]],
	"burst": [[0, {"p": Vector3(0, .42, -.22), "r": Vector3(-1.1, 0, 0), "t": Vector3(-.18, 0, 0)}],
		[.22, {"p": Vector3(0, -.12, .18), "r": Vector3(.55, 0, 0), "t": Vector3(.38, 0, 0), "e": "spark"}],
		[.55, {"p": Vector3(0, -.12, .16), "r": Vector3(.5, 0, 0), "t": Vector3(.34, 0, 0), "j": .8}], [1, {}]],
	"suck": [[0, {}], [.14, {"p": Vector3(0, .05, .12), "t": Vector3(.16, 0, 0), "j": .6}], [.62, {"p": Vector3(0, .03, .08), "t": Vector3(.08, 0, 0), "j": 1.4}],
		[.76, {"p": Vector3(0, .02, -.18), "r": Vector3(-.3, 0, 0), "t": Vector3(-.20, 0, 0)}], [1, {}]],
	"saw": [[0, {"p": Vector3(0, -.03, .06), "r": Vector3(.05, 0, 0), "t": Vector3(.16, 0, 0), "j": .7}]],
	# ---------------------------------------------------------------- bare hands
	"cast": [[0, {}], [.24, {"p": Vector3(-.14, .56, -.18), "l": Vector3(.34, .84, .24), "lw": 1.0, "t": Vector3(-.16, 0, 0)}],
		[.42, {"p": Vector3(-.02, -.20, .16), "l": Vector3(.20, .02, .58), "lw": 1.0, "t": Vector3(.36, 0, 0), "e": "spark"}],
		[.66, {"p": Vector3(-.02, -.18, .14), "l": Vector3(.20, .04, .56), "lw": 1.0, "t": Vector3(.32, 0, 0)}], [1, {}]],
	"sign": [[0, {}], [.2, {"p": Vector3(.06, .12, -.08), "l": Vector3(.05, .36, .38), "lw": 1.0}], [.35, {"p": Vector3(.06, .18, -.06), "l": Vector3(.05, .30, .38), "lw": 1.0}],
		[.5, {"p": Vector3(.06, .10, -.08), "l": Vector3(.05, .40, .38), "lw": 1.0, "e": "spark"}], [.72, {"p": Vector3(.06, .14, -.08), "l": Vector3(.05, .36, .38), "lw": 1.0}], [1, {}]],
	"work": [[0, {"t": Vector3(.42, 0, 0), "p": Vector3(.02, -.16, .04), "l": Vector3(.20, .06, .50), "lw": .9}]],
	# ---------------------------------------------------------------- Gold's chain: thrown from behind his shoulder, then he holds on
	"chain": [[0, {"p": Vector3(-.30, .34, -.44), "r": Vector3(-.7, -1.0, 0), "t": Vector3(-.08, -.75, 0)}],
		[.16, {"p": Vector3(-.16, .42, -.06), "r": Vector3(-.4, -.4, 0), "t": Vector3(.06, -.20, 0)}],
		[.32, {"p": Vector3(.06, .16, .30), "r": Vector3(.12, .15, 0), "t": Vector3(.24, .40, 0)}],
		[.58, {"p": Vector3(.08, .08, .28), "r": Vector3(.16, .2, 0), "t": Vector3(.24, .45, 0)}], [1, {}]],
	"tug": [[0, {"p": Vector3(0, -.02, -.02), "r": Vector3(-.06, 0, 0), "t": Vector3(-.12, 0, 0), "j": .35}]],
	"draw": [[0, {"p": Vector3(-.06, -.30, -.26), "r": Vector3(.9, 0, 0)}], [.7, {"p": Vector3(0, .03, 0), "r": Vector3(-.10, 0, 0)}], [1, {}]],
}

static var _shells: Dictionary = {}  ## how many -> the shotgun's reload, one by one


## the shotgun's: shells go in one after the other, then the pump
static func shells(n: int) -> Array:
	if not _shells.has(n):
		var side := {"p": Vector3(.04, .20, -.02), "t": Vector3(-.08, -.32, 0), "r": Vector3(-.28, 0, .75)}
		var keys := [[0, {}], [.08, side]]
		var each := .74 / n
		for i in n:
			var at := .08 + each * i
			keys.append([at + each * .38, side.merged({"lw": 1.0, "v": 1})])
			keys.append([at + each * .78, side.merged({"m": Vector3(.02, -.13, -.30), "v": 1})])
			keys.append([at + each * .95, {"p": Vector3(.04, .24, -.03), "t": Vector3(-.10, -.32, 0), "r": Vector3(-.38, 0, .72), "m": Vector3(.01, -.07, -.24)}])
		keys.append([.88, {"r": Vector3(-.10, 0, .1)}])
		keys.append([.93, {"p": Vector3(0, -.03, -.02), "r": Vector3(-.16, 0, .15), "m": Vector3(0, 0, -.14), "s": 1.0}])
		keys.append([1, {}])
		_shells[n] = keys
	return _shells[n]


## the pose at `k` (0 .. 1) of a motion
static func at(keys: Array, k: float) -> Dictionary:
	var i := 0
	while i < keys.size() - 1 and k >= float(keys[i + 1][0]):
		i += 1
	var a: Dictionary = keys[i][1]
	var out := {"v": a.get("v", 0), "o": a.get("o", 0)}
	var b: Dictionary = keys[mini(i + 1, keys.size() - 1)][1]
	var span := float(keys[mini(i + 1, keys.size() - 1)][0]) - float(keys[i][0])
	var u := smoothstep(0.0, 1.0, (k - float(keys[i][0])) / span) if span > 0.0 else 0.0
	for c: String in GLIDE:
		out[c] = lerp(_value(a, b, c), _value(b, a, c), u)
	return out


## a hand that isn't away yet starts from where it's going, or it would pass by the belt
static func _value(key: Dictionary, other: Dictionary, c: String) -> Variant:
	if c == "l" and not key.has("lw"):
		return other.get("l", BELT)
	return key.get(c, ZERO[c])


## from one pose to another
static func blend(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	if u >= 1.0:
		return b
	var out := {"v": b["v"], "o": b["o"]}
	for c: String in GLIDE:
		out[c] = lerp(a[c], b[c], u)
	return out


## what happened between two moments of a motion
static func events(keys: Array, from: float, to: float) -> Array[String]:
	var out: Array[String] = []
	for key: Array in keys:
		if (key[1] as Dictionary).has("e") and float(key[0]) > from and float(key[0]) <= to:
			out.append(key[1]["e"])
	return out
