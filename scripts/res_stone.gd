class_name ResStone
extends HoldSpot
## The resurrection stone (Crypt, in the Chapel). Online, hold Interact next to it to bring back a
## teammate who died for good (or, if nobody has, one who's down anywhere in the facility): they rise
## at its feet at half health. It cracks after one use (Game.res_stone_used).

const GLOW := Color(0.6, 0.85, 1.0)

var _nobody_t := 0.0


func _ready() -> void:
	tick = ["beep", 0.3, -8.0, -0.2]
	_put_lamp(GLOW, 3.2, Vector2(0, -12))
	_put_body(Vector2(14, 6))
	_put_ring(GLOW)


func _process(delta: float) -> void:
	var spent := Game.res_stone_used
	_light.energy = 0.0 if spent else 0.5 + 0.25 * sin(Time.get_ticks_msec() / 300.0)
	_nobody_t -= delta
	if _watched():
		if spent:
			world.hud.prompt = "RESURRECTION STONE  ·  cracked, its power spent"
		elif not Net.online:
			world.hud.prompt = "RESURRECTION STONE  ·  brings back a fallen teammate (online)"
		else:
			world.hud.prompt = "HOLD %s: RESURRECT A TEAMMATE" % Game.btn_for("interact")
	if not world.puppet and not spent and Net.online:
		_tick_use(delta)
	_show_ring(not spent, 30.0)


## host: a living player holding Interact next to it calls someone back
func _tick_use(delta: float) -> void:
	var caller := _holder()
	var who := Net.resurrection_target() if caller else 0
	if caller and who == 0:
		progress = 0.0
		if _nobody_t <= 0.0:
			_nobody_t = 2.0
			world.say("NOBODY TO BRING BACK", Color(0.7, 0.8, 0.9))
	elif _tick_hold(delta, caller != null):
		Game.res_stone_used = true
		world.sfx_at("levelup", global_position, 0.0, -0.3)
		world.shake_area(2.0)
		world.spark_burst(global_position)
		Net.award(caller.peer_id, "stone")
		Net.resurrect(who, world.area, global_position + Vector2(0, 14))
