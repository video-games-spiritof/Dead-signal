class_name Bullet
extends Node2D
## Projectile simulated on the ground plane (where bodies are), drawn `height` px above it.
## team 0 = player bullets (hit monsters), team 1 = monster bile (hits the player).

var world: World
var look := "bullet"  ## what View3D draws
var ground := Vector2.ZERO
var vel := Vector2.ZERO
var dmg := 1.0
var life := 0.5
var team := 0
var peer := 0  ## the player it belongs to (World.attacker)
var strike: Strike
var slow_on_hit := 0.0  ## syringes slow the player they hit
var venom := false  ## syringes: what it does, it does again every second for World.VENOM_TIME
var knock := 30.0
var height := 11.0
var bounces := 0  ## ricochet: walls left to bounce off
var slam := false  ## breacher: what it hits is hurt if it flies into a wall
var visual_only := false  ## client copy: no damage, just stops where the host's would
var retarget := 0.0  ## > 0: after this many seconds of flight it turns once toward the nearest player


func _ready() -> void:
	position = ground


func _physics_process(delta: float) -> void:
	if retarget > 0.0:
		retarget -= delta
		if retarget <= 0.0:
			var p := world.nearest_player(ground)
			if p:
				vel = (p.global_position - ground).normalized() * vel.length()
	var from := ground
	var to := ground + vel * delta
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	var hit := world.space().intersect_ray(q)
	var end: Vector2 = to if hit.is_empty() else hit["position"]
	if team == 0:
		var e := world.enemy_on_segment(from, end)
		if e:
			if not visual_only:
				world.attacker = peer
				world.strike = strike
				e.take_damage(dmg, vel.normalized(), knock)
				world.strike = null
				world.attacker = 0
				if slam:
					e.thrown(peer)
			queue_free()
			return
	else:
		var hit_p := world.player_on_segment(from, end)
		if hit_p:
			if not visual_only:
				var whole := hit_p.hp + hit_p.shield + hit_p.armor
				hit_p.hurt(dmg, vel.normalized())
				if venom and hit_p.hp + hit_p.shield + hit_p.armor < whole:
					hit_p.poison(dmg)
				if slow_on_hit > 0.0:
					hit_p.slow_down(slow_on_hit)
				world.spawn_blood(end, vel.normalized(), 4, true)
			queue_free()
			return
	if not hit.is_empty():
		if bounces > 0:
			bounces -= 1
			dmg *= 1.5
			life = maxf(life, 0.3)
			vel = vel.bounce(hit["normal"])
			ground = end + (hit["normal"] as Vector2) * 1.5
			position = ground
			world._spark_local(end)
			return
		if team == 0:
			world._spark_local(end)  # each machine draws its own sparks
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
	position = ground
