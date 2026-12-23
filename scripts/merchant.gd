class_name Merchant
extends Node2D
## The devil deal merchant: one per run, in his own room (RoomTemplates.MERCHANT_ROOM) in the area
## given by Game.merchant_area(). He stands behind his money table and can't be hurt.
## He offers nothing yet. Planned: pick 1 of 3 deals; its malus applies until the team brings a
## computer online, then its bonus lasts until the end of the run (bonuses add up, one malus at a time).
## The node's origin is the front edge of the table, so characters sort in front of or behind both.

const RANGE := 34.0
const GLOW := Color(1.0, 0.76, 0.5)

var world: World
var _sprite: Sprite2D
var _light: PointLight2D
var _t := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/merchant.png")
	_sprite.hframes = 4
	_sprite.offset = Vector2(0, -30)
	add_child(_sprite)
	var table := Sprite2D.new()  # drawn over his robe
	table.texture = preload("res://assets/sprites/merchant_table.png")
	table.offset = Vector2(0, -13)
	add_child(table)
	_light = PointLight2D.new()
	_light.texture = preload("res://assets/sprites/light_radial.png")
	_light.texture_scale = 0.75
	_light.color = GLOW
	_light.shadow_enabled = false  # perf
	_light.position = Vector2(0, -26)
	add_child(_light)
	# one solid block over the table and the merchant: stops movement and bullets
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(52, 20)
	shape.shape = rect
	shape.position = Vector2(0, -11)
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = int(_t * 3.0) % 4
	_light.energy = 1.5 + 0.15 * sin(_t * 2.3)
	var v := world.player
	if v != null and is_instance_valid(v) and not v.dead and world.state == "play" \
			and v.global_position.distance_to(global_position) < RANGE:
		world.hud.prompt = "THE MERCHANT  ·  \"My deals are not ready yet...\""
