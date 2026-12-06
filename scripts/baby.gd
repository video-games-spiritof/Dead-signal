class_name Baby
extends Enemy
## Undead baby (laboratory): fast, fragile, nibbles you. No XP.
## Fury babies (born from the enraged Banshee) have twice the stats and leave a pool of rot when
## they die. Any baby can pounce: a quick leap straight at a player (the Banshee's silk trap).

const BITE_EVERY := 1.0
const POUNCE_SPEED := 230.0
const POUNCE_TIME := 0.4

var bite := 1.0
var fury := false
var _bite := 0.0
var _pounce_t := 0.0
var _pounce_dir := Vector2.ZERO


func _init() -> void:
	max_hp = 2.0
	speed = 72.0
	hurt_radius = 6.0
	body_radius = 4.0
	xp_value = 0
	sense_range = 400.0
	medpack_chance = 0.0
	frames = 4
	sprite_offset = Vector2(0, -6)


## enraged Banshee's brood: twice the health, speed and bite; rot when they die
func make_fury() -> void:
	fury = true
	max_hp = 4.0
	speed = 144.0
	bite = 2.0
	base_tint = Color(1.25, 0.8, 0.7)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/baby.png")


## leap straight at a spot (the silk trap caught someone nearby)
func pounce(at: Vector2) -> void:
	if dead:
		return
	alert()
	_pounce_dir = (at - global_position).normalized()
	_pounce_t = POUNCE_TIME
	_bite = 0.0
	world.sfx_at("screech", global_position, -8.0, 0.6)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_bite -= delta
	anim_t += delta * 14.0
	sprite.frame = int(anim_t) % 4
	if _pounce_t > 0.0:
		_pounce_t -= delta
		desired = _pounce_dir * POUNCE_SPEED
		if d < 11.0:
			_pounce_t = 0.0
		else:
			return
	if not aggro:
		wander(delta)
		return
	if d < 11.0:
		if _bite <= 0.0:
			_bite = BITE_EVERY
			hit_target(bite, to_p.normalized())
		return
	desired = chase_dir(target_pos(), delta) * speed


func on_death() -> void:
	if fury:
		world.spawn_hazard(global_position, 14.0, 2.0, 0.0, false, "rot")
