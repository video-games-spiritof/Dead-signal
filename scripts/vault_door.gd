class_name VaultDoor
extends Node2D
## The Dormitory vault's door. Sealed until the team holds the three floppy disks
## (Game.VAULT_KEYS: red from the Prison, blue from the Asylum, green from the Crypt). Each disk
## found lights its slot. With all three, hold Interact to slot them in: the door slides open and
## the rider of the apocalypse waiting inside wakes up when he sees you.

const RANGE := 34.0
const HOLD_TIME := 2.0
const SEAL := Color(0.7, 0.4, 1.0)

var world: World
var width := 48.0
var progress := 0.0
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _light: PointLight2D
var _ring: Ring
var _beep_t := 0.0
var _was_open := false


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/vault_door.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -18)
	_sprite.scale.x = width / 48.0
	_sprite.show_behind_parent = true  # the slot lights (_draw) go on top of the door
	add_child(_sprite)
	var body := StaticBody2D.new()  # blocks movement and bullets while it's shut
	body.collision_layer = 1
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 16)
	_shape.shape = rect
	_shape.position = Vector2(0, -8)
	body.add_child(_shape)
	add_child(body)
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.5
	_light.color = SEAL
	_light.shadow_enabled = false  # perf
	_light.position = Vector2(0, -24)
	add_child(_light)
	_ring = Ring.new()
	_ring.radius = 12.0
	_ring.color = SEAL
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)


func is_open() -> bool:
	return Game.vault_open


func _process(delta: float) -> void:
	var open := is_open()
	if open != _was_open:
		_was_open = open
		_sprite.frame = 1 if open else 0
		_shape.set_deferred("disabled", open)
		_light.energy = 0.25
	if not open:
		_light.energy = 0.45 + 0.2 * sin(Time.get_ticks_msec() / 400.0)
	queue_redraw()
	# prompt for whoever this machine is watching
	var v := world.player
	if not open and v != null and is_instance_valid(v) and not v.dead and world.state == "play" \
			and v.global_position.distance_to(global_position) < RANGE:
		var n := Game.disks_found()
		world.hud.prompt = "HOLD %s: INSERT THE FLOPPY DISKS" % Game.btn_for("interact") \
			if n >= Game.VAULT_KEYS.size() else "VAULT SEALED  ·  FLOPPY DISKS %d / %d" % [n, Game.VAULT_KEYS.size()]
	if not world.puppet and not open:
		_tick_open(delta)
	_ring.visible = not open and progress > 0.0
	_ring.global_position = global_position + Vector2(0, -44)
	_ring.progress = progress
	_ring.queue_redraw()


## the three slots light up in their disk's colour once it's found
func _draw() -> void:
	if is_open():
		return
	var sx := width / 48.0
	for i in Game.VAULT_KEYS.size():
		var area := Game.VAULT_KEYS[i]
		var at := Vector2((10.0 + 14.0 * i - 24.0) * sx, -18.0 + 4.5)
		if Game.relics.has(area):
			draw_rect(Rect2(at - Vector2(3, 2), Vector2(7, 4)), Game.RELICS[area]["color"])
		else:
			draw_rect(Rect2(at - Vector2(1, 0), Vector2(2, 1)), Color(0.3, 0.1, 0.1))


## host: with all three disks, any living player holding Interact at the door opens it
func _tick_open(delta: float) -> void:
	var holding := false
	if Game.disks_found() >= Game.VAULT_KEYS.size() and world.state == "play":
		for p in world.alive_players():
			if p.inp.interact and p.global_position.distance_to(global_position) < RANGE:
				holding = true
				break
	if not holding:
		progress = maxf(0.0, progress - delta)
		return
	progress += delta / HOLD_TIME
	_beep_t -= delta
	if _beep_t <= 0.0:
		_beep_t = 0.3
		world.sfx_at("beep", global_position, -6.0, 0.0)
	if progress >= 1.0:
		progress = 0.0
		Game.vault_open = true
		Net.mark_global_dirty()
		world.sfx_at("clank", global_position, 4.0, -0.4)
		world.sfx_at("drag", global_position, 2.0, -0.3)
		world.shake_area(4.0)
		Net.global_say("THE VAULT IS OPEN", SEAL)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
