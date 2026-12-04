class_name Terminal
extends Node2D
## An area computer. Never locked (the boss in its room is the obstacle): hold Interact to reboot it.

const LOCKED := 0
const READY := 1
const ONLINE := 2
const RANGE := 30.0
const HOLD_TIME := 2.5

const COLORS := [Color(1.0, 0.2, 0.15), Color(1.0, 0.65, 0.15), Color(0.3, 0.9, 1.0)]

var world: World
var state := READY
var locked := false
var progress := 0.0
var _sprite: Sprite2D
var _light: PointLight2D
var _ring: Ring
var _beep_t := 0.0
var _denied_t := 0.0


func _ready() -> void:
	if locked:
		state = LOCKED
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/terminal.png")
	_sprite.hframes = 3
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.55
	_light.energy = 1.0
	_light.shadow_enabled = false  # perf
	_light.position = Vector2(0, -14)
	add_child(_light)
	# static body so the console blocks movement and bullets
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 8)
	shape.shape = rect
	shape.position = Vector2(0, -2)
	body.add_child(shape)
	add_child(body)
	_ring = Ring.new()
	_ring.radius = 14.0
	_ring.color = COLORS[ONLINE]
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)
	_refresh()


func _refresh() -> void:
	_sprite.frame = state
	_light.color = COLORS[state]


## client: computer state mirrored from the host
func net_set(new_state: int, new_progress: float) -> void:
	if new_state != state:
		state = new_state
		_refresh()
	progress = new_progress


func _process(delta: float) -> void:
	_light.energy = 0.8 + 0.25 * sin(Time.get_ticks_msec() / (120.0 if state == READY else 400.0))
	# prompt for whoever this machine is watching
	var v := world.player
	var v_near := v != null and is_instance_valid(v) and not v.dead and world.state == "play" \
		and v.global_position.distance_to(global_position) < RANGE
	if v_near:
		world.hud.prompt = "COMPUTER ONLINE" if state == ONLINE else "HOLD %s TO REBOOT" % Game.btn_for("interact")
	if not world.puppet and state != ONLINE:
		_tick_reboot(delta)
	_ring.visible = state != ONLINE and progress > 0.0
	_ring.global_position = global_position + Vector2(0, -30)
	_ring.progress = progress
	_ring.queue_redraw()


## host: any living player holding Interact next to it reboots it
func _tick_reboot(delta: float) -> void:
	var holding := false
	for p in world.alive_players():
		if p.inp.interact and p.global_position.distance_to(global_position) < RANGE:
			holding = true
			break
	if not holding or world.state != "play":
		progress = maxf(0.0, progress - delta * 0.5)
		return
	progress += delta / HOLD_TIME
	_beep_t -= delta
	if _beep_t <= 0.0:
		_beep_t = 0.35
		world.sfx_at("beep", global_position, -6.0, 0.0)
	if progress >= 1.0:
		state = ONLINE
		_refresh()
		world.sfx_at("online", global_position, 0.0, 0.0)
		world.shake_area(2.0)
		world.on_terminal_online()
