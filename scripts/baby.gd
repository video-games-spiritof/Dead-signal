class_name Baby
extends Enemy
## Undead baby (laboratory): fast, fragile, nibbles for small damage. No XP.

const BITE_EVERY := 1.0

var _bite := 0.0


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


func _texture() -> Texture2D:
	return preload("res://assets/sprites/baby.png")


func think(delta: float, to_p: Vector2, d: float) -> void:
	_bite -= delta
	anim_t += delta * 14.0
	sprite.frame = int(anim_t) % 4
	if not aggro:
		wander(delta)
		return
	if d < 11.0:
		if _bite <= 0.0:
			_bite = BITE_EVERY
			hit_target(0.5, to_p.normalized())
		return
	desired = chase_dir(target_pos(), delta) * speed
