class_name SpikeTrap
extends Sprite2D
## White's snare trap (permanent, no limit, but monsters can destroy it).
## Monsters stepping on it are slowed by 70% for a few seconds; whatever it catches,
## or whatever destroys it, shows up on the minimap for a while.

const TRIGGER_RADIUS := 11.0
const REARM := 1.5
const CHECK_EVERY := 0.1
const REVEAL_TIME := 5.0
const CRAWL_RANGE := 90.0
const CRAWL_SPEED := 48.0

var world: World
var puppet := false  ## client copy: drawn only
var slow_time := 4.0
var crawl := false  ## upgrade: crawls like a spider toward monsters nearby
var net_pos := Vector2.ZERO  ## client: where the host says this (crawling) snare is
var _prey: Enemy
var _legs := 0.0
var hp := 3.0
var dead := false
var _cd := 0.0
var _check := 0.0
var _flash := 0.0


func _ready() -> void:
	texture = preload("res://assets/sprites/trap.png")
	hframes = 2
	offset = Vector2(0, -4)
	_check = randf() * CHECK_EVERY
	net_pos = position


func take_damage(amount: float, attacker: Node = null) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.1
	if attacker is Enemy:
		(attacker as Enemy).reveal(REVEAL_TIME)
	if hp <= 0.0:
		dead = true
		world.minimap_ping(global_position, Color(1.0, 0.3, 0.25))
		world.spawn_spark(global_position + Vector2(0, -4))
		world.sfx_at("snap", global_position, 0.0)
		queue_free()


func _physics_process(delta: float) -> void:
	_cd -= delta
	_flash -= delta
	frame = 1 if _cd > 0.0 else 0
	modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	_check -= delta
	if puppet:
		if crawl and position.distance_to(net_pos) > 0.3:
			position = position.lerp(net_pos, minf(1.0, delta * 12.0))
			_wiggle(delta)
		return
	if crawl and _cd <= 0.0:
		_crawl(delta)
	if _cd > 0.0 or _check > 0.0:
		return
	_check = CHECK_EVERY  # cheap: no need to scan monsters every frame
	for e: Enemy in world.enemies:
		if e.dead:
			continue
		var r := TRIGGER_RADIUS + e.body_radius
		if e.global_position.distance_squared_to(global_position) < r * r:
			_cd = REARM
			e.slow_for(slow_time)
			e.reveal(REVEAL_TIME)
			world.sfx_at("snap", global_position, -4.0)
			world.minimap_ping(global_position, Color(0.4, 1.0, 0.5))
			return


## upgrade: scuttle toward the nearest monster in range (only on the floor, never through walls)
func _crawl(delta: float) -> void:
	if _check <= 0.0 and (_prey == null or not is_instance_valid(_prey) or _prey.dead):
		_prey = null
		var best := CRAWL_RANGE
		for e: Enemy in world.enemies:
			if e.dead:
				continue
			var d := e.global_position.distance_to(global_position)
			if d < best and world.has_los(global_position, e.global_position):
				best = d
				_prey = e
	if _prey == null or not is_instance_valid(_prey) or _prey.dead:
		return
	var to := _prey.global_position - global_position
	if to.length() > CRAWL_RANGE * 1.5:
		_prey = null
		return
	var step := to.limit_length(CRAWL_SPEED * delta)
	global_position = world.ray_end(global_position, global_position + step)
	_wiggle(delta)


func _wiggle(delta: float) -> void:
	_legs += delta * 20.0
	rotation = sin(_legs) * 0.25
