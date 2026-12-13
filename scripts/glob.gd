class_name AcidGlob
extends Node2D
## A glob of alien acid lobbed in an arc. Its landing spot is marked on the floor while it flies,
## so you can step out of the way. On landing (host) it leaves an acid pool that hurts players.

const POOL_RADIUS := 18.0
const POOL_LIFE := 4.0

var world: World
var from := Vector2.ZERO
var to := Vector2.ZERO
var flight := 0.75
var dmg_mult := 1.0  ## the spitter's stats-menu damage multiplier, passed on to the pool
var visual_only := false
var _t := 0.0


func _ready() -> void:
	global_position = from


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / flight, 0.0, 1.0)
	global_position = from.lerp(to, k)
	queue_redraw()
	if k >= 1.0:
		if not visual_only:
			world.sfx_at("splat", to, -2.0, 0.15)
			world.hostile_mult = dmg_mult
			world.spawn_hazard(to, POOL_RADIUS, POOL_LIFE, 0.0, false, "acid")
			world.hostile_mult = 1.0
		queue_free()


func _draw() -> void:
	var k := clampf(_t / flight, 0.0, 1.0)
	var lift := sin(k * PI) * 34.0 + 8.0
	var land := to - global_position
	draw_arc(land, POOL_RADIUS * (0.4 + 0.6 * k), 0.0, TAU, 20, Color(0.65, 1.0, 0.25, 0.25 + 0.45 * k), 1.0)
	draw_circle(Vector2.ZERO, 2.5, Color(0, 0, 0, 0.35))  # shadow
	draw_circle(Vector2(0, -lift), 3.5, Color(0.6, 0.95, 0.2))
	draw_circle(Vector2(-1, -lift - 1), 1.2, Color(0.9, 1.0, 0.7))
