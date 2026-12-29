class_name Safe
extends HoldSpot
## A safe (at most one per area), behind a locked or sealed door. Hold Interact to crack it: Game.CREDITS_SAFE credits for
## everyone at the end of the run, if it's won.

const GLOW := Color(1.0, 0.85, 0.4)


func _ready() -> void:
	reach = 28.0
	hold_time = 3.0
	tick = ["clank", 0.4, -12.0, 0.4]
	_put_lamp(GLOW, 3.2, Vector2(0, -10))
	_put_body(Vector2(22, 8))
	_put_ring(GLOW)


func _process(delta: float) -> void:
	var open := Game.safes_open.has(world.area)
	_light.energy = 0.25 if open else 0.7
	if _watched():
		world.hud.prompt = "EMPTY" if open else "HOLD %s: CRACK THE SAFE" % Game.btn_for("interact")
	if not open and not world.puppet and _tick_hold(delta, _holder() != null):
		_crack()
	_show_ring(not open, 32.0)


func _crack() -> void:
	Game.safes_open[world.area] = true
	Net.award_all("safes")
	Net.mark_global_dirty()
	world.sfx_at("online", global_position, 0.0, 0.0)
	Net.global_say("SAFE CRACKED  ·  +%d CREDITS AT THE END OF THE RUN" % Game.CREDITS_SAFE, GLOW)
