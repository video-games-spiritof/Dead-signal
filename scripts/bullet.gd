class_name Bullet
extends Sprite2D
## Projectile simulated on the ground plane (where bodies are), drawn `height` px higher.
## team 0 = player bullets (hit monsters), team 1 = monster bile (hits the player).

var world: World
var ground := Vector2.ZERO
var vel := Vector2.ZERO
var dmg := 1.0
var life := 0.5
var team := 0
var peer := 0  ## the player it belongs to (World.attacker)
var slow_on_hit := 0.0  ## sedative darts slow the player they hit
var knock := 30.0
var height := 11.0
var visual_only := false  ## client copy: no damage, just stops where the host's would
var retarget := 0.0  ## > 0: after this many seconds of flight it turns once toward the nearest player


func _ready() -> void:
	rotation = vel.angle()
	position = ground + Vector2(0, -height)


func _physics_process(delta: float) -> void:
	if retarget > 0.0:
		retarget -= delta
		if retarget <= 0.0:
			var p := world.nearest_player(ground)
			if p:
				vel = (p.global_position - ground).normalized() * vel.length()
				rotation = vel.angle()
	var from := ground
	var to := ground + vel * delta
	var q := PhysicsRayQueryParameters2D.create(from, to, 1 | World.LAYER_BULLET_COVER)
	var hit := world.space().intersect_ray(q)
	var end: Vector2 = to if hit.is_empty() else hit["position"]
	if team == 0:
		var e := world.enemy_on_segment(from, end, height)
		if e:
			if not visual_only:
				world.attacker = peer
				e.take_damage(dmg, vel.normalized(), knock)
				world.attacker = 0
			queue_free()
			return
	else:
		var hit_p := world.player_on_segment(from, end, height)
		if hit_p:
			if not visual_only:
				hit_p.hurt(dmg, vel.normalized())
				if slow_on_hit > 0.0:
					hit_p.slow_down(slow_on_hit)
				world.spawn_blood(end, vel.normalized(), 4, true)
			queue_free()
			return
	if not hit.is_empty():
		if team == 0:
			world._spark_local(end + Vector2(0, -height))  # each machine draws its own sparks
		elif not visual_only:
			world.spawn_blood_decal(end, true)
		queue_free()
		return
	ground = to
	life -= delta
	if life <= 0.0:
		if team == 1 and not visual_only:
			world.spawn_blood_decal(ground, true)
		queue_free()
		return
	position = ground + Vector2(0, -height)
