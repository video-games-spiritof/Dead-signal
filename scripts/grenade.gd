class_name Grenade
extends Node2D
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
var flash := 0.0  ## flashbang: stuns for that long...
var flash_radius := 100.0  ## ...within that
var sticky := false  ## side-grade: sticks to the first monster it touches
var stuck: Enemy
var _t := 0.0
var _landed := false
var _ring: Ring
var lift := 11.0  ## px above the floor
var blink := false


func _ready() -> void:
	position = from


func _physics_process(delta: float) -> void:
	_t += delta
	if stuck == null and sticky:
		var before := position
		if not _landed:
			before = from.lerp(to, clampf((_t - delta) / FLIGHT, 0.0, 1.0))
		var e := world.enemy_on_segment(before, position)
		if e:
			stuck = e
			world.sfx_at("clank", e.global_position, -4.0)
			if not _landed:
				_land()
	if is_instance_valid(stuck) and not stuck.dead:
		position = stuck.global_position
		to = position
		lift = 13.0
	elif sticky and _landed:
		lift = maxf(3.0, lift - 60.0 * delta)
	if not _landed:
		var k := clampf(_t / FLIGHT, 0.0, 1.0)
		position = from.lerp(to, k)
		lift = 3.0 + sin(k * PI) * ARC + 8.0 * (1.0 - k)
		if k >= 1.0:
			if not visual_only:
				world.sfx_at("empty", to, 0.0, 0.0)
			_land()
		return
	blink = int(_t * 10.0) % 2 == 0
	if _t >= fuse:
		if not visual_only:
			world.attacker = peer
			if dmg > 0.0:
				world.explode(to, radius, dmg)
			if flash > 0.0:
				world.flashbang(to, flash_radius, flash)
			if cluster:
				world.cluster_explode(to, radius, dmg)
			world.attacker = 0
		queue_free()


## the fuse starts burning
func _land() -> void:
	_landed = true
	_t = 0.0
	_ring = Ring.new()
	_ring.radius = radius if flash <= 0.0 else flash_radius
	_ring.duration = fuse
	_ring.color = Color(1.0, 0.6, 0.2)
	_ring.target = self
	get_parent().add_child(_ring)
