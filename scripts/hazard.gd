class_name Hazard
extends Node2D
## A burning / poisonous patch on the floor (skill upgrades). Hurts monsters standing in it
## (damage per second), optionally slowing them. Drawn unlit; client copies are visual only.

const TICK := 0.25
const COLORS := {
	"fire": Color(1.0, 0.45, 0.12),
	"flames": Color(1.0, 0.35, 0.08),
	"poison": Color(0.45, 1.0, 0.3),
}

var world: World
var radius := 12.0
var life := 3.0
var dps := 2.0
var slows := false
var kind := "fire"
var visual_only := false
var _t := 0.0
var _tick := 0.0
var _seed := 0.0


func _ready() -> void:
	_seed = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()
	if visual_only:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	for e: Enemy in world.enemies.duplicate():
		if e.dead:
			continue
		if e.global_position.distance_to(global_position) <= radius + e.hurt_radius * 0.5:
			if slows:
				e.slow_for(0.6)
			e.take_damage(dps * TICK, Vector2.ZERO, 0.0)


func _draw() -> void:
	var c: Color = COLORS.get(kind, Color.WHITE)
	var fade := clampf((life - _t) / 0.6, 0.0, 1.0) * clampf(_t / 0.15, 0.0, 1.0)
	var flick := 0.75 + 0.25 * sin((_t + _seed) * 17.0)
	draw_circle(Vector2.ZERO, radius, Color(c, 0.16 * fade * flick))
	# licks of flame (or bubbles) spread over the area
	var n := clampi(int(radius * radius / 60.0), 4, 60)
	for i in n:
		var a := float(i) * 2.399 + _seed  # golden-angle spiral
		var r := radius * sqrt((float(i) + 0.5) / n)
		var p := Vector2.from_angle(a) * r
		var h := (2.0 + 2.5 * absf(sin((_t * 6.0 + i) * 1.3))) * fade
		draw_line(p, p + Vector2(0, -h), Color(c.lightened(0.3), 0.8 * fade), 1.5)
	if kind == "flames":
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(c, 0.6 * fade), 1.5)
