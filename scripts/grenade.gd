class_name Grenade
extends Node2D
## Lobbed in an arc to `to`, lands, blinks for `fuse` seconds, then explodes.

const FLIGHT := 0.45
const ARC := 20.0
const PULL_SPEED := 240.0
const GOO_SLOW := 0.6

var world: World
var from := Vector2.ZERO
var to := Vector2.ZERO
var fuse := 1.0
var radius := 56.0
var dmg := 10.0
var peer := 0  ## who threw it (World.attacker)
var visual_only := false  ## client copy: the host sends the explosion
var cluster := false  ## upgrade: 3 smaller blasts follow
var vortex := 0.0  ## side-grade: sticks to the first monster it touches, and pulls the others from that far
var napalm := 0.0  ## side-grade: leaves flames for that long
var goo := 0.0  ## a turret's bomb: no blast, a circle that slows, for that long
var strike: Strike
var _pull_t := 0.0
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
	if stuck == null and vortex > 0.0:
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
	elif vortex > 0.0 and _landed:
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
	if vortex > 0.0 and not visual_only:
		_pull(delta)
	if _t >= fuse:
		if not visual_only:
			world.attacker = peer
			world.strike = strike
			if goo > 0.0:
				world.spawn_hazard(to, radius, goo, 0.0, GOO_SLOW, "goo")
				world.sfx_at("vacuum", to, -10.0, 0.5)
			else:
				world.explode(to, radius, dmg)
			if napalm > 0.0:
				world.spawn_hazard(to, radius, napalm, 2.0, 0.0, "flames")
			if cluster:
				world.cluster_explode(to, radius, dmg)
			world.strike = null
			world.attacker = 0
		queue_free()


## everything around is drawn to it
func _pull(delta: float) -> void:
	_pull_t -= delta
	if _pull_t <= 0.0:
		_pull_t = 0.3
		world.fx_ring(to, vortex, 0.3, Color(0.6, 0.75, 1.0), true)
		world.sfx_at("vacuum", to, -8.0, 0.2)
	for e: Enemy in world.enemies:
		var off := to - e.global_position
		if e == stuck or e.dead or e.heavy or e.disguised or off.length() > vortex or not world.has_los(to, e.global_position):
			continue
		e.knock = off.normalized() * minf(PULL_SPEED, off.length() * 7.0)
		e.stun_for(0.1)


## the fuse starts burning
func _land() -> void:
	_landed = true
	_t = 0.0
	_ring = Ring.new()
	_ring.radius = radius
	_ring.duration = fuse
	_ring.color = Color(1.0, 0.6, 0.2) if goo <= 0.0 else Color(0.35, 0.7, 1.0)
	_ring.target = self
	get_parent().add_child(_ring)
