class_name Strike
extends RefCounted
## One attack of a player, and what it does on top of its damage: the special ammo the weapon was loaded with
## (`mix`, letters of Game.MIXES) and the creatine. The host sets World.strike while the attack hurts something
## (Enemy.take_damage); shots carry theirs. All the pellets of a shot are the same strike.

const POP_RADIUS := 26.0
const POP_DMG := 4.0

var world: World
var mix := ""
var bonus := 0.0  ## damage added to each hit
var _popped := false
var _done: Array = []


## `e` has just been hurt by it (it may be dead)
func land(e: Enemy) -> void:
	if "x" in mix and not _popped:
		_popped = true
		world.pop(e.global_position, POP_RADIUS, POP_DMG)
	if e.dead or e in _done:
		return
	_done.append(e)
	if "s" in mix:
		e.cripple()
	if "t" in mix:
		e.poison(world.attacker)
