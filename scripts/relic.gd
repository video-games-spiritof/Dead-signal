class_name Relic
extends Node2D
## A hidden relic, one per area except the dormitory (Game.RELICS). It stands in its own themed room (RoomTemplates.RELIC_ROOMS), isn't
## guarded by a boss and isn't shown by the locator: the team has to find it. Hold Interact to take
## it: a permanent bonus for the whole team for the rest of the run. Three of them (Prison, Asylum,
## Crypt) are floppy disks instead: no bonus, they're the keys to the Dormitory vault.

const RANGE := 26.0
const HOLD_TIME := 1.5
const GLOW := Color(1.0, 0.78, 0.35)

var world: World
var progress := 0.0
var _info: Dictionary
var _sprite: Sprite2D
var _light: PointLight2D
var _ring: Ring
var _beep_t := 0.0


func _ready() -> void:
	_info = Game.RELICS[world.area]
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/relics.png")
	_sprite.hframes = 14
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.4
	_light.color = _info.get("color", GLOW)
	_light.shadow_enabled = false  # perf
	_light.position = Vector2(0, -12)
	add_child(_light)
	# static body so it blocks movement and bullets, like the computer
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
	_ring.radius = 12.0
	_ring.color = GLOW
	_ring.manual = true
	_ring.visible = false
	world.glow.add_child(_ring)


func taken() -> bool:
	return Game.relics.has(world.area)


func _process(delta: float) -> void:
	var spent := taken()
	_sprite.frame = int(_info["frame"]) * 2 + (1 if spent else 0)
	_light.energy = 0.2 if spent else 0.6 + 0.25 * sin(Time.get_ticks_msec() / 260.0)
	if spent:
		progress = 0.0
	# prompt for whoever this machine is watching
	var v := world.player
	if v != null and is_instance_valid(v) and not v.dead and world.state == "play" \
			and v.global_position.distance_to(global_position) < RANGE:
		world.hud.prompt = "%s  ·  %s" % [_info["name"], _info["desc"]] if spent \
			else "HOLD %s: %s" % [Game.btn_for("interact"), _info["name"]]
	if not world.puppet and not spent:
		_tick_take(delta)
	_ring.visible = not spent and progress > 0.0
	_ring.global_position = global_position + Vector2(0, -30)
	_ring.progress = progress
	_ring.queue_redraw()


## host: any living player holding Interact next to it takes it
func _tick_take(delta: float) -> void:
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
		_beep_t = 0.3
		world.sfx_at("beep", global_position, -8.0, 0.1)
	if progress >= 1.0:
		progress = 0.0
		Game.take_relic(world.area)
		world.sfx_at("levelup", global_position, 0.0, 0.0)
		world.shake_area(1.5)
		if str(_info["stat"]) == "key":
			Net.global_say("%s FOUND — VAULT KEY %d / %d" % [_info["name"], Game.disks_found(),
				Game.VAULT_KEYS.size()], _info["color"])
		else:
			Net.global_say("%s FOUND — TEAM %s" % [_info["name"], _info["desc"]], GLOW)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.queue_free()
