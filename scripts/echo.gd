class_name Echo
extends PurpleBody
## Purple's Echo (Vision side-grade): a ghost that walks the recorded path from `start` and slashes when he
## did, for part of the damage, while he keeps playing. Nothing can hit it. Host only; clients just see it move.

var start := Vector2.ZERO
var rel: Array[Vector2] = []  ## where he was each frame, from the start of the recording
var hits: Array = []  ## [frame, aim, charged]
var _i := 0


func _ready() -> void:
	super()
	body_no = 0  # no number over its head
	invisible = true  # see-through, and monsters ignore it


func _physics_process(_delta: float) -> void:
	if puppet or dead:
		return
	var p := owner_player
	if not is_instance_valid(p) or p.dead or _i >= rel.size() or not p.tool(3).has("echo"):
		dead = true
		world.spawn_spark(global_position + Vector2(0, -10))
		queue_free()
		return
	global_position = world.ray_end(global_position, start + rel[_i])
	while not hits.is_empty() and int(hits[0][0]) <= _i:
		var h: Array = hits.pop_front()
		var turn := world.attacker
		world.attacker = owner_peer
		p.saber_hit(global_position, h[1], bool(h[2]), float(p.tool(3)["echo"]))
		world.attacker = turn
	_i += 1
