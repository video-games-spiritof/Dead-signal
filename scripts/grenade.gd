class_name Grenade
extends Sprite2D
## Lobbed in an arc to `to`, lands, blinks for `fuse` seconds, then explodes.

const FLIGHT := 0.45
const ARC := 20.0

var world: World
var from := Vector2.ZERO
var to := Vector2.ZERO
var fuse := 1.0
var radius := 56.0
var dmg := 10.0
var peer := 0  ## who threw it (World.attacker)
var visual_only := false  ## client copy: the host sends the explosion
var cluster := false  ## upgrade: 3 smaller blasts follow
var _t := 0.0
var _landed := false
var _ring: Ring


func _ready() -> void:
	texture = preload("res://assets/sprites/grenade.png")
	position = from + Vector2(0, -11)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _landed:
		var k := clampf(_t / FLIGHT, 0.0, 1.0)
		position = from.lerp(to, k) + Vector2(0, -4.0 - sin(k * PI) * ARC - 7.0 * (1.0 - k))
		rotation += delta * 14.0
		if k >= 1.0:
			_landed = true
			_t = 0.0
			if not visual_only:
				world.sfx_at("empty", to, 0.0, 0.0)
			_ring = Ring.new()
			_ring.radius = radius
			_ring.duration = fuse
			_ring.color = Color(1.0, 0.6, 0.2)
			_ring.target = self
			get_parent().add_child(_ring)
		return
	modulate = Color(3, 1, 1) if int(_t * 10.0) % 2 == 0 else Color.WHITE
	if _t >= fuse:
		if not visual_only:
			world.attacker = peer
			world.explode(to, radius, dmg)
			if cluster:
				world.cluster_explode(to, radius, dmg)
			world.attacker = 0
		queue_free()
