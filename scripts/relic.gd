class_name Relic
extends HoldSpot
## A hidden relic, one per area except the dormitory (Game.RELICS). It stands in its own themed room (RoomTemplates.RELIC_ROOMS), isn't
## guarded by a boss and isn't shown by the locator: the team has to find it. Hold Interact to take
## it: a permanent bonus for the whole team for the rest of the run. Three of them (Prison, Asylum,
## Crypt) are floppy disks instead: no bonus, they're the keys to the Dormitory vault.

const GLOW := Color(1.0, 0.78, 0.35)

var _info: Dictionary


func _ready() -> void:
	_info = Game.RELICS[world.area]
	hold_time = 1.5
	tick = ["beep", 0.3, -8.0, 0.1]
	_put_lamp(_info.get("color", GLOW), 3.2, Vector2(0, -12))
	_put_body(Vector2(18, 8))
	_put_ring(GLOW)


func taken() -> bool:
	return Game.relics.has(world.area)


func _process(delta: float) -> void:
	var spent := taken()
	_light.energy = 0.2 if spent else 0.6 + 0.25 * sin(Time.get_ticks_msec() / 260.0)
	if spent:
		progress = 0.0
	if _watched():
		world.hud.prompt = "%s  ·  %s" % [_info["name"], _info["desc"]] if spent \
			else "HOLD %s: %s" % [Game.btn_for("interact"), _info["name"]]
	if not world.puppet and not spent and _tick_hold(delta, _holder() != null):
		_take()
	_show_ring(not spent, 30.0)


func _take() -> void:
	Game.take_relic(world.area)
	world.sfx_at("levelup", global_position, 0.0, 0.0)
	world.shake_area(1.5)
	if str(_info["stat"]) == "key":
		Net.global_say("%s FOUND — VAULT KEY %d / %d" % [_info["name"], Game.disks_found(),
			Game.VAULT_KEYS.size()], _info["color"])
	else:
		Net.global_say("%s FOUND — TEAM %s" % [_info["name"], _info["desc"]], GLOW)
