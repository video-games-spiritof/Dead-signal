class_name Drone
extends Enemy
## Junkyard turret drone: fast and fragile, hovers in circles around you and rakes you with
## its tiny automatic turret (6 quick shots), then circles again. Follows corridors.

const ORBIT := 85.0
const BURST := 6
const SHOT_GAP := 0.11
const COOLDOWN := 1.8
const FIRE_RANGE := 150.0

var _cd := 1.2
var _shots := 0
var _shot_t := 0.0
var _orbit := 1.0
var _orbit_t := 0.0
var _hover := 0.0


func _init() -> void:
	max_hp = 5.0
	speed = 58.0
	hurt_radius = 8.0
	body_radius = 5.0
	xp_value = 2
	sense_range = 210.0
	medpack_chance = 0.05
	mech = true
	frames = 5
	sprite_offset = Vector2(0, -22)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/drone.png")


func on_alert() -> void:
	world.sfx_at("bat", global_position, -4.0, 0.2)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_hover += delta
	sprite.offset.y = sprite_offset.y + sin(_hover * 5.0) * 1.5
	anim_t += delta * 20.0
	sprite.frame = int(anim_t) % 4  # rotors
	if not aggro:
		wander(delta)
		return
	# gun
	if _shots > 0:
		sprite.frame = 4
		_shot_t -= delta
		if _shot_t <= 0.0:
			_shot_t = SHOT_GAP
			_shots -= 1
			var dir := to_p.normalized().rotated(deg_to_rad(randf_range(-7.0, 7.0)))
			world.spawn_bullet(global_position + dir * 6.0, dir, 240.0, 0.5, 0.9, 1, 0.0, "laser", 20.0)
			world.sfx_at("laser", global_position, -9.0, 0.25)
			if _shots == 0:
				_cd = COOLDOWN + randf_range(0.0, 0.5)
	else:
		_cd -= delta
		if _cd <= 0.0 and can_see_target() and d < FIRE_RANGE:
			_shots = BURST
	# movement: get in range, then circle (flip direction now and then, or when hitting a wall)
	if d > ORBIT + 50.0 or not can_see_target():
		desired = chase_dir(target_pos(), delta) * speed
		return
	_orbit_t -= delta
	if _orbit_t <= 0.0 or get_slide_collision_count() > 0:
		_orbit_t = randf_range(2.0, 4.0)
		_orbit = -_orbit
	var radial := to_p.normalized() * clampf((d - ORBIT) / 30.0, -1.0, 1.0)
	desired = (to_p.normalized().orthogonal() * _orbit + radial).normalized() * speed * 0.8
