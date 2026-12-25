class_name GrappleHook
extends Node2D
## Red's grapple. Flies out fast; when it bites a wall, object (terminal) or monster, the player is
## reeled in to it. A monster that gets hooked takes damage and is stunned. As a harpoon (side-grade), it reels the monster in to Red instead, and Swap has
## them trade places; bosses and anything bolted down still pull him to them.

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
var harpoon := false
var swap := false  ## side-grade: they trade places
var strike: Strike
var _from := Vector2.ZERO  ## swap: where each of them was, and how far along they are
var _to := Vector2.ZERO
var _along := 0.0
var _reel_t := 0.0
var _state := "fly"  # fly | attached | retract
var _travelled := 0.0


func _ready() -> void:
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
			var e := world.enemy_on_segment(from, end)
			if e:
				target_enemy = e
				e.stun_for(stun)
				world.attacker = player.peer_id
				world.strike = strike
				e.take_damage(dmg, dir, 0.0)
				world.strike = null
				world.attacker = 0
				if swap and not e.heavy:
					ground = e.global_position
					world.sfx_at("clank", ground, 0.0, 0.1)
					_state = "retract"
					if not e.dead:
						_state = "swap"
						_from = player.global_position
						_to = ground
						player.start_pull(self)
				elif harpoon and not e.heavy:
					_state = "retract" if e.dead else "reel"
					ground = e.global_position
					world.sfx_at("clank", ground, 0.0, 0.1)
				else:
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
		"reel":
			_reel(delta)
		"swap":
			_trade(delta)
		"retract":
			ground = ground.move_toward(player.global_position, speed * 1.5 * delta)
			if ground.distance_to(player.global_position) < 8.0:
				queue_free()
				return
	global_position = ground


func reeling() -> bool:
	return _state == "reel"


func swapping() -> bool:
	return _state == "swap"


## swap: Red flies to where the monster was while it's dragged to where he stood (over anything low)
func _trade(delta: float) -> void:
	_along = minf(1.0, _along + pull_speed * delta / maxf(1.0, _from.distance_to(_to)))
	player.global_position = _from.lerp(_to, _along)
	if is_instance_valid(target_enemy) and not target_enemy.dead:
		target_enemy.global_position = _to.lerp(_from, _along)
		target_enemy.knock = Vector2.ZERO
		target_enemy.stun_for(stun if _along >= 1.0 else 0.2)
		ground = target_enemy.global_position
	if _along >= 1.0:
		player.end_swap()
		queue_free()


## harpoon: drag the monster to Red's feet
func _reel(delta: float) -> void:
	if not is_instance_valid(target_enemy) or target_enemy.dead:
		_state = "retract"
		return
	if _reel_t == 0.0 and player.tool(2).has("haste"):
		player.boost(float(player.tool(2)["haste"]) + 0.3, 2.0)
	_reel_t += delta
	ground = target_enemy.global_position
	var to := player.global_position - ground
	if to.length() <= 14.0 + target_enemy.body_radius or _reel_t > 0.9:
		target_enemy.knock = Vector2.ZERO
		target_enemy.stun_for(stun)
		queue_free()
		return
	target_enemy.knock = to.normalized() * pull_speed
	target_enemy.stun_for(0.2)


func _attach(point: Vector2) -> void:
	_state = "attached"
	ground = point
	world.sfx_at("clank", point, 0.0, 0.1)
	world.spawn_spark(point)
	player.start_pull(self)
