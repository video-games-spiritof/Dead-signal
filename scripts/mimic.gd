class_name Mimic
extends Enemy
## Bridge mimic: looks exactly like the supply crates lying around. It doesn't move, isn't on the
## minimap and noise doesn't wake it. When someone comes close (or it gets hit) it splits open,
## shrieks, and rushes them on spindly legs to bite.

const WAKE_RANGE := 46.0
const REVEAL := 0.45
const REACH := 16.0
const WINDUP := 0.25
const RECOVER := 0.6
const DAMAGE := 1.5

var _reveal_t := 0.0
var _windup := 0.0
var _recover := 0.0


func _init() -> void:
	max_hp = 8.0
	speed = 72.0
	hurt_radius = 10.0
	body_radius = 6.0  # it fits between two crates
	stuck_after = 2.0
	xp_value = 3
	sense_range = 0.0
	green_blood = true
	sprite_offset = Vector2(0, -12)
	disguised = true


## noise and the usual senses don't wake it: only someone close, or a hit
func alert() -> void:
	pass


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	_wake()
	super.take_damage(amount, dir, knockback)


func _wake() -> void:
	if aggro:
		return
	aggro = true
	disguised = false
	_reveal_t = REVEAL
	world.sfx_at("alien", global_position, 2.0, 0.15)
	world.shake_area(2.0)


func busy() -> bool:
	return _reveal_t > 0.0 or _windup > 0.0 or _recover > 0.0


func _leave_walk(delta: float) -> void:
	anim_t += delta * 14.0
	sprite.frame = 2 + int(anim_t) % 4


## a crate doesn't wander off
func wander(delta: float) -> void:
	if aggro:
		super.wander(delta)
	else:
		desired = Vector2.ZERO


## client: it's disguised while it shows the crate frame
func apply_net(pos: Vector2, frame_i: int, tint: Color) -> void:
	super.apply_net(pos, frame_i, tint)
	disguised = frame_i == 0


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		sprite.frame = 0
		if d < WAKE_RANGE:
			_wake()
		return
	if _reveal_t > 0.0:
		_reveal_t -= delta
		sprite.frame = 1
		return
	if _windup > 0.0:
		_windup -= delta
		sprite.frame = 6
		if _windup <= 0.0:
			if d < REACH + 6.0:
				hit_target(DAMAGE, to_p.normalized())
			_recover = RECOVER
		return
	if _recover > 0.0:
		_recover -= delta
		desired = -to_p.normalized() * speed * 0.3
		sprite.frame = 2
		return
	if d < REACH:
		_windup = WINDUP
		return
	desired = chase_dir(target_pos(), delta) * speed
	anim_t += delta * 14.0
	sprite.frame = 2 + int(anim_t) % 4
