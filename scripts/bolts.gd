class_name Bolts
extends Node2D
## Upgraded shock burst: 3 electric bolts circling a player for a few seconds.
## Each bolt hurts and slows the monsters it touches. Client copies are visual only.

const COUNT := 3
const ORBIT := 26.0
const SPIN := 5.0  ## radians per second
const HIT_RADIUS := 8.0
const DMG := 1.0
const HIT_EVERY := 0.4  ## per monster

var world: World
var player: Player
var life := 5.0
var visual_only := false
var _t := 0.0
var _hit_at: Dictionary = {}  ## enemy instance id -> next time it can be hit


func _process(delta: float) -> void:
	_t += delta
	if _t >= life or not is_instance_valid(player) or player.dead:
		queue_free()
		return
	global_position = player.global_position + Vector2(0, -8)
	queue_redraw()
	if visual_only:
		return
	for i in COUNT:
		var bolt := player.global_position + _offset(i)
		for e: Enemy in world.enemies.duplicate():
			if e.dead or e.global_position.distance_to(bolt) > HIT_RADIUS + e.hurt_radius:
				continue
			var key := e.get_instance_id()
			if _t < float(_hit_at.get(key, 0.0)):
				continue
			_hit_at[key] = _t + HIT_EVERY
			e.slow_for(1.0)
			world.attacker = player.peer_id
			e.take_damage(DMG, (e.global_position - player.global_position).normalized(), 40.0)
			world.attacker = 0
			world.spawn_spark(e.global_position + Vector2(0, -10))


func _offset(i: int) -> Vector2:
	return Vector2.from_angle(_t * SPIN + TAU * i / COUNT) * ORBIT


func _draw() -> void:
	var fade := clampf((life - _t) / 0.4, 0.0, 1.0)
	for i in COUNT:
		var p := _offset(i)
		var c := Color(0.55, 0.85, 1.0, fade)
		draw_circle(p, 3.0, c)
		draw_circle(p, 1.5, Color(1, 1, 1, fade))
		# a jagged little arc trailing behind
		var prev := p
		for k in 3:
			var q := Vector2.from_angle(_t * SPIN + TAU * i / COUNT - 0.15 * (k + 1)) * ORBIT \
				+ Vector2(randf_range(-2, 2), randf_range(-2, 2))
			draw_line(prev, q, Color(c, 0.7 * fade), 1.0)
			prev = q
