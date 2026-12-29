class_name Creation
extends Node2D
## What White puts down (mine, turret, mirror): monsters go for it and can destroy it.

var world: World
var puppet := false  ## client copy: only shown, the host runs it
var hp := 1.0
var dead := false
var hit_at := Vector2(0, -10)  ## where the sparks fly when it's hit
var pose: Pose
var _flash := 0.0


func _ready() -> void:
	pose = Pose.new()
	add_child(pose)


## its colour: white for a moment when it's hit
func _tint(delta: float, usual: Color = Color.WHITE) -> void:
	_flash -= delta
	pose.modulate = Color(4, 4, 4) if _flash > 0.0 else usual


func take_damage(amount: float, attacker: Node = null) -> void:
	if dead or puppet:
		return
	hp -= amount
	_flash = 0.1
	world.spawn_spark(global_position + hit_at)
	world.sfx_at("hit", global_position, -4.0)
	if attacker is Enemy:
		(attacker as Enemy).reveal(5.0)
	if hp <= 0.0:
		dead = true
		world.minimap_ping(global_position, Color(1.0, 0.3, 0.25))
		world.sfx_at("snap", global_position, 0.0)
		queue_free()
