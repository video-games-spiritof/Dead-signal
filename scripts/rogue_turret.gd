class_name RogueTurret
extends Enemy
## White's turret, aimed at you (WhiteBoss): bursts of 5 shots, then a pause. Never moves.

const RANGE := 190.0
const BURST := 5
const SHOT_GAP := 0.14
const COOLDOWN := 2.2

var _cd := 0.9
var _shots := 0
var _shot_t := 0.0
var _gun: Sprite2D


func _init() -> void:
	max_hp = 22.0
	speed = 0.0
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 0
	medpack_chance = 0.0
	mech = true
	heavy = true
	rogue = true
	frames = 1
	sprite_offset = Vector2(0, -10)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/turret.png")


func _ready() -> void:
	super._ready()
	_gun = Sprite2D.new()
	_gun.texture = preload("res://assets/sprites/weapons.png")
	_gun.region_enabled = true
	_gun.region_rect = Rect2(0, 0, 20, 10)
	_gun.position = Vector2(0, -17)
	_gun.offset = Vector2(5, 0)
	add_child(_gun)


func _process(delta: float) -> void:
	var at := foe.global_position if is_instance_valid(foe) else Vector2.INF
	if at == Vector2.INF:
		var p := world.nearest_player(global_position)
		if p == null:
			return
		at = p.global_position
	_gun.rotation = lerp_angle(_gun.rotation, (at - global_position).angle(), minf(1.0, delta * 10.0))
	_gun.flip_v = absf(wrapf(_gun.rotation, -PI, PI)) > PI / 2.0


## nothing pushes it
func take_damage(amount: float, dir: Vector2, _knockback: float) -> void:
	super.take_damage(amount, dir, 0.0)


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		return
	if _shots > 0:
		_shot_t -= delta
		if _shot_t <= 0.0:
			_shot_t = SHOT_GAP
			_shots -= 1
			var at_foe := _struct_alive() and _struct is Enemy
			var dir := to_p.normalized().rotated(deg_to_rad(randf_range(-5.0, 5.0)))
			world.spawn_bullet(global_position + dir * 8.0, dir, 260.0, 0.0 if at_foe else 1.5, 0.8, 1, 0.0, "laser", 17.0)
			world.sfx_at("laser", global_position, -7.0, 0.15)
			if at_foe:
				(_struct as Enemy).take_damage(2.5, dir, 20.0)
			elif _struct_alive():
				hit_target(1.5, dir)
			if _shots == 0:
				_cd = COOLDOWN
		return
	_cd -= delta
	if _cd <= 0.0 and d < RANGE and can_see_target():
		_shots = BURST
