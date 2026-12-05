class_name Wraith
extends Enemy
## Crypt wraith: a ghost that drifts straight at you through walls. It senses you through stone
## too. When it reaches you it drains your health (half a point every 0.8 s) and heals itself
## with it. Bullets still stop at walls, so shoot it once it's out in the open.

const DRAIN := 0.5
const DRAIN_GAP := 0.8

var _drain_t := 0.0
var _bob := 0.0


func _init() -> void:
	max_hp = 4.0
	speed = 32.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 150.0
	medpack_chance = 0.05
	bloodless = true
	frames = 5
	sprite_offset = Vector2(0, -18)


func _ready() -> void:
	super._ready()
	collision_layer = 0  # passes through walls, players and other monsters
	collision_mask = 0


func _texture() -> Texture2D:
	return preload("res://assets/sprites/wraith.png")


func on_alert() -> void:
	world.sfx_at("scream", global_position, -10.0, 0.5)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_bob += delta
	sprite.offset.y = sprite_offset.y + sin(_bob * 3.0) * 2.0
	anim_t += delta * 5.0
	sprite.frame = int(anim_t) % 4
	if not aggro:
		if d < sense_range:
			alert()  # through walls
		return
	if d < hurt_radius + 8.0:
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		_drain_t -= delta
		if _drain_t <= 0.0:
			_drain_t = DRAIN_GAP
			hit_target(DRAIN, Vector2.ZERO)
			hp = minf(max_hp, hp + DRAIN)
		return
	_drain_t = 0.2
	desired = to_p.normalized() * speed  # straight line, walls or not


## no pathfinding: it just drifts
func wander(_delta: float) -> void:
	desired = Vector2.ZERO
