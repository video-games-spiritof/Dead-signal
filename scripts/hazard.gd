class_name Hazard
extends Node2D
## A burning / poisonous patch on the floor (skill upgrades). Hurts monsters standing in it
## (damage per second), optionally slowing them. Drawn unlit; client copies are visual only.
## kind "acid" is the aliens' poison pool instead: it hurts players (ACID_DAMAGE per tick), not monsters.
## "hellfire" (War) burns players for HELLFIRE_DAMAGE per tick; "grain" (Famine) halves their speed.
## PLAYER_DOT kinds (Lich frost, the enraged Banshee's rot) slow players inside and hurt them once a
## second (Player.dot).

const TICK := 0.25
const ACID_DAMAGE := 0.5
const HELLFIRE_DAMAGE := 1.0
## kind -> [damage per second, speed multiplier while inside]
const PLAYER_DOT := {
	"frost": [1.0, 0.5],       # the Lich's frozen trail
	"deep_frost": [1.5, 0.3],  # the enraged Lich's: more damage, a stronger slow
	"rot": [1.0, 0.5],         # acid left by the enraged Banshee's babies
}
const COLORS := {
	"fire": Color(1.0, 0.45, 0.12),
	"flames": Color(1.0, 0.35, 0.08),
	"poison": Color(0.45, 1.0, 0.3),
	"acid": Color(0.7, 1.0, 0.2),
	"hellfire": Color(1.0, 0.2, 0.08),
	"grain": Color(0.55, 0.45, 0.25),
	"smoke": Color(0.5, 0.42, 0.6),
	"frost": Color(0.6, 0.9, 1.0),
	"deep_frost": Color(0.4, 0.7, 1.0),
	"rot": Color(0.8, 0.9, 0.25),
	"death_smoke": Color(0.05, 0.04, 0.07),  # the Death about to leave (looks only)
}

var world: World
var radius := 12.0
var life := 3.0
var dps := 2.0
var slows := false
var kind := "fire"
var dmg_mult := 1.0  ## player-hurting kinds: the stats-menu damage multiplier of the monster that left it
var peer := 0  ## the player who left it (World.attacker)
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
	if kind == "smoke" or kind == "death_smoke":
		return  # Purple's smoke only hides him (World.is_smoked); the Death's is just a warning
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	if kind == "acid" or kind == "hellfire":  # player hurt has its own i-frames: about once a second
		for p in world.alive_players():
			if p.global_position.distance_to(global_position) <= radius + 3.0:
				p.hurt((ACID_DAMAGE if kind == "acid" else HELLFIRE_DAMAGE) * dmg_mult, Vector2.ZERO)
		return
	if PLAYER_DOT.has(kind):
		var dot: Array = PLAYER_DOT[kind]
		for p in world.alive_players():
			if p.global_position.distance_to(global_position) <= radius + 3.0:
				p.dot(kind, float(dot[0]) * dmg_mult, float(dot[1]))
		return
	if kind == "grain":  # a cloud of rotten grain: half speed while inside
		for p in world.alive_players():
			if p.global_position.distance_to(global_position) <= radius + 3.0:
				p.slow_down(0.4)
		return
	for e: Enemy in world.enemies.duplicate():
		if e.dead:
			continue
		if e.global_position.distance_to(global_position) <= radius + e.hurt_radius * 0.5:
			if slows:
				e.slow_for(0.6)
			world.attacker = peer
			e.take_damage(dps * TICK, Vector2.ZERO, 0.0)
			world.attacker = 0


func _draw() -> void:
	var c: Color = COLORS.get(kind, Color.WHITE)
	var fade := clampf((life - _t) / 0.6, 0.0, 1.0) * clampf(_t / 0.15, 0.0, 1.0)
	if kind == "smoke":  # billowing puffs
		for i in 9:
			var a := float(i) * 2.399 + _seed + _t * 0.4
			var p := Vector2.from_angle(a) * radius * 0.55 * sqrt((i + 0.5) / 9.0)
			draw_circle(p, radius * (0.45 + 0.1 * sin(_t * 2.0 + i)), Color(c, 0.35 * fade))
		return
	if kind == "death_smoke":  # black smoke swirling up and thickening until it leaves
		var k := clampf(_t / maxf(0.1, life - 0.3), 0.0, 1.0)
		for i in 14:
			var a := float(i) * 2.399 + _t * (1.5 + 0.1 * i)
			var rr := radius * (0.35 + 0.6 * fmod(float(i) * 0.37 + _t * 0.4, 1.0))
			var p := Vector2.from_angle(a) * rr * Vector2(1.0, 0.6) + Vector2(0, -14.0 - 10.0 * k * sin(a * 0.5 + _t))
			draw_circle(p, 5.0 + 5.0 * k, Color(c, (0.35 + 0.45 * k) * fade))
		return
	if kind == "frost" or kind == "deep_frost":  # a sheet of ice studded with little crystals
		draw_circle(Vector2.ZERO, radius, Color(c, 0.3 * fade))
		var m := clampi(int(radius * radius / 50.0), 3, 50)
		for i in m:
			var a := float(i) * 2.399 + _seed
			var p := Vector2.from_angle(a) * radius * sqrt((float(i) + 0.5) / m)
			var k := (1.5 + 0.8 * sin(_t * 3.0 + i)) * fade
			draw_line(p - Vector2(k, 0), p + Vector2(k, 0), Color(c.lightened(0.5), 0.8 * fade), 1.0)
			draw_line(p - Vector2(0, k), p + Vector2(0, k), Color(c.lightened(0.5), 0.8 * fade), 1.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(c.lightened(0.3), 0.6 * fade), 1.0)
		return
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
	if kind in ["flames", "acid", "hellfire", "grain", "rot"]:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(c, 0.6 * fade), 1.5)
