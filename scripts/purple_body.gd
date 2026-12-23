class_name PurpleBody
extends Node2D
## One of Purple's bodies that he isn't controlling right now (clone skill, see Player). It stands
## where it was left; monsters can attack it like a build (unless it's invisible). Bodies are
## numbered I (the original), II and III; only Purple's own player sees the numbers. If body I
## dies, every clone dies with it. Replicated as a structure ("clone"); its position, number and
## invisibility ride in the snapshot.

const ROMAN: Array[String] = ["", "I", "II", "III"]

var world: World
var owner_player: Player  ## host: the Purple player this body belongs to
var owner_peer := 1
var hp := 15.0
var max_hp := 15.0
var body_no := 1
var invisible := false
var dead := false
var puppet := false
var net_pos := Vector2.ZERO
var pose: Pose
var _flash := 0.0


func _ready() -> void:
	net_pos = position
	pose = Pose.new()
	pose.hframes = 4
	pose.vframes = 3
	add_child(pose)


func _process(delta: float) -> void:
	if puppet:
		position = net_pos if position.distance_to(net_pos) > 48.0 else position.lerp(net_pos, minf(1.0, delta * 15.0))
	_flash = maxf(0.0, _flash - delta)
	pose.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	modulate.a = 0.3 if invisible else 1.0
	if puppet or dead or not is_instance_valid(owner_player):
		return
	# upgraded vanish: an unseen body slowly heals too
	var regen := float(owner_player.tool(2).get("regen", 0.0))
	if invisible and regen > 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + regen * delta * world.heal_mult_at(global_position) \
			* Game.deal_mult(owner_peer, "heal"))


func is_decoy_blast() -> bool:
	return body_no > 1 and owner_player.tool(1).has("decoy")


## Decoy: monsters go for the clones first (never the original, nor one they can't see)
func is_decoy() -> bool:
	return body_no > 1 and not dead and not invisible and is_instance_valid(owner_player) and owner_player.tool(1).has("decoy")


## monsters attack it like a build (structure_target skips it while invisible)
func take_damage(amount: float, _attacker: Node = null) -> void:
	if dead or puppet or invisible:
		return
	hp -= amount * Game.deal_mult(owner_peer, "taken")
	_flash = 0.1
	world.spawn_blood(global_position, Vector2.ZERO, 3)
	world.sfx_at("hurt", global_position, -6.0, 0.2)
	if hp <= 0.0:
		dead = true
		world.spawn_gibs(global_position, 4)
		if is_instance_valid(owner_player):
			if is_decoy_blast():
				owner_player.decoy_blast(global_position)
			owner_player.purple_body_lost(self)
		queue_free()
