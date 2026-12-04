class_name Prisoner
extends Enemy
## The Prisoner: huge caged-head executioner. Lots of health, very slow walk,
## very slow swing that hits extremely hard at arm's length. Shrugs off stuns.

const WINDUP := 1.2
const STRIKE := 0.35
const RECOVER := 1.4
const REACH := 34.0
const DAMAGE := 4.0

var _windup := 0.0
var _strike := 0.0
var _recover := 0.0
var _drag := 0.0


func _init() -> void:
	max_hp = 70.0
	speed = 15.0
	hurt_radius = 14.0
	body_radius = 9.0
	xp_value = 8
	sense_range = 200.0
	medpack_chance = 0.4
	heavy = true
	frames = 6
	sprite_offset = Vector2(0, -22)


var is_boss := false


## Prison boss version: even more health, a bit bigger.
func make_boss() -> void:
	is_boss = true
	max_hp = 220.0
	xp_value = 12
	hurt_radius = 16.0
	medpack_chance = 1.0


func _ready() -> void:
	super._ready()
	if is_boss:
		sprite.scale = Vector2(1.25, 1.25)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/prisoner.png")


func on_alert() -> void:
	world.sfx_at("groan1", global_position, 2.0, 0.0)
	if is_boss:
		world.on_boss_awake(self, "THE PRISONER")


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		return
	if _windup > 0.0:
		_windup -= delta
		sprite.frame = 4
		sprite.flip_h = to_p.x < 0.0
		if _windup <= 0.0:
			_strike = STRIKE
			world.sfx_at("thud", global_position, 4.0, 0.0)
			world.shake_area(6.0)
			if d < REACH + 6.0:
				hit_target(DAMAGE, to_p.normalized())
		return
	if _strike > 0.0:
		_strike -= delta
		sprite.frame = 5
		if _strike <= 0.0:
			_recover = RECOVER
		return
	if _recover > 0.0:
		_recover -= delta
		sprite.frame = 0
		return
	if d < REACH:
		_windup = WINDUP
		world.sfx_at("drag", global_position, 0.0, 0.0)
		return
	desired = chase_dir(target_pos(), delta) * speed
	anim_t += delta * 2.5
	sprite.frame = int(anim_t) % 4
	_drag -= delta
	if _drag <= 0.0:  # the blade scraping the floor
		_drag = 1.6
		world.sfx_at("drag", global_position, -6.0, 0.15)
