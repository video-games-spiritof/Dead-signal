class_name Dog
extends Enemy
## Hell hound. Waits in its room in packs of 3.
## When one of them notices you, the whole pack comes: sprint, crouch, straight lunge.
## `mutated` = the bigger, faster, nastier one that bursts out of corridor vents.

const DASH_TIME := 0.32
const CROUCH := 0.32

var run_speed := 105.0
var dash_speed := 250.0
var bite_dmg := 2.0
var mutated := false
var pack: Array[Dog] = []  ## every member, including this one
var leader: Dog
var prey: Player  ## sent after him (World._tick_idle): it leaves the others alone while he stands
var pack_offset := Vector2.ZERO
const LEAP_TIME := 0.5
var _leap_to := Vector2.ZERO
var _leap_v := 0.0  ## > 0 while it jumps out of a vent
var _state := "run"  # run | crouch | dash | recover
var _t := 0.0
var _dash_dir := Vector2.ZERO
var _dash_t := DASH_TIME  ## how long the next one lasts
var _hit_done := false
var _roam_target := Vector2.ZERO


func _init() -> void:
	max_hp = 6.0
	speed = run_speed
	hurt_radius = 9.0
	body_radius = 6.0
	xp_value = 2
	sense_range = 240.0
	sprite_offset = Vector2(0, -12)


## turn this dog into the vent mutant (call before adding it to the tree)
func make_mutant() -> void:
	mutated = true
	max_hp = 9.0
	run_speed = 135.0
	dash_speed = 300.0
	bite_dmg = 3.0
	xp_value = 4
	hurt_radius = 11.0
	base_tint = Color(1.3, 0.7, 0.7)


func _ready() -> void:
	super._ready()
	if mutated:
		sprite.scale = Vector2(1.3, 1.3)


func pick_target() -> Player:
	if is_instance_valid(prey) and not prey.dead and not prey.invisible:
		return prey
	return super.pick_target()


func on_alert() -> void:
	world.sfx_at("hound_growl" if mutated else "dog_growl", global_position, 0.0, 0.1)
	for m in pack:  # the whole pack joins in
		if is_instance_valid(m) and m != self and not m.dead:
			m.alert()


## it was waiting behind a door: crouched already, it goes for whoever stands there
func ambush() -> void:
	alert()
	_state = "crouch"
	_t = 0.15
	_dash_t = 0.5  # as far as one can open it from


## out of a vent's hole, over the corridor, to `to`
func burst_out(to: Vector2) -> void:
	_leap_to = to
	_leap_v = global_position.distance_to(to) / LEAP_TIME


func _physics_process(delta: float) -> void:
	if _leap_v <= 0.0 or dead or puppet:
		super._physics_process(delta)
		return
	flash = maxf(0.0, flash - delta)
	sprite.modulate = status_tint()
	global_position = global_position.move_toward(_leap_to, _leap_v * delta)
	if global_position.distance_to(_leap_to) < 0.5:
		_leap_v = 0.0
		knock = Vector2.ZERO


func think(delta: float, to_p: Vector2, d: float) -> void:
	if not aggro:
		_roam(delta)
		return
	_t -= delta
	match _state:
		"run":
			desired = chase_dir(target_pos(), delta) * run_speed
			_anim(delta, 1.6)
			if d < 85.0 and can_see_target():
				_state = "crouch"
				_t = CROUCH
				_dash_dir = to_p.normalized()
				world.sfx_at("bark", global_position, -3.0, 0.3)
		"crouch":
			desired = Vector2.ZERO
			_dash_dir = _dash_dir.slerp(to_p.normalized(), minf(1.0, delta * 6.0))
			sprite.frame = 2
			if _t <= 0.0:
				_state = "dash"
				_t = _dash_t
				_dash_t = DASH_TIME
				_hit_done = false
		"dash":
			desired = _dash_dir * dash_speed
			_anim(delta, 3.0)
			if not _hit_done and d < 15.0:
				_hit_done = true
				hit_target(bite_dmg, _dash_dir)
			if _t <= 0.0:
				_state = "recover"
				_t = 0.55
		"recover":
			desired = Vector2.ZERO
			sprite.frame = 1
			if _t <= 0.0:
				_state = "run"


## pack roaming: the leader wanders between rooms, followers keep formation
func _roam(delta: float) -> void:
	if post.has_area():
		wander(delta)  # placed on the map: it keeps to its room until it notices someone
		_anim(delta, 0.6 if desired.length() > 1.0 else 0.0)
		return
	var lead_alive := is_instance_valid(leader) and not leader.dead
	if leader == self or not lead_alive:
		if _roam_target == Vector2.ZERO or global_position.distance_to(_roam_target) < 24.0:
			_roam_target = world.random_room_point()
		desired = path_dir(_roam_target, delta) * run_speed * 0.35
	else:
		var goal := leader.global_position + pack_offset
		if global_position.distance_to(goal) > 10.0:
			desired = path_dir(goal, delta) * run_speed * 0.45
	_anim(delta, 0.6 if desired.length() > 1.0 else 0.0)


func _anim(delta: float, rate: float) -> void:
	anim_t += delta * 8.0 * rate
	sprite.frame = int(anim_t) % 4
