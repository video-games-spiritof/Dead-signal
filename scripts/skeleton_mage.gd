class_name SkeletonMage
extends Enemy
## Skeleton mage (raised by the Lich): a hooded skeleton with an ice staff. It keeps its distance
## and, while a player is within DRAIN_RANGE and in sight, drains their health (DRAIN per second,
## no knockback, no invincibility frames) and gives it to the Lich. It crumbles when he falls.

const DRAIN := 1.0
const DRAIN_GAP := 1.0
const DRAIN_RANGE := 140.0
const BEAM := Color(0.55, 0.85, 1.0)

var master: Enemy  ## the Lich who raised it: healed by every drain
var _drain_t := 0.5
var _cast_t := 0.0


func _init() -> void:
	max_hp = 40.0
	speed = 22.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 220.0
	medpack_chance = 0.0
	bloodless = true
	frames = 5
	sprite_offset = Vector2(0, -14)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/skeleton_mage.png")


func on_alert() -> void:
	world.sfx_at("rattle", global_position, -4.0, 0.3)


func think(delta: float, to_p: Vector2, d: float) -> void:
	anim_t += delta * 4.0
	_cast_t -= delta
	sprite.frame = 4 if _cast_t > 0.0 else int(anim_t) % 4
	if not aggro:
		wander(delta)
		return
	# hovers at the edge of its reach
	if d > DRAIN_RANGE - 20.0 or not can_see_target():
		desired = chase_dir(target_pos(), delta) * speed
	elif d < 70.0:
		desired = -to_p.normalized() * speed
	_drain_t -= delta
	if _drain_t > 0.0:
		return
	if d < DRAIN_RANGE and can_see_target() and target_player and not _struct_alive():
		_drain_t = DRAIN_GAP
		_cast_t = 0.4
		sprite.flip_h = to_p.x < 0.0
		var taken := target_player.drain(DRAIN)
		if taken > 0.0:
			world.fx_beam(global_position, target_player.global_position, 0.5, BEAM)
			if is_instance_valid(master) and not master.dead:
				master.hp = minf(master.max_hp, master.hp + taken)
	else:
		_drain_t = 0.2
