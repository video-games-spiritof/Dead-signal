class_name Banshee
extends Enemy
## Laboratory banshee (a failed experiment): floats around her room keeping her distance, and screams
## to birth undead babies when she sees you.
## The Laboratory's boss: 3 babies per scream, and a silk trap thrown
## in a line (dazes whoever it catches and puts 4 mechanical spiders on them, like Purple's net).
## Below 40% health she enrages: faster, her babies are fury babies (twice the stats, rot pools
## when they die), she dashes to her left or right and throws a net from where she lands, and when the silk trap catches someone, every baby near them pounces.

const SPAWN_EVERY := 3.5
const MAX_BABIES := 8
const SILK_EVERY := 7.0
const POUNCE_RANGE := 140.0  ## enraged: babies this close to a caught player jump at them
const DASH_EVERY := 8.0
const DASH_REACH := 95.0
const DASH_SPEED := 340.0
const BODIES := 2 | 4  ## the layers of the players and the monsters: her dash goes through them
const SILK_TINT := Color(1.0, 0.95, 0.85)

var _spawn := 1.5
var _scream_t := 0.0
var _babies: Array[Enemy] = []
var _float := 0.0
var enraged := false
var _silk_cd := 3.0
var _silk_t := 0.0  ## > 0 while she winds up the throw
var _dash_cd := 1.0
var _dash_t := 0.0  ## > 0 while she dashes
var _dash_dir := Vector2.RIGHT
var _hand_t := 0.0  ## > 0: her hand is still up after a throw


func _init() -> void:
	is_boss = true
	heavy = true
	max_hp = 216.0
	speed = 30.0
	hurt_radius = 14.0
	body_radius = 6.0
	xp_value = 12
	sense_range = 220.0
	sprite_offset = Vector2(0, -20)


func _ready() -> void:
	super._ready()
	sprite.scale = Vector2(1.5, 1.5)


func on_alert() -> void:
	_scream("banshee_wail")
	world.on_boss_awake(self, "THE BANSHEE")


func on_hurt() -> void:
	if not enraged and hp > 0.0 and hp < max_hp * 0.4:
		enraged = true
		speed = 40.0
		_scream("banshee_wail")
		world.say("THE BANSHEE SHRIEKS IN FURY", Color(0.75, 1.0, 0.6))


func think(delta: float, to_p: Vector2, d: float) -> void:
	_float += delta
	_scream_t -= delta
	_hand_t -= delta
	sprite.frame = _pose()
	if not aggro:
		wander(delta)
		return
	if _silk_t > 0.0:  # winding up the silk trap: she stops to aim
		_silk_t -= delta
		if _silk_t <= 0.0:
			_throw(to_p)
		return
	if _dash_t > 0.0:
		_dash_t -= delta
		desired = _dash_dir * DASH_SPEED
		var off := _dash_t < DASH_REACH / DASH_SPEED - 0.05  # what she touched before leaving doesn't count
		if _dash_t <= 0.0 or (off and get_slide_collision_count() > 0):
			_dash_t = 0.0
			collision_mask |= BODIES
			leashed = true
			desired = Vector2.ZERO
			_throw(to_p)
		return
	# keep her distance
	if d < 80.0:
		desired = -to_p.normalized() * speed
	elif d > 150.0:
		desired = chase_dir(target_pos(), delta) * speed
	_dash_cd -= delta * Game.boss_cd_rate()
	if ready_to_attack() and _dash_cd <= 0.0 and d < 200.0 and _los and enraged and _start_dash(to_p):
		return
	_silk_cd -= delta * Game.boss_cd_rate()
	if ready_to_attack() and _silk_cd <= 0.0 and d < 220.0 and _los:
		_silk_cd = SILK_EVERY
		_silk_t = 0.5
		world.sfx_at("banshee_net", global_position, 0.0, 0.05)
		world.fx_ring(global_position, 18.0, _silk_t, SILK_TINT, true, self)
		return
	_spawn -= delta * Game.boss_cd_rate()
	if ready_to_attack() and _spawn <= 0.0 and d < 240.0 and _los:
		_spawn = SPAWN_EVERY
		_scream()
		for i in 3:
			_spawn_baby()
		attack_done()


func busy() -> bool:
	return _silk_t > 0.0 or _dash_t > 0.0


func _leave_walk(delta: float) -> void:
	_float += delta
	sprite.frame = _pose()


## 0-3 her arms hang; 4 both up, screaming; 7 winding up a throw; 5 thrown; 6 dashing (BansheeMoves)
func _pose() -> int:
	if _scream_t > 0.0:
		return 4
	if _silk_t > 0.0:
		return 7
	if _hand_t > 0.0:
		return 5
	if _dash_t > 0.0:
		return 6
	return int(_float * 4.0) % 4


func _throw(to_p: Vector2) -> void:
	_hand_t = 0.45
	world.throw_hostile_net(global_position + to_p.normalized() * 12.0, to_p.normalized(), SILK_TINT,
		_on_silk_catch if enraged else Callable(), true)
	attack_done()


## to her left or her right, whichever is free (either, if both are). False: no room for it
func _start_dash(to_p: Vector2) -> bool:
	var side := to_p.normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	for dir: Vector2 in [side, -side]:
		var end := global_position + dir * DASH_REACH
		if not _blocked(dir * DASH_REACH) and (home_room < 0 or world.room_rect_px(home_room).has_point(end)):
			_dash_cd = DASH_EVERY
			_dash_dir = dir
			_dash_t = DASH_REACH / DASH_SPEED
			collision_mask &= ~BODIES
			leashed = false  # the leash looks further than she goes, and the end of her dash is in her room
			world.sfx_at("banshee_net", global_position, 0.0, 0.05)
			return true
	return false


## would she hit a wall or something tall on her way? She passes over what's low, like any lunge
func _blocked(way: Vector2) -> bool:
	var mask := collision_mask
	collision_mask &= ~(World.LAYER_LOW | BODIES)
	var hit := test_move(global_transform, way)
	collision_mask = mask
	return hit


## enraged: the silk trap caught `p`, and every baby nearby jumps at them
func _on_silk_catch(p: Player) -> void:
	for e: Enemy in world.enemies:
		if e is Baby and not (e is MechSpider) and not e.dead \
				and e.global_position.distance_to(p.global_position) < POUNCE_RANGE:
			(e as Baby).pounce(p.global_position)


func _scream(voice: String = "banshee_cry") -> void:
	_scream_t = 0.7
	world.sfx_at(voice, global_position, 0.0, 0.08)
	world.shake_area(2.0)


func _spawn_baby() -> void:
	if _count_alive(_babies) < MAX_BABIES:
		_summon("fury_baby" if enraged else "baby", global_position + Vector2(randf_range(-8, 8), randf_range(4, 10)), _babies)
