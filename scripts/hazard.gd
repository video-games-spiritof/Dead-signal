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
	"acid": Color(0.7, 1.0, 0.2),
	"goo": Color(0.35, 0.7, 1.0),  # White's second shot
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
var slow := 0.0  ## > 0: speed multiplier of the monsters inside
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
			if slow > 0.0:
				e.slow_for(0.6, slow)
			if dps > 0.0:
				world.attacker = peer
				e.take_damage(dps * TICK, Vector2.ZERO, 0.0)
				world.attacker = 0
