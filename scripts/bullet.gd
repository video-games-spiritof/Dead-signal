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
var knock := 30.0
var height := 11.0


func _ready() -> void:
	rotation = vel.angle()
	position = ground + Vector2(0, -height)


func _physics_process(delta: float) -> void:
	var from := ground
	var to := ground + vel * delta
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	var hit := world.space().intersect_ray(q)
	var end: Vector2 = to if hit.is_empty() else hit["position"]
	if team == 0:
		var e := world.enemy_on_segment(from, end)
		if e:
			e.take_damage(dmg, vel.normalized(), knock)
			queue_free()
			return
	elif world.player_on_segment(from, end, 7.0):
		world.player.hurt(int(dmg), vel.normalized())
		world.spawn_blood(end, vel.normalized(), 4, true)
		queue_free()
		return
	if not hit.is_empty():
		if team == 0:
			world.spawn_spark(end + Vector2(0, -height))
		else:
			world.spawn_blood_decal(end, true)
		queue_free()
		return
	ground = to
	life -= delta
	if life <= 0.0:
		if team == 1:
			world.spawn_blood_decal(ground, true)
		queue_free()
		return
	position = ground + Vector2(0, -height)
