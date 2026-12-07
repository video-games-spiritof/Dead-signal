class_name ResStone
extends Node2D
## The resurrection stone (Crypt, in the Chapel). Online, hold Interact next to it to bring back a
## teammate who died for good (or, if nobody has, one who's down anywhere on the ship): they rise
## at its feet at half health. It cracks after one use (Game.res_stone_used).

const RANGE := 26.0
const HOLD_TIME := 2.0
const GLOW := Color(0.6, 0.85, 1.0)

var world: World
var progress := 0.0
var _sprite: Sprite2D
var _light: PointLight2D
var _ring: Ring
var _beep_t := 0.0
var _nobody_t := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/res_stone.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.4
	_light.color = GLOW
	_light.shadow_enabled = false
	_light.position = Vector2(0, -12)
	add_child(_light)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 6)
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
	var spent := Game.res_stone_used
	_sprite.frame = 1 if spent else 0
	_light.energy = 0.0 if spent else 0.5 + 0.25 * sin(Time.get_ticks_msec() / 300.0)
	_nobody_t -= delta
	var v := world.player
	if v != null and is_instance_valid(v) and not v.dead and world.state == "play" \
			and v.global_position.distance_to(global_position) < RANGE:
		if spent:
			world.hud.prompt = "RESURRECTION STONE  ·  cracked, its power spent"
		elif not Net.online:
			world.hud.prompt = "RESURRECTION STONE  ·  brings back a fallen teammate (online)"
		else:
			world.hud.prompt = "HOLD %s: RESURRECT A TEAMMATE" % Game.btn_for("interact")
	if not world.puppet and not spent and Net.online:
		_tick_use(delta)
	_ring.visible = not spent and progress > 0.0
	_ring.global_position = global_position + Vector2(0, -30)
	_ring.progress = progress
	_ring.queue_redraw()


## host: a living player holding Interact next to it calls someone back
func _tick_use(delta: float) -> void:
	var holding := false
	for p in world.alive_players():
		if p.inp.interact and p.global_position.distance_to(global_position) < RANGE:
			holding = true
			break
	if not holding or world.state != "play":
		progress = maxf(0.0, progress - delta)
		return
	var who := Net.resurrection_target()
	if who == 0:
		progress = 0.0
		if _nobody_t <= 0.0:
			_nobody_t = 2.0
			world.say("NOBODY TO BRING BACK", Color(0.7, 0.8, 0.9))
		return
	progress += delta / HOLD_TIME
	_beep_t -= delta
	if _beep_t <= 0.0:
		_beep_t = 0.3
		world.sfx_at("beep", global_position, -8.0, -0.2)
	if progress >= 1.0:
		progress = 0.0
		Game.res_stone_used = true
		world.sfx_at("levelup", global_position, 0.0, -0.3)
		world.shake_area(2.0)
		world.spark_burst(global_position)
		Net.resurrect(who, world.area, global_position + Vector2(0, 14))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
