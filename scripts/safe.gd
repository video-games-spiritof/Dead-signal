class_name Safe
extends Node2D
## A safe (at most one per area), behind a locked or sealed door. Hold Interact to crack it: Game.CREDITS_SAFE credits for
## everyone at the end of the run, if it's won.

const RANGE := 28.0
const HOLD_TIME := 3.0
const GLOW := Color(1.0, 0.85, 0.4)

var world: World
var progress := 0.0
var _sprite: Sprite2D
var _light: PointLight2D
var _ring: Ring
var _beep_t := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/safe.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.4
	_light.color = GLOW
	_light.shadow_enabled = false  # perf
	_light.position = Vector2(0, -10)
	add_child(_light)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 8)
	shape.shape = rect
	shape.position = Vector2(0, -2)
	body.add_child(shape)
	add_child(body)
	_ring = Ring.new()
	_ring.radius = 12.0
	_ring.color = GLOW
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)


func _process(delta: float) -> void:
	var open := Game.safes_open.has(world.area)
	_sprite.frame = 1 if open else 0
	_light.energy = 0.25 if open else 0.7
	var v := world.player
	if is_instance_valid(v) and not v.dead and world.state == "play" \
			and v.global_position.distance_to(global_position) < RANGE:
		world.hud.prompt = "EMPTY" if open else "HOLD %s: CRACK THE SAFE" % Game.btn_for("interact")
	if not open and not world.puppet:
		_tick_crack(delta)
	_ring.visible = not open and progress > 0.0
	_ring.global_position = global_position + Vector2(0, -32)
	_ring.progress = progress
	_ring.queue_redraw()


## host: any living player holding Interact next to it
func _tick_crack(delta: float) -> void:
	var holding := false
	for p in world.alive_players():
		if p.inp.interact and p.global_position.distance_to(global_position) < RANGE:
			holding = true
			break
	if not holding or world.state != "play":
		progress = maxf(0.0, progress - delta)
		return
	progress += delta / HOLD_TIME
	_beep_t -= delta
	if _beep_t <= 0.0:
		_beep_t = 0.4
		world.sfx_at("clank", global_position, -12.0, 0.4)
	if progress >= 1.0:
		progress = 0.0
		Game.safes_open[world.area] = true
		Net.mark_global_dirty()
		world.sfx_at("online", global_position, 0.0, 0.0)
		Net.global_say("SAFE CRACKED  ·  +%d CREDITS IF THE RUN IS WON" % Game.CREDITS_SAFE, GLOW)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
