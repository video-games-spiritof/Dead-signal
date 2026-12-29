class_name LockedDoor
extends HoldSpot
## A steel door across a corridor (ShipMaps "doors"). A normal one opens with any key the team
## carries (hold Interact, uses the key up); a "free" one (the cool room's) needs none; Green's and White's cells want their
## own key (two halves, Game.RIVALS), and stay open on every run once the whole team has beaten them; a "boss" one
## opens by itself once the area's boss is dead, and the "city" one is the wall at the Extraction Site: it sinks into
## the ground in front of whoever is there once every computer is online. What's behind it only spawns once it opens
## (World.on_door_opened). Its state lives in Game.doors_open, so it's shared and saved.

const COLORS := {"free": Color(0.55, 0.85, 1.0), "normal": Color(1.0, 0.8, 0.3), "green": Color(0.35, 0.95, 0.4), "white": Color(0.92, 0.92, 1.0),
	"boss": Color(1.0, 0.3, 0.25), "city": Color(1.0, 0.3, 0.25)}
const WALL_WAIT := 3.0  ## s somebody has been there before the city's wall comes down

var index := 0  ## in MapGen.doors
var key := "normal"
var size := Vector2(48, 16)
var _shape: CollisionShape2D
var _open := false
var _k := 1.0  ## 1 shut .. 0 open (animated)
var _wait := 0.0


func _ready() -> void:
	reach = 40.0 if key != "city" else 80.0
	hold_time = 1.0 if key != "free" else 0.1
	tick = []
	_shape = _put_body(size, Vector2.ZERO)
	_put_ring(COLORS[key])
	if is_open():  # an area built after its door was opened
		_open = true
		_k = 0.0
		_shape.disabled = true


func is_open() -> bool:
	if key == "boss":
		return Game.bosses_killed.has(world.area)
	if Game.RIVALS.has(key) and Game.cells["open"].has(key):
		return true
	return Game.doors_open.has(Game.door_id(world.area, index))


## does the team hold what opens it?
func _has_key() -> bool:
	if key == "free":
		return true
	return Game.cells["keys"].has(key) if Game.RIVALS.has(key) else Game.keys > 0


func _process(delta: float) -> void:
	if is_open() and not _open:
		_open = true
		_shape.set_deferred("disabled", true)
		world.on_door_opened(self)
	var goal := 0.0 if _open else 1.0
	if not is_equal_approx(_k, goal):
		_k = move_toward(_k, goal, delta * (2.5 if key != "city" else 0.3))
	if not _open and _watched():
		world.hud.prompt = _prompt()
	if not _open and not world.puppet:
		if key == "city":
			_tick_wall(delta)
		else:
			_tick_unlock(delta)
	_show_ring(not _open, 26.0)


func _prompt() -> String:
	match key:
		"free":
			return "%s OPEN THE DOOR" % Game.btn_for("interact")
		"boss":
			return "SEALED  ·  opens once the boss is dead"
		"city":
			return "" if Game.all_online() else "THE WALL COMES DOWN ONCE EVERY COMPUTER IS ONLINE  ·  %d / %d" % [Game.online_count(), Game.AREA_ORDER.size()]
		"green", "white":
			if _has_key():
				return "HOLD %s: OPEN THE %s CELL" % [Game.btn_for("interact"), key.to_upper()]
			var flags := int(Game.rivals[key])
			var n := int(flags & Game.HALF_SHOP != 0) + int(flags & Game.HALF_SHIP != 0)
			return "%s CELL  ·  something moves in there  ·  %s key: %d / 2 halves" % [key.to_upper(), key, n]
	if _has_key():
		return "HOLD %s: UNLOCK  ·  keys: %d" % [Game.btn_for("interact"), Game.keys]
	return "LOCKED  ·  any key opens it"


func _tick_wall(delta: float) -> void:
	if not Game.all_online() or world.alive_players().is_empty():
		return
	_wait += delta
	if _wait >= WALL_WAIT:
		Game.doors_open[Game.door_id(world.area, index)] = true
		Net.mark_global_dirty()
		world.shake_area(7.0)
		world.sfx("slam", 2.0, -0.2)
		world.say("THE WALL COMES DOWN", Color(0.6, 1.0, 0.8))


## host: a living player holds Interact next to it, with a key to spend
func _tick_unlock(delta: float) -> void:
	if _tick_hold(delta, key != "boss" and _has_key() and _holder() != null):
		if key == "normal":
			Game.keys -= 1
		Game.doors_open[Game.door_id(world.area, index)] = true
		Net.mark_global_dirty()
