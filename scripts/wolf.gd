class_name Wolf
extends CharacterBody2D
## White's cybernetic wolf. Runs to the nearest monster and bites it; when there's nothing
## to hunt it stays near its owner. Monsters attack it like White's builds (it has real health).
## Pups (upgrade) are smaller wolves with the base stats that follow the leader.
## Spiders (Purple's upgraded net) are tiny mechanical spiders: they go for the netted monster
## (`prey`) first, slow what they bite, and fall apart after SPIDER_LIFE seconds.

## Alpha (side-grade): big and slow, monsters go for it first (World.lure_for). Martyr: explodes when killed.
## Thralls (Pact) are monsters that got up again: same body, on White's side for THRALL_LIFE seconds.

const SPIDER_LIFE := 10.0
const THRALL_LIFE := 15.0
## the monsters a pact can bring back (their place in this list is what the network sends)
const THRALLS: Array[String] = ["zombie", "dog", "mutant", "baby", "fury_baby", "robot", "drone", "spitter", "mimic",
	"patient", "screamer", "skeleton", "wraith", "skeleton_mage"]
const MARTYR_BLAST := 40.0

const HUNT_RANGE := 420.0
const BITE_RANGE := 14.0
const BITE_EVERY := 1.0

var world: World
var owner_player: Player
var leader: Wolf  ## pups: the big wolf they follow
var pup := false
var spider := false
var alpha := false
var thrall := ""  ## the monster it was
var martyr := 0.0  ## damage of its last explosion
var prey: Enemy  ## spiders: the monster caught in the net
var _life := SPIDER_LIFE
var net_id := 0
var puppet := false  ## client copy: follows net_pos
var net_pos := Vector2.ZERO
var hp := 2.5
var dmg := 1.5
var run_speed := 164.0
var dead := false
var pose: Pose
var _target: Enemy
var _retarget := 0.0
var _bite_t := 0.0
var _anim := 0.0
var _flash := 0.0
var _path: PackedVector2Array = []
var _path_i := 0
var _repath := 0.0
var _side := Vector2.ZERO  ## where it idles around its owner


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0 if puppet else 1 | World.LAYER_LOW  # walls and props
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 4.0
	shape.shape = circle
	add_child(shape)
	pose = Pose.new()
	pose.hframes = 4
	if pup:
		pose.scale = Vector2(0.75, 0.75)
		add_child(pose)
	var eye := Lamp.new()  # faint cyan glow so it reads in the dark
	eye.reach = 1.0
	eye.color = Color(0.9, 0.4, 1.0) if spider or thrall != "" else Color(0.4, 0.9, 1.0)
	eye.energy = 0.8
	if alpha:
		eye.reach = 2.0
	if thrall != "":
		_life = THRALL_LIFE
	eye.position = Vector2(0, -12)
	add_child(eye)
	_side = Vector2.from_angle(randf() * TAU) * 18.0
	net_pos = position


func _physics_process(delta: float) -> void:
	_flash -= delta
	pose.modulate = Color(4, 4, 4) if _flash > 0.0 else (Color(0.75, 0.55, 1.6) if thrall != "" else Color.WHITE)
	if puppet:
		var step := net_pos - position
		position = position.lerp(net_pos, minf(1.0, delta * 15.0))
		_animate(delta, step / maxf(delta, 0.001))
		return
	if spider or thrall != "":
		_life -= delta
		if _life <= 0.0:
			dead = true
			world.spawn_spark(global_position + Vector2(0, -4))
			queue_free()
			return
	_bite_t -= delta
	_retarget -= delta
	if not is_instance_valid(_target) or _target.dead or _retarget <= 0.0:
		_retarget = 0.4
		_target = _find_target()
	var goal: Vector2
	if is_instance_valid(_target):
		goal = _target.global_position
	elif pup and is_instance_valid(leader) and not leader.dead:
		goal = leader.global_position + _side
	elif is_instance_valid(owner_player) and not owner_player.dead:
		goal = owner_player.global_position + _side
	else:
		goal = global_position
	var dir := Vector2.ZERO
	var far := global_position.distance_to(goal)
	if far > (BITE_RANGE * 0.6 if _target else 10.0):
		dir = _path_dir(goal, delta)
	velocity = dir * run_speed * (1.0 if _target or far > 60.0 else 0.6)
	move_and_slide()
	_animate(delta, velocity)
	if is_instance_valid(_target) and _bite_t <= 0.0 and global_position.distance_to(_target.global_position) \
			< BITE_RANGE + _target.hurt_radius + (5.0 if alpha else 0.0):
		_bite_t = BITE_EVERY
		world.attacker = owner_player.peer_id if is_instance_valid(owner_player) else 0
		_target.take_damage(dmg, (_target.global_position - global_position).normalized(), 0.0 if spider else 30.0)
		world.attacker = 0
		if spider:  # it ties the monster down
			_target.slow_for(1.2)
			world.sfx_at("snap", global_position, -10.0, 0.4)
		elif thrall != "":
			world.sfx_at("hit", global_position, -6.0, 0.2)
		else:
			world.sfx_at("bark", global_position, -8.0, -0.2 if alpha else 0.3)


func _find_target() -> Enemy:
	if spider and is_instance_valid(prey) and not prey.dead:
		return prey
	var best: Enemy = null
	var best_d := HUNT_RANGE
	for e: Enemy in world.enemies:
		if e.dead or e.disguised:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## straight line when it can see the goal, otherwise the A* path (like the monsters)
func _path_dir(goal: Vector2, delta: float) -> Vector2:
	if world.has_los(global_position, goal):
		_path = PackedVector2Array()
		return (goal - global_position).normalized()
	_repath -= delta
	if _repath <= 0.0 or _path_i >= _path.size():
		_repath = 0.5
		_path = world.find_path(global_position, goal)
		_path_i = 1
	while _path_i < _path.size() and global_position.distance_to(_path[_path_i]) < 6.0:
		_path_i += 1
	if _path_i < _path.size():
		return (_path[_path_i] - global_position).normalized()
	return (goal - global_position).normalized()


func _animate(delta: float, vel: Vector2) -> void:
	if vel.length() > 5.0:
		_anim += delta * 12.0
		pose.flip_h = vel.x < 0.0
	pose.frame = int(_anim) % 4 if thrall != "mimic" else 2 + int(_anim) % 2  # a mimic's first two are a crate


## monsters bite back (it's one of White's creations: they target it like a build)
func take_damage(amount: float, attacker: Node = null) -> void:
	if dead or puppet:
		return
	hp -= amount
	_flash = 0.1
	world.spawn_spark(global_position + Vector2(0, -10))
	world.sfx_at("clank", global_position, -6.0)
	if attacker is Enemy and not is_instance_valid(_target):
		_target = attacker as Enemy
	if hp <= 0.0:
		dead = true
		world.spawn_spark(global_position + Vector2(0, -8))
		world.spawn_spark(global_position + Vector2(4, -12))
		world.sfx_at("snap", global_position, 0.0)
		if martyr > 0.0:
			var turn := world.attacker
			world.attacker = owner_player.peer_id if is_instance_valid(owner_player) else 0
			world.explode(global_position, MARTYR_BLAST, martyr)
			world.attacker = turn
		queue_free()
