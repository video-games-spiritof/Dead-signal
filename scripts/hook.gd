class_name GrappleHook
extends Node2D
## Red's grapple. Flies out fast; when it bites a wall, object (terminal) or monster, the player is
## reeled in to it. A monster that gets hooked takes damage and is stunned. A med pack is the other
## way round: the hook snatches it and brings it back to Red (used at once if hurt, else dropped
## at his feet).
## Lives in the glow layer; draws the rope from the gun to the hook head.

const HEIGHT := 11.0

var world: World
var player: Player
var ground := Vector2.ZERO  ## hook head on the ground plane
var dir := Vector2.RIGHT
var speed := 620.0
var max_range := 230.0
var dmg := 2.0
var stun := 0.5
var pull_speed := 430.0
var target_enemy: Enemy
var carrying := false  ## bringing a med pack back
var _state := "fly"  # fly | attached | retract
var _travelled := 0.0
var _head: Sprite2D


func _ready() -> void:
	_head = Sprite2D.new()
	_head.texture = preload("res://assets/sprites/hook.png")
	add_child(_head)
	world.sfx_at("zip", ground, -2.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.dead:
		queue_free()
		return
	match _state:
		"fly":
			var from := ground
			var to := ground + dir * speed * delta
			var q := PhysicsRayQueryParameters2D.create(from, to, 1)
			var hit := world.space().intersect_ray(q)
			var end: Vector2 = to if hit.is_empty() else hit["position"]
			var e := world.enemy_on_segment(from, end, HEIGHT)
			var med := world.medpack_on_segment(from, end)
			if med and (e == null or from.distance_to(med.global_position) < from.distance_to(e.global_position)):
				_grab_med(med)
			elif e:
				target_enemy = e
				e.stun_for(stun)
				world.attacker = player.peer_id
				e.take_damage(dmg, dir, 0.0)
				world.attacker = 0
				_attach(e.global_position)
			elif not hit.is_empty():
				_attach(end - dir * 6.0)
			else:
				ground = to
				_travelled += speed * delta
				if _travelled >= max_range:
					_state = "retract"
		"attached":
			if is_instance_valid(target_enemy) and not target_enemy.dead:
				ground = target_enemy.global_position
			if not player.pulling:
				queue_free()
				return
		"retract":
			ground = ground.move_toward(player.global_position, speed * 1.5 * delta)
			if ground.distance_to(player.global_position) < 8.0:
				if carrying:
					_deliver_med()
				queue_free()
				return
	_head.global_position = ground + Vector2(0, -HEIGHT)
	_head.rotation = dir.angle()
	queue_redraw()


## snatch a med pack: it rides the hook back
func _grab_med(med: Node2D) -> void:
	carrying = true
	_state = "retract"
	ground = med.global_position
	med.queue_free()  # clients drop it with the next snapshot
	_head.texture = preload("res://assets/sprites/medpack.png")
	_head.offset = Vector2(0, 4)
	world.sfx_at("clank", ground, 0.0, 0.3)
	if player.has_up(2):  # upgraded grapple: a catch counts as a successful grapple
		player.boost(float(player.tool(2)["haste"]) + 0.3, 2.0)


## the med pack reached Red: used at once if he's hurt, otherwise left at his feet
func _deliver_med() -> void:
	if player.hp < player.max_hp and player.can_use_medpack():
		var amount := player.heal_amount()
		player.heal(amount)
		world.sfx_from(player, "heal", 0.0, 0.0)
		world.say_to(player, "+%d HP" % amount, Color(0.5, 1.0, 0.6))
	else:
		world.spawn_medpack(world.ray_end(player.global_position, player.global_position + player.aim * 14.0))


func _attach(point: Vector2) -> void:
	_state = "attached"
	ground = point
	world.sfx_at("clank", point, 0.0, 0.1)
	world.spawn_spark(point + Vector2(0, -HEIGHT))
	player.start_pull(self)


func _draw() -> void:
	var a := player.hand_global() + dir * 10.0
	var b := ground + Vector2(0, -HEIGHT)
	draw_line(a, b, Color(0.75, 0.7, 0.55), 1.0)
