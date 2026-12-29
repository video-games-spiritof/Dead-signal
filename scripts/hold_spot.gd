class_name HoldSpot
extends Fixture
## What takes a moment of holding Interact, a ring filling up over it: computers, safes, relics, the resurrection
## stone, the vault, locked doors. The host decides (_tick_hold); `progress` goes back down once nobody holds it.

var progress := 0.0
var hold_time := 2.0  ## s
var drain := 1.0  ## how fast it goes back down
var tick := ["beep", 0.3, -8.0, 0.0]  ## the sound of it: name, seconds between two, volume, pitch. [] = none
var _ring: Ring
var _beep_t := 0.0


func _put_ring(color: Color, radius: float = 12.0) -> void:
	_ring = Ring.new()
	_ring.radius = radius
	_ring.color = color
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)


## `lift`: px above it
func _show_ring(on: bool, lift: float) -> void:
	_ring.visible = on and progress > 0.0
	_ring.hover(global_position, lift)
	_ring.progress = progress


## host: a living player holding Interact next to it (null: nobody)
func _holder() -> Player:
	if world.state == "play":
		for p in world.alive_players():
			if p.inp.interact and _near(p):
				return p
	return null


## host: fills up while `held`. True once it's full
func _tick_hold(delta: float, held: bool) -> bool:
	if not held:
		progress = maxf(0.0, progress - delta * drain)
		return false
	progress += delta / hold_time
	_beep_t -= delta
	if _beep_t <= 0.0 and not tick.is_empty():
		_beep_t = tick[1]
		world.sfx_at(tick[0], global_position, tick[2], tick[3])
	if progress < 1.0:
		return false
	progress = 0.0
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
