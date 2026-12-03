class_name WebSnare
extends Sprite2D
## White's web: monsters inside are slowed down a lot until it dissolves.

var world: World
var life := 14.0
var radius := 40.0


func _ready() -> void:
	texture = preload("res://assets/sprites/web.png")
	scale = Vector2.ONE * (radius / 20.0)
	modulate.a = 0.85


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if life < 2.0:
		modulate.a = life / 2.0 * 0.85
	for e: Enemy in world.enemies:
		if not e.dead and e.global_position.distance_to(global_position) < radius:
			e.slow_for(0.2)
