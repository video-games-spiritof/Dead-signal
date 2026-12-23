class_name LockedDoor
extends Node2D
## A steel door across a corridor (ShipMaps "doors"). A normal one opens with any key the team
## carries (hold Interact, uses the key up); Green's and White's cells want their
## own key (two halves, Game.RIVALS), and stay open on every run once the whole team has beaten them; a "boss" one
## opens by itself once the area's boss is dead. What's behind it only spawns once it opens
## (World.on_door_opened). Its state lives in Game.doors_open, so it's shared and saved.

const RANGE := 40.0
const HOLD_TIME := 1.0
const COLORS := {"normal": Color(1.0, 0.8, 0.3), "green": Color(0.35, 0.95, 0.4), "white": Color(0.92, 0.92, 1.0),
	"boss": Color(1.0, 0.3, 0.25)}

var world: World
var index := 0  ## in MapGen.doors
var key := "normal"
var size := Vector2(48, 16)
var progress := 0.0
var _shape: CollisionShape2D
var _ring: Ring
var _open := false
var _k := 1.0  ## 1 shut .. 0 open (animated)


func _ready() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	body.add_child(_shape)
	add_child(body)
	_ring = Ring.new()
	_ring.radius = 12.0
	_ring.color = COLORS[key]
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)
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
	return Game.cells["keys"].has(key) if Game.RIVALS.has(key) else Game.keys > 0


func _process(delta: float) -> void:
	if is_open() and not _open:
		_open = true
		_shape.set_deferred("disabled", true)
		world.on_door_opened(self)
	var goal := 0.0 if _open else 1.0
	if not is_equal_approx(_k, goal):
		_k = move_toward(_k, goal, delta * 2.5)
		queue_redraw()
	var v := world.player
	if not _open and is_instance_valid(v) and not v.dead and world.state == "play" and _near(v):
		world.hud.prompt = _prompt()
	if not _open and not world.puppet:
		_tick_unlock(delta)
	_ring.visible = not _open and progress > 0.0
	_ring.global_position = global_position + Vector2(0, -26)
	_ring.progress = progress
	_ring.queue_redraw()


func _near(p: Player) -> bool:
	return p.global_position.distance_to(global_position) < RANGE


func _prompt() -> String:
	match key:
		"boss":
			return "SEALED  ·  opens once the boss is dead"
		"green", "white":
			if _has_key():
				return "HOLD %s: OPEN THE %s CELL" % [Game.btn_for("interact"), key.to_upper()]
			var flags := int(Game.rivals[key])
			var n := int(flags & Game.HALF_SHOP != 0) + int(flags & Game.HALF_SHIP != 0)
			return "%s CELL  ·  something moves in there  ·  %s key: %d / 2 halves" % [key.to_upper(), key, n]
	if _has_key():
		return "HOLD %s: UNLOCK  ·  keys: %d" % [Game.btn_for("interact"), Game.keys]
	return "LOCKED  ·  any key opens it"


## host: a living player holds Interact next to it, with a key to spend
func _tick_unlock(delta: float) -> void:
	var holding := false
	if key != "boss" and _has_key() and world.state == "play":
		for p in world.alive_players():
			if p.inp.interact and _near(p):
				holding = true
				break
	if not holding:
		progress = maxf(0.0, progress - delta)
		return
	progress += delta / HOLD_TIME
	if progress >= 1.0:
		progress = 0.0
		if key == "normal":
			Game.keys -= 1
		Game.doors_open[Game.door_id(world.area, index)] = true
		Net.mark_global_dirty()


func _draw() -> void:
	var h := size / 2.0
	var c: Color = COLORS[key]
	var horizontal := size.x >= size.y
	var lift := 12.0 if horizontal else 6.0
	var frame := Color(0.2, 0.21, 0.25)
	if horizontal:
		draw_rect(Rect2(-h.x - 3, -h.y - lift, 3, size.y + lift), frame)
		draw_rect(Rect2(h.x, -h.y - lift, 3, size.y + lift), frame)
	else:
		draw_rect(Rect2(-h.x, -h.y - lift - 3, size.x, 3), frame)
		draw_rect(Rect2(-h.x, h.y, size.x, 3), frame)
	if _k <= 0.0:
		return
	# two leaves sliding apart, with the lock in the middle
	for side in [-1.0, 1.0]:
		var r: Rect2
		if horizontal:
			var w := h.x * _k
			r = Rect2(-h.x if side < 0.0 else h.x - w, -h.y - lift, w, size.y + lift)
		else:
			var t := (h.y + lift / 2.0) * _k
			r = Rect2(-h.x, -h.y - lift if side < 0.0 else h.y - t, size.x, t)
		draw_rect(r, Color(0.3, 0.32, 0.37))
		draw_rect(r.grow(-2.0), Color(0.24, 0.255, 0.3))
		draw_rect(r, Color(0.09, 0.09, 0.11), false, 1.0)
	if _k > 0.95:
		var m := Vector2(0, -lift / 2.0)
		draw_rect(Rect2(m - Vector2(5, 5), Vector2(10, 10)), Color(0.08, 0.08, 0.1))
		draw_rect(Rect2(m - Vector2(4, 4), Vector2(8, 8)), c)
		draw_rect(Rect2(m - Vector2(1, 2), Vector2(2, 4)), Color(0.08, 0.08, 0.1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
