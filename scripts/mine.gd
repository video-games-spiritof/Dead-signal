class_name Mine
extends Node2D
## White's mine (max 5, a 6th replaces the oldest). Explodes when a monster steps on it:
## small damage, slows everything in the blast and shows them on the minimap.
## Upgrade (seek): hidden underground (monsters can't see or attack it); when a monster comes
## close it pops out and scuttles toward it to explode.

const CHECK_EVERY := 0.1
const SEEK_RANGE := 80.0
const SEEK_SPEED := 70.0
const REVEAL_TIME := 5.0

var world: World
var puppet := false  ## client copy: drawn only (a seeking mine's position comes from the host)
var dmg := 2.0
var blast := 30.0
var slow_time := 4.0
var seek := false
var root := 0.0  ## bear trap: holds what it catches for this long
var pact := false  ## what dies while it slows it gets up on White's side
var emerged := false  ## seek: out of the ground, running
var buried := false  ## seek: underground, invisible to monsters
var net_pos := Vector2.ZERO
var hp := 3.0
var dead := false
var pose: Pose
var _check := 0.0
var _prey: Enemy
var _t := 0.0
var _flash := 0.0


func _ready() -> void:
	pose = Pose.new()
	pose.hframes = 2
	add_child(pose)
	buried = seek
	net_pos = position
	_check = randf() * CHECK_EVERY


func _physics_process(delta: float) -> void:
	_t += delta
	_flash -= delta
	buried = seek and not emerged
	pose.frame = int(_t * (8.0 if emerged else 1.5)) % 2
	pose.modulate = Color(4, 4, 4) if _flash > 0.0 else Color(1, 1, 1, 0.22 if buried else 1.0)
	if puppet:
		position = position.lerp(net_pos, minf(1.0, delta * 12.0))
		return
	_check -= delta
	if emerged:
		_run(delta)
		return
	if _check > 0.0:
		return
	_check = CHECK_EVERY
	for e: Enemy in world.enemies:
		if e.dead or e.disguised:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < 7.0 + e.hurt_radius:
			_detonate()
			return
		if seek and d < SEEK_RANGE and world.has_los(global_position, e.global_position):
			emerged = true
			_prey = e
			world.sfx_at("snap", global_position, -4.0, 0.4)
			world.spawn_spark(global_position)
			return


func _run(delta: float) -> void:
	if not is_instance_valid(_prey) or _prey.dead:
		_prey = null
		for e: Enemy in world.enemies:  # chase the next closest
			if not e.dead and not e.disguised and e.global_position.distance_to(global_position) < SEEK_RANGE * 1.5:
				_prey = e
				break
		if _prey == null:
			return
	var to := _prey.global_position - global_position
	if to.length() < 7.0 + _prey.hurt_radius:
		_detonate()
		return
	global_position = world.ray_end(global_position, global_position + to.limit_length(SEEK_SPEED * delta))


func _detonate() -> void:
	if dead:
		return
	dead = true
	var caught := world.enemies.filter(func(e: Enemy) -> bool:
		return not e.dead and e.global_position.distance_to(global_position) <= blast + e.hurt_radius)
	if pact:  # before the blast: what it kills counts
		for e: Enemy in caught:
			e.pact_t = slow_time
			e.pact_peer = int(get_meta("owner", 0))
	world.attacker = int(get_meta("owner", 0))
	world.explode(global_position, blast, dmg)
	world.attacker = 0
	for e: Enemy in caught:
		if not e.dead:
			e.slow_for(slow_time)
			e.reveal(REVEAL_TIME)
			if root > 0.0:
				e.root_for(root)
	if root > 0.0:
		world.sfx_at("snap", global_position, 2.0, -0.3)
		world.fx_ring(global_position, blast, 0.4, Color(1.0, 0.75, 0.35), true)
	world.minimap_ping(global_position, Color(0.3, 1.0, 0.35))
	queue_free()


## monsters can destroy it (not while it hides underground)
func take_damage(amount: float, attacker: Node = null) -> void:
	if dead or puppet or buried:
		return
	hp -= amount
	_flash = 0.1
	world.spawn_spark(global_position)
	world.sfx_at("hit", global_position, -4.0)
	if attacker is Enemy:
		(attacker as Enemy).reveal(REVEAL_TIME)
	if hp <= 0.0:
		dead = true
		world.minimap_ping(global_position, Color(1.0, 0.3, 0.25))
		world.sfx_at("snap", global_position, 0.0)
		queue_free()
