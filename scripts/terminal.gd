class_name Terminal
extends Node2D
## A ship computer. LOCKED while its Brood Mother lives, then hold Interact to reboot it.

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
	_light.shadow_enabled = true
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


func _exit_tree() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()


func unlock() -> void:
	if state == LOCKED:
		state = READY
		locked = false
		_refresh()
		Sfx.play("beep", 0.0, 0.0)
		Game.say("BROOD MOTHER DOWN — TERMINAL UNLOCKED", Color(1.0, 0.8, 0.3))


func _refresh() -> void:
	_sprite.frame = state
	_light.color = COLORS[state]


func _process(delta: float) -> void:
	var p := world.player
	_denied_t -= delta
	var near := not p.dead and world.state == "play" and p.global_position.distance_to(global_position) < RANGE
	_light.energy = 0.8 + 0.25 * sin(Time.get_ticks_msec() / (120.0 if state == READY else 400.0))
	if state == ONLINE:
		_ring.visible = false
		if near:
			world.hud.prompt = "TERMINAL ONLINE"
		return
	if not near:
		progress = maxf(0.0, progress - delta)
		_ring.visible = false
		return
	if state == LOCKED:
		world.hud.prompt = "LOCKED — KILL THE BROOD MOTHER"
		if Input.is_action_just_pressed("interact") and _denied_t <= 0.0:
			_denied_t = 0.5
			Sfx.play("denied", 0.0, 0.0)
		return
	world.hud.prompt = "HOLD %s TO REBOOT" % Game.btn_for("interact")
	if Input.is_action_pressed("interact"):
		progress += delta / HOLD_TIME
		_beep_t -= delta
		if _beep_t <= 0.0:
			_beep_t = 0.35
			Sfx.play("beep", -6.0, 0.0)
		if progress >= 1.0:
			state = ONLINE
			_refresh()
			Sfx.play("online", 0.0, 0.0)
			world.add_shake(2.0)
			world.on_terminal_online()
	else:
		progress = maxf(0.0, progress - delta * 0.5)
	_ring.visible = progress > 0.0
	_ring.global_position = global_position + Vector2(0, -30)
	_ring.progress = progress
	_ring.queue_redraw()
