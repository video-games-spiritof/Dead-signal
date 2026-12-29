class_name Terminal
extends HoldSpot
## An area computer. Never locked (the boss in its room is the obstacle): hold Interact to reboot it.

const READY := 0
const ONLINE := 1

const COLORS := [Color(1.0, 0.65, 0.15), Color(0.3, 0.9, 1.0)]

var state := READY


func _ready() -> void:
	reach = 30.0
	hold_time = 2.5
	drain = 0.5
	tick = ["beep", 0.35, -6.0, 0.0]
	_put_lamp(COLORS[state], 4.4, Vector2(0, -14))
	_put_body(Vector2(18, 8))
	_put_ring(COLORS[ONLINE], 14.0)


func _refresh() -> void:
	_light.color = COLORS[state]


## client: computer state mirrored from the host
func net_set(new_state: int, new_progress: float) -> void:
	if new_state != state:
		state = new_state
		_refresh()
	progress = new_progress


func _process(delta: float) -> void:
	_light.energy = 0.8 + 0.25 * sin(Time.get_ticks_msec() / (120.0 if state == READY else 400.0))
	if _watched():
		world.hud.prompt = "COMPUTER ONLINE" if state == ONLINE else "HOLD %s TO REBOOT" % Game.btn_for("interact")
	if not world.puppet and state != ONLINE and _tick_hold(delta, _holder() != null):
		state = ONLINE
		_refresh()
		world.sfx_at("online", global_position, 0.0, 0.0)
		world.shake_area(2.0)
		world.on_terminal_online()
	_show_ring(state != ONLINE, 30.0)


## the slot machine stands next to the Cantina's: the nearest of the two answers
func _near(p: Player) -> bool:
	return super(p) and (world.slots == null or p.global_position.distance_to(global_position) <= p.global_position.distance_to(world.slots.global_position))
