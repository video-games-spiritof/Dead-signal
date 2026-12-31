class_name Enemy
extends CharacterBody2D
## Base monster: senses the player, chases with line-of-sight or A* paths,
## takes damage, bleeds, dies and grants XP. Subclasses implement think().

const RADAR_RANGE := 220.0  ## Blind Faith's bonus: always on the map this close
const SLEEP_DISTANCE := 650.0
const WEAKENED := 0.7
const CRIPPLE_STEP := 0.2
const CRIPPLE_MOST := 0.8
const CRIPPLE_TIME := 4.0  ## since the last hit, like the poison
const POISON_STEP := 2.0  ## damage a second
const POISON_MOST := 15.0
const POISON_TIME := 5.0
const BURN_TICK := 0.5
const TAME_RANGE := 240.0  ## how far a chained monster looks for another to fight
const EXPOSED_MULT := 1.3
const SLAM_DMG := 6.0  ## breacher: thrown against a wall
const SLAM_STUN := 1.5
const THROWN_MAX := 560.0  ## px/s: how fast the breacher can send it flying
const STUCK_AT := 14.0  ## px: a mimic that hasn't really moved
const BOSS_STUCK_AT := 30.0  ## the same for bosses: hesitating between two sides of a pillar counts
const UNSTICK_TIME := 3.0  ## then it goes toward the middle of the room for this long
const BOSS_ATTACK_PAUSE := 4.0  ## bosses wait this long after an attack before starting the next

var world: World
var net_id := 0
var kind := "zombie"
var puppet := false  ## client copy: position / frame / tint come from the host
var net_pos := Vector2.ZERO
var target_player: Player  ## the living player this monster goes after (the nearest)
var _seen_t := 0.0
var max_hp := 6.0
var hp := 6.0
var speed := 26.0
var hurt_radius := 9.0
var body_radius := 6.0
var xp_value := 1
var sense_range := 190.0
var dmg_mult := 1.0  ## stats menu: everything this monster deals is scaled by it (World.hostile_mult)
var speed_mult := 1.0  ## stats menu: scales all of its movement
var green_blood := false
var sprite_offset := Vector2(0, -14)
var heavy := false  ## bosses / prisoner: resist stuns, can't be pulled or teleported
var is_boss := false  ## area bosses: nothing the players do ever moves them (no knockback)
var rush_to := Vector2.INF  ## called by a boss (World.call_in): it goes there before anything else
var never_sleeps := false  ## the Death keeps roaming (and recovering) even far from everyone
var mech := false  ## robots and drones: sparks instead of blood, blow up when they die
var bloodless := false  ## skeletons, wraiths, the Lich: sparks instead of blood, no gibs
var disguised := false  ## disguised (mimic): ignored by aim assist, builds, pulls and the minimap
var base_tint := Color.WHITE
var home := Rect2()  ## when leashed, the monster never leaves this rect (e.g. cantina zombies)
var post := Rect2()  ## where it stands guard: it stays inside until it's after someone
var home_room := -1  ## room index: the leash breaks once the player has walked into it
var leashed := false
var jailed := false  ## behind bars: nothing makes it leap over them

var dead := false
var buried := false  ## one of the cemetery's
var wounded_at := -1.0  ## Game.run_time when it was hurt for the first time
var aggro := false
var desired := Vector2.ZERO
var knock := Vector2.ZERO
var flash := 0.0  ## just hurt: it's grey for that long. Never quickly over and over: that can harm people (epilepsy)
const BLINK_GAP := 400  ## msec from one to the next
const HELD_GAP := 4000  ## the same, for Gold's chain, which hurts all the time
var chained := false  ## the next blow is the chain's
var _next_blink := 0
var _next_held := 0
var stun := 0.0  ## cannot act while > 0
var _slows: Dictionary = {}  ## speed multiplier -> how long it still lasts; the strongest one counts, they don't add up
var _cripple := 0.0  ## crippling ammo: speed lost so far (another slow: it doesn't add up with the others either)
var _cripple_t := 0.0
var _burns: Dictionary = {}  ## damage over time: what -> [damage per second, time left, whose]
var _burn_t := 0.0
var tamer: Player  ## Gold: whose chain it obeys while `_obeys` > 0
var _obeys := 0.0
var _tame_dmg := 0.0  ## what its blows deal then
var _tame_t := 0.0  ## until its next blow
var _tame_hit := true  ## the last one landed
var _victim: Enemy
var exposed := 0.0  ## Exposed: takes EXPOSED_MULT damage while > 0
var fear := 0.0  ## Dread: runs away from `_fear_from` while > 0
var _fear_from := Vector2.ZERO
var slam_t := 0.0  ## breacher: hurt and stunned if it hits a wall while > 0
var _slam_peer := 0
var weaken := 0.0  ## upgraded mirror: WEAKENED speed and attack speed while > 0
var attack_pause := 0.0  ## bosses: no new attack (or summon) until this runs out
var sprite: Pose
var _path := PackedVector2Array()
var _path_i := 0
var _blocked_t := 0.0  ## time spent pushing against something
var _detour_t := 0.0  ## follows the path for this long, even with the target in sight
var _repath := 0.0
var _veer := 0.0  ## bosses: which side they last went round something, and how long they stick to it
var _veer_t := 0.0
var stuck_after := 0.0  ## seconds on the same spot, unable to get to its target, before it goes back to the middle of the room (0 = never)
var _spot := Vector2.INF
var _spot_t := 0.0
var _leave_t := 0.0  ## on its way there while > 0
var _leave_to := Vector2.ZERO
var _wander := Vector2.ZERO
var _wander_t := 0.0
var anim_t := 0.0
var foe: Enemy  ## another monster it fights before anyone else (Green's and White's cells)
var rogue := false  ## White's stolen creations: what they hit in `foe` really hurts
var _struct: Node2D  ## a nearby Occultist build this monster attacks instead of the player
var _struct_t := 0.0
var _lured := false  ## `_struct` is an alpha wolf or a decoy: it goes for it even if the player is closer
const ON_WAY := Vector2(70, 26)  ## px: how near, and how far from its way to the pod, a player has to be to draw it
const CHASE_MAX := 4.0  ## s after him, then the pod again
const CHASE_REST := 5.0  ## s during which nobody draws it any more
var _chase_t := -1.0  ## the extraction's: how long it has been after a player on its way (-1: it isn't)
var _rest_t := 0.0
var _next_hit_fx := 0
var _los := false  ## cached line of sight to the player (refreshed ~5 times a second)
var _los_t := 0.0
var seen := false  ## in the player's light and line of sight (shown on the minimap)
var revealed_until := 0  ## msec: also shown on the minimap until then (snare events)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0 if puppet else 4
	collision_mask = 0 if puppet else 1 | 2 | 4 | World.LAYER_LOW
	net_pos = position
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = body_radius
	shape.shape = circle
	add_child(shape)
	sprite = Pose.new()
	sprite.offset = sprite_offset
	add_child(sprite)
	hp = max_hp
	anim_t = randf() * 4.0
	if is_boss and kind != "death":
		stuck_after = 5.0


## the player it goes after
func pick_target() -> Player:
	return world.nearest_player(global_position)


## override: set `desired` velocity and animation
func think(_delta: float, _to_player: Vector2, _dist: float) -> void:
	pass


## does it care about what happens there? A boss who keeps a room only does inside of it: nothing he hears or sees
## from elsewhere wakes him (being hurt does)
func minds(at: Vector2) -> bool:
	return not (is_boss and leashed and home.has_area()) or home.grow(24.0).has_point(at)


func alert() -> void:
	if not aggro:
		aggro = true
		on_alert()


func on_alert() -> void:
	pass


func _physics_process(delta: float) -> void:
	if dead:
		return
	if puppet:
		_puppet_tick(delta)
		return
	_update_seen(delta)
	target_player = pick_target()
	var p := target_player
	if p == null:
		velocity = knock
		knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
		move_and_slide()
		return
	var to_p := p.global_position - global_position
	var d := to_p.length()
	if d > SLEEP_DISTANCE and not never_sleeps:  # far away monsters sleep, even when hunting (big perf win)
		seen = false
		return
	flash = maxf(0.0, flash - delta)
	stun = maxf(0.0, stun - delta)
	weaken = maxf(0.0, weaken - delta)
	exposed = maxf(0.0, exposed - delta)
	fear = maxf(0.0, fear - delta)
	attack_pause = maxf(0.0, attack_pause - delta * Game.boss_cd_rate())
	tick_status(delta)
	if dead:
		return
	sprite.modulate = status_tint()
	if _obeys > 0.0:
		_obey(delta)
		return
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = randf_range(0.18, 0.26)
		_los = world.has_los(global_position, p.global_position)
		if not aggro and world.state == "play" and minds(p.global_position) and (d < 60.0 or (d < sense_range and _los)):
			alert()
		if leashed and home_room >= 0 and _los and d < sense_range:
			leashed = false  # cantina: it saw you, it follows you out
	# a shrine or snare closer than the player becomes the target
	if is_instance_valid(foe) and not foe.dead:
		_struct = foe
		to_p = foe.global_position - global_position
		d = to_p.length()
	elif aggro:
		if not is_instance_valid(_struct) or _struct is Extraction:  # destroyed, or to be decided again
			_struct = null
		_struct_t -= delta
		if _struct_t <= 0.0:
			_struct_t = 0.3
			_struct = null if is_boss else world.lure_for(global_position)
			_lured = _struct != null
			if not _lured:
				_struct = world.structure_target(global_position, 70.0)
		if _struct_alive() and (_lured or global_position.distance_to(_struct.global_position) < d):
			to_p = _struct.global_position - global_position
			d = to_p.length()
		else:
			_struct = null
			if _goes_for_pod(to_p, d, delta):
				_struct = world.extraction
				to_p = _struct.global_position - global_position
				d = maxf(0.0, to_p.length() - 10.0)  # it's wider than a survivor
	desired = Vector2.ZERO
	if stun > 0.0:
		pass
	elif fear > 0.0:
		desired = (global_position - _fear_from).normalized() * maxf(speed, 60.0)
	elif rush_to != Vector2.INF:
		desired = chase_dir(rush_to, delta) * speed
		_walk(delta)
	elif world.state == "play" and not p.dead and _leave_spot(delta, d, can_see_target()):
		pass
	elif world.state == "play" and not p.dead:
		world.hostile_mult = dmg_mult
		think(delta * (WEAKENED if weaken > 0.0 else 1.0), to_p, d)  # weakened: attacks wind up slower too
		world.hostile_mult = 1.0
	elif not aggro or p.dead:
		wander(delta)
	if leashed and home.has_area() and not home.has_point(global_position + desired * 0.2):
		desired = Vector2.ZERO  # stays in its room until the player has been inside
	if not aggro and post.has_area() and not post.has_point(global_position + desired * 0.2):
		desired = Vector2.ZERO
	desired *= speed_mult
	desired *= pace()
	if weaken > 0.0:
		desired *= WEAKENED
	if is_boss and collision_mask & 1 and desired.length() > 4.0 and desired.length() < speed * 1.5 * speed_mult and knock.length() < 20.0:
		_go_round(delta)
	if _give > 0.0:
		_give -= delta
		if desired.length() <= speed * 1.5 * speed_mult:
			desired *= 0.1
	if collision_mask & 1 and not jailed:  # lunges and charges leap over chairs and candles
		var leap := desired.length() > speed * 1.5 * speed_mult
		collision_mask = collision_mask & ~World.LAYER_LOW if leap else collision_mask | World.LAYER_LOW
	var thrown_by := knock
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	if slam_t > 0.0:
		slam_t -= delta
		_check_slam(thrown_by)
		if dead:
			return
	_unstick(delta)


func can_be_shoved() -> bool:
	return not (is_boss or disguised or jailed or speed <= 0.0) and collision_layer != 0 and not (kind == "skeleton" and sprite.frame == 6)


## a player walks into it: it gives way, along the wall if there's one behind, and pushes those behind it (`row` of
## them at most)
var _give := 0.0  ## just shoved: doesn't walk back at once (its lunges and blows go on)
var _shoved_on := -1  ## the physics frame it was last shoved


func shove(by: Vector2, row := 3) -> void:
	if _shoved_on == Engine.get_physics_frames():
		return  # already done
	_shoved_on = Engine.get_physics_frames()
	_give = 0.15
	if row > 0:
		for e: Enemy in world.enemies:
			var to := e.global_position - global_position
			if e != self and not e.dead and to.length() < body_radius + e.body_radius + 1.5 and to.dot(by) > 0.0 and e.can_be_shoved():
				e.shove(by, row - 1)
	var was := collision_mask
	collision_mask = 1 | World.LAYER_LOW
	var c := move_and_collide(by)
	if c:
		var along := by.slide(c.get_normal())
		if along.length() < by.length() * 0.3:  # squarely against it: it slips aside
			along = c.get_normal().orthogonal() * by.length()
			if along.dot(global_position - c.get_position() + by) < 0.0:
				along = -along
		move_and_collide(c.get_normal() * 0.5)  # off the wall, or it would catch on it
		move_and_collide(along)
	collision_mask = was


## it can see its target through a gap it doesn't fit in: go around
func _unstick(delta: float) -> void:
	_detour_t = maxf(0.0, _detour_t - delta)
	if desired.length() > 4.0 and get_slide_collision_count() > 0 and get_real_velocity().length() < desired.length() * 0.3:
		_blocked_t += delta
		if _blocked_t > 0.3 and _detour_t <= 0.0:
			_blocked_t = 0.0
			_detour_t = 1.5
			_repath = 0.0
			_path = PackedVector2Array()
	else:
		_blocked_t = 0.0


## in the middle of an attack (or of something else that must not be cut short)
func busy() -> bool:
	var doing: Variant = get("_state")
	return doing != null and str(doing) not in ["move", "hunt"]


## Bosses and mimics: it has stayed on the same spot for `stuck_after` seconds, out of its target's sight or pushing
## against something. It goes toward the middle of the room, which opens other ways, then hunts again. True meanwhile.
func _leave_spot(delta: float, d: float, sees: bool) -> bool:
	if stuck_after <= 0.0 or not aggro:
		return false
	if _leave_t > 0.0:
		_leave_t -= delta
		if global_position.distance_to(_leave_to) < 10.0:
			_leave_t = 0.0
		if _leave_t > 0.0:
			desired = _wide_dir(_leave_to, delta, world.has_los(global_position, _leave_to)) * speed
			_leave_walk(delta)
			return true
		_path = PackedVector2Array()
		_repath = 0.0
	var fighting := sees and d < (60.0 if is_boss else 24.0)
	var waiting := sees and velocity.length() < 4.0  # it stands there because it wants to
	if global_position.distance_to(_spot) > (BOSS_STUCK_AT if is_boss else STUCK_AT):
		_spot = global_position
		_spot_t = 0.0
		return false
	if fighting or waiting:
		_spot_t = maxf(0.0, _spot_t - delta * 3.0)  # a glimpse round a pillar isn't enough to start over
		return false
	_spot_t += delta
	if _spot_t >= stuck_after and not busy():
		_spot = Vector2.INF
		_leave_t = UNSTICK_TIME
		_leave_to = _way_out()
		_path = PackedVector2Array()
		_repath = 0.0
	return false


func _leave_walk(delta: float) -> void:
	_walk(delta)


## the middle of the room it's in (of the nearest one, in a corridor), or another side of it if that's where it's stuck
func _way_out() -> Vector2:
	var r := home
	if not (leashed and home.has_area()):
		var i := world.gen.room_at(Vector2i((global_position / World.TILE).floor()))
		if i < 0:
			for k in world.gen.rooms.size():
				if i < 0 or world.room_rect_px(k).get_center().distance_to(global_position) < world.room_rect_px(i).get_center().distance_to(global_position):
					i = k
		r = world.room_rect_px(i).grow(-12.0)
	if global_position.distance_to(r.get_center()) > 32.0:
		return r.get_center()
	var best := r.get_center()
	for k in 16:
		var at := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
		if world.fits_at(at, body_radius) and at.distance_to(global_position) > best.distance_to(global_position):
			best = at
			if at.distance_to(global_position) > 70.0:
				break
	return best


## minimap visibility, from the point of view of whoever this machine is watching:
## lit by their aura or inside their flashlight cone, with line of sight
func _update_seen(delta: float) -> void:
	_seen_t -= delta
	if _seen_t > 0.0:
		return
	_seen_t = randf_range(0.2, 0.3)
	var v := world.player
	if not is_instance_valid(v) or not world.is_displayed():
		seen = false
		return
	var to_v := v.global_position - global_position
	var dv := to_v.length()
	seen = (dv < (300.0 if world.lit() else 70.0) or (dv < 230.0 and absf(v.look.angle_to(-to_v)) < deg_to_rad(30.0))) \
		and world.has_los(global_position, v.global_position)


## client: mirror the host
func apply_net(pos: Vector2, frame_i: int, tint: Color) -> void:
	net_pos = pos
	sprite.frame = frame_i
	sprite.modulate = tint


func _puppet_tick(delta: float) -> void:
	position = position.lerp(net_pos, minf(1.0, delta * 15.0))
	_update_seen(delta)


## shown on the minimap for a few seconds
func reveal(seconds: float) -> void:
	revealed_until = maxi(revealed_until, Time.get_ticks_msec() + int(seconds * 1000.0))


func on_minimap() -> bool:
	if disguised:
		return false
	if world.player and Game.deal_flag(Net.my_id, "radar") \
			and global_position.distance_to(world.player.global_position) < RADAR_RANGE:
		return true
	return seen or Time.get_ticks_msec() < revealed_until


## The extraction: once it's called, they're after the pod, not the players. One who stands on their way to it draws
## them, for CHASE_MAX seconds at most
func _goes_for_pod(to_p: Vector2, d: float, delta: float) -> bool:
	var pod := world.extraction
	if pod == null or not pod.besieged() or jailed:
		return false
	_rest_t -= delta
	if _chase_t >= 0.0:
		_chase_t += delta
		if _chase_t < CHASE_MAX and _los and d < ON_WAY.x * 1.6:
			return false
		_chase_t = -1.0
		_rest_t = CHASE_REST
		return true
	var way := pod.global_position - global_position
	var ahead := velocity.normalized() if velocity.length() > 8.0 and way.length() > 60.0 else way.normalized()  # streets turn
	if _rest_t <= 0.0 and _los and d < ON_WAY.x and d < way.length() and to_p.dot(ahead) > 0.0 and absf(to_p.cross(ahead)) < ON_WAY.y:
		_chase_t = 0.0
		return false
	return true


func _struct_alive() -> bool:
	return is_instance_valid(_struct) and not bool(_struct.get("dead"))


func wander(delta: float) -> void:
	_wander_t -= delta
	if _wander_t <= 0.0:
		_wander_t = randf_range(1.0, 3.0)
		_wander = Vector2.ZERO if randf() < 0.4 else Vector2.from_angle(randf() * TAU) * speed * 0.4
	desired = _wander


## direction toward a target: straight if visible, otherwise follow an A* path
func chase_dir(target: Vector2, delta: float) -> Vector2:
	var can_see := _los if target_player and target == target_player.global_position \
		else world.has_los(global_position, target)
	if is_boss:
		return _wide_dir(target, delta, can_see)
	if can_see and _detour_t <= 0.0:
		_path = PackedVector2Array()
		return (target - global_position).normalized()
	_repath -= delta
	if _repath <= 0.0 or _path_i >= _path.size():
		_repath = randf_range(0.35, 0.65)
		var unstick := _detour_t > 0.0 and _path.is_empty()  # back to the middle of its cell first
		_path = world.find_path(global_position, target)
		_path_i = 0 if unstick else 1
	while _path_i < _path.size() and global_position.distance_to(_path[_path_i]) < 6.0:
		_path_i += 1
	if _path_i < _path.size():
		return (_path[_path_i] - global_position).normalized()
	return (target - global_position).normalized()


## Bosses are wide: straight ahead only if all of their body passes, else a way they fit in, cutting its corners
## wherever they can. (The last steps don't count: who they're after may stand against a table.)
func _wide_dir(target: Vector2, delta: float, can_see: bool) -> Vector2:
	var to := target - global_position
	if can_see:
		var last := body_radius + 12.0
		if to.length() <= last or world.clear_way(global_position, target - to.normalized() * last, body_radius) >= 1.0:
			_path = PackedVector2Array()
			_repath = 0.0
			return to.normalized()
	_repath -= delta
	if _repath <= 0.0 or _path_i >= _path.size():
		_repath = randf_range(0.3, 0.5)
		_path = world.find_wide_path(global_position, target, body_radius)
		_path_i = 0
	while _path_i < _path.size() - 1 and (global_position.distance_to(_path[_path_i]) < 5.0
			or world.clear_way(global_position, _path[_path_i + 1], body_radius) >= 1.0):
		_path_i += 1
	if _path_i < _path.size() and global_position.distance_to(_path[_path_i]) > 3.0:
		return (_path[_path_i] - global_position).normalized()
	return to.normalized()


## bosses, whatever they're doing on foot (circling, backing off...): something in the way is gone round, on the
## side that turns them the least, instead of walked into
func _go_round(delta: float) -> void:
	_veer_t -= delta
	var ahead := desired.normalized() * (10.0 + desired.length() * 0.18)
	if world.clear_way(global_position, global_position + ahead, body_radius) >= 1.0:
		return
	var side := signf(_veer) if _veer_t > 0.0 else 0.0
	for turn: float in [0.45, 0.9, 1.35, 1.8, 2.3]:
		for s: float in ([side] if side != 0.0 else [1.0, -1.0]):
			if world.clear_way(global_position, global_position + ahead.rotated(turn * s), body_radius) >= 1.0:
				desired = desired.rotated(turn * s)
				_veer = s
				_veer_t = 0.5
				return
	_veer_t = 0.0


## where to chase: the targeted shrine / snare, or the player
func target_pos() -> Vector2:
	if _struct_alive():
		return _struct.global_position if not _struct is Extraction else (_struct as Extraction).edge(global_position)
	return target_player.global_position if target_player else global_position


## cached line of sight to whatever is being chased (structures sit in the open)
func can_see_target() -> bool:
	return true if _struct_alive() else _los


## land an attack on the current target
func hit_target(amount: float, dir: Vector2) -> void:
	if _struct_alive() and _struct is Enemy:
		if rogue:
			(_struct as Enemy).take_damage(8.0, dir, 60.0)
	elif _struct_alive():
		_struct.call("take_damage", amount * dmg_mult, self)
	elif target_player:
		target_player.hurt(amount, dir)


## path-only movement (no line-of-sight raycasts): used for roaming
func path_dir(target: Vector2, delta: float) -> Vector2:
	if is_boss:
		return _wide_dir(target, delta, false)
	_repath -= delta
	if _repath <= 0.0 or _path_i >= _path.size():
		_repath = randf_range(0.8, 1.2)
		_path = world.find_path(global_position, target)
		_path_i = 1
	while _path_i < _path.size() and global_position.distance_to(_path[_path_i]) < 6.0:
		_path_i += 1
	if _path_i < _path.size():
		return (_path[_path_i] - global_position).normalized()
	return Vector2.ZERO


## bosses: true once the pause after their last attack is over
func ready_to_attack() -> bool:
	return attack_pause <= 0.0


## bosses: an attack (or summon) just ended, the next one waits BOSS_ATTACK_PAUSE
func attack_done() -> void:
	if is_boss:
		attack_pause = BOSS_ATTACK_PAUSE


## breacher: sent flying by `peer`; hitting a wall soon after hurts
func thrown(peer: int) -> void:
	if dead or heavy:
		return
	knock = knock.limit_length(THROWN_MAX)
	slam_t = 0.5
	_slam_peer = peer


func _check_slam(push: Vector2) -> void:
	if push.length() < 160.0:
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var wall := c.get_collider() as CollisionObject2D
		if wall and wall.collision_layer & 1 and c.get_normal().dot(push.normalized()) < -0.5:
			slam_t = 0.0
			knock = Vector2.ZERO
			stun_for(SLAM_STUN)
			world.sfx_at("thud", global_position, 0.0, 0.1)
			world.fx_ring(global_position, 16.0, 0.2, Color(1.0, 0.85, 0.5))
			world.attacker = _slam_peer
			take_damage(SLAM_DMG, c.get_normal(), 0.0)
			world.attacker = 0
			return


func stun_for(t: float) -> void:
	stun = maxf(stun, t * (0.3 if heavy else 1.0))


func slow_for(t: float, mult: float = 0.3) -> void:
	_slows[mult] = maxf(float(_slows.get(mult, 0.0)), t)


## crippling ammo: slower with each attack
func cripple() -> void:
	_cripple = minf(CRIPPLE_MOST, _cripple + CRIPPLE_STEP)
	_cripple_t = CRIPPLE_TIME


## poisonous ammo: worse with each attack
func poison(peer: int) -> void:
	var now: float = _burns["poison"][0] if _burns.has("poison") else 0.0
	_burns["poison"] = [minf(POISON_MOST, now + POISON_STEP), POISON_TIME, peer]


func burn(what: String, dps: float, t: float, peer: int) -> void:
	_burns[what] = [dps, t, peer]


## its speed, slows included (1 = none)
func pace() -> float:
	var m := 1.0 - _cripple
	for k: float in _slows:
		m = minf(m, k)
	return m


## slows wearing off, damage over time
func tick_status(delta: float) -> void:
	for k: float in _slows.keys():
		_slows[k] -= delta
		if _slows[k] <= 0.0:
			_slows.erase(k)
	_cripple_t -= delta
	if _cripple_t <= 0.0:
		_cripple = 0.0
	_obeys = maxf(0.0, _obeys - delta)
	if _burns.is_empty():
		return
	_burn_t -= delta
	if _burn_t > 0.0:
		return
	_burn_t = BURN_TICK
	for what: String in _burns.keys():
		var b: Array = _burns[what]
		b[1] -= BURN_TICK
		if b[1] <= -0.01:
			_burns.erase(what)
			continue
		world.attacker = b[2]
		take_damage(float(b[0]) * BURN_TICK, Vector2.ZERO, 0.0)
		world.attacker = 0
		if dead:
			return


## Gold's chain holds it: it goes for the other monsters at once. False: this one can't be made to, or (`alone`) there's
## nobody else for it to fight
func obey(gold: Player, dmg: float, alone: bool = true) -> bool:
	if heavy or disguised or dead or (not alone and _nearest_other() == null):
		return false
	tamer = gold
	_tame_dmg = dmg
	_obeys = 0.3
	alert()
	return true


## the nearest monster it could fight within a chain's reach, those it can see first
func _nearest_other() -> Enemy:
	var best: Enemy = null
	var near := TAME_RANGE
	for e: Enemy in world.enemies:
		if e == self or e.dead or e.disguised or e.jailed or e._obeys > 0.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < TAME_RANGE and not world.has_los(global_position, e.global_position):
			d += TAME_RANGE * 0.5
		if d < near:
			near = d
			best = e
	return best


## friends only know its tint
static func is_tamed(tint: Color) -> bool:
	return tint.r > 1.8 and tint.r < 2.0 and tint.b < 0.6


## a chained monster's blow: it rears back in its own attack's pose, then throws itself on the other
const TAMED := Color(1.85, 1.5, 0.5)
const TAME_WINDUP := 0.28
const TAME_LUNGE := 0.14
const TAME_POSE := {"patient": 5, "mimic": 6}  ## the others' is 4 (Models.POSES)


func _obey(delta: float) -> void:
	_tame_t -= delta
	desired = Vector2.ZERO
	var since := 1.0 - _tame_t  # the blow began that long ago
	if stun <= 0.0 and is_instance_valid(tamer):
		_victim = _nearest_other()
		var run := maxf(speed * 1.4, 70.0) * speed_mult
		if _victim == null:
			if global_position.distance_to(tamer.global_position) > 45.0:
				desired = global_position.direction_to(tamer.global_position) * run
		else:
			var to := _victim.global_position - global_position
			var reach := body_radius + _victim.hurt_radius + 6.0
			if since < TAME_WINDUP:
				pass
			elif since < TAME_WINDUP + TAME_LUNGE:
				desired = to.normalized() * 170.0
			elif to.length() > reach:
				desired = chase_dir(_victim.global_position, delta) * run
			elif _tame_t <= 0.0:
				_tame_t = 1.0
				_tame_hit = false
				since = 0.0
			if not _tame_hit and since >= TAME_WINDUP and to.length() < reach + 14.0:
				_tame_hit = true
				world.attacker = tamer.peer_id
				world.strike = tamer.new_strike()
				_victim.take_damage(_tame_dmg, to.normalized(), 40.0)
				world.strike = null
				world.attacker = 0
				world.sfx_at("hit", global_position, -6.0, 0.2)
	desired *= pace()
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	_unstick(delta)
	if desired != Vector2.ZERO:
		anim_t += delta * 8.0
	if since < TAME_WINDUP + 0.05:
		sprite.frame = int(TAME_POSE.get(kind, 4))
	else:
		sprite.frame = int(anim_t) % 4 if kind != "mimic" else 2 + int(anim_t) % 2  # its first two are a crate


## Dread: runs away from `from` (bosses don't, nor does a skeleton lying in a pile)
func flee_from(from: Vector2, t: float) -> void:
	if heavy or disguised or (kind == "skeleton" and sprite.frame == 6):
		return
	fear = maxf(fear, t)
	_fear_from = from
	if kind != "mimic" and sprite.frame >= 4:
		sprite.frame = 0  # it drops what it was doing


func weaken_for(t: float) -> void:
	weaken = maxf(weaken, t)


func status_tint() -> Color:
	if flash > 0.0:
		return Color(4, 4, 4)
	if stun > 0.0:
		return Color(0.7, 0.8, 1.6)
	if fear > 0.0:
		return Color(1.35, 0.6, 1.5)
	if _obeys > 0.0:
		return TAMED
	if exposed > 0.0:
		return Color(1.5, 0.8, 0.45)
	if _burns.has("poison"):
		return Color(0.65, 1.35, 0.5)
	if pace() < 1.0:
		return Color(0.85, 0.85, 1.1)
	if weaken > 0.0:
		return Color(1.1, 0.75, 1.3)
	return base_tint


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if dead:
		return
	var hit_by := world.strike  # not for what this blow sets off
	world.strike = null
	if amount < 1000.0:
		amount *= Game.relic_mult("dmg")  # team relic bonus (everything that hurts monsters is the team's)
		amount *= Game.deal_damage(world.attacker, is_boss)
		if exposed > 0.0:
			amount *= EXPOSED_MULT
		if hit_by:
			amount += hit_by.bonus
	hp -= amount
	if wounded_at < 0.0:
		wounded_at = Game.run_time
	on_hurt()
	if home_room >= 0:
		leashed = false  # cantina: attacked, it comes after you
	var now := Time.get_ticks_msec()
	if now >= (_next_held if chained else _next_blink):
		flash = 0.07
		_next_blink = now + BLINK_GAP
		if chained:
			_next_held = now + HELD_GAP
	chained = false
	if not is_boss:  # a boss is never pushed around
		knock += dir * knockback
	alert()
	if amount < 1000.0 and Time.get_ticks_msec() >= _next_hit_fx:
		_next_hit_fx = Time.get_ticks_msec() + 120  # rapid hits (chainsaw) share one splash/sound
		if mech:
			world.spawn_spark(global_position + sprite_offset * 0.6)
			world.sfx_at("clank", global_position, -6.0)
		elif bloodless:
			world.spawn_spark(global_position + sprite_offset * 0.6)
			world.sfx_at("hit", global_position, -8.0, 0.3)
		else:
			world.spawn_blood(global_position, dir, 5, green_blood)
			world.sfx_at("hit", global_position, -4.0)
	if hp <= 0.0:
		die(dir)
	if hit_by:
		hit_by.land(self)
		world.strike = hit_by


func die(dir: Vector2) -> void:
	dead = true
	Game.kills += 1
	Game.tape_kill()
	world.gold_kill(global_position)
	var killer := world.player_by_peer(world.attacker)
	if killer:
		Game.on_player_kill(killer)
	Game.add_xp(xp_value)
	world.on_enemy_died(self)
	if mech:
		world.spawn_wreck(global_position)
	elif bloodless:
		world.spawn_spark(global_position + sprite_offset * 0.5)
		world.sfx_at("rattle", global_position, -4.0, 0.2)
	else:
		world.spawn_gibs(global_position, 5, green_blood)
		world.spawn_blood(global_position, dir, 10, green_blood)
	var prev_mult := world.hostile_mult  # can die during another monster's turn (the Lich's mages)
	world.hostile_mult = dmg_mult  # e.g. the fury baby's rot
	on_death()
	world.hostile_mult = prev_mult
	queue_free()


func on_death() -> void:
	pass


## gone, without being a kill for anyone
func vanish() -> void:
	dead = true
	world.on_enemy_died(self)
	queue_free()


## nothing touches it (every machine)
func out_of_reach() -> bool:
	return false


## right after its health falls, before the death check: a boss can still save itself here
func on_hurt() -> void:
	pass


# ------------------------------------------------------------------ what several of them do
## its legs: `rate` steps a second, while it moves
func _walk(delta: float, rate: float = 6.0) -> void:
	_stride(delta, rate if desired.length() > 1.0 else 0.0)


func _stride(delta: float, rate: float) -> void:
	anim_t += delta * rate
	sprite.frame = int(anim_t) % 4


## one more monster at its side, kept in `list`. Null when the area is full
func _summon(what: String, at: Vector2, list: Array[Enemy]) -> Enemy:
	var e := world.spawn_enemy(at, what)
	if e:
		e.alert()
		list.append(e)
	return e


## how many of `list` are left (the others are taken out)
func _count_alive(list: Array[Enemy]) -> int:
	for i in range(list.size() - 1, -1, -1):
		if not is_instance_valid(list[i]) or list[i].dead:
			list.remove_at(i)
	return list.size()


## what it called goes with it
func _take_along(list: Array[Enemy]) -> void:
	for e in list:
		if is_instance_valid(e) and not e.dead:
			e.take_damage(1e5, Vector2.ZERO, 0.0)


## a floor spot in its room, away from the player when possible, `margin` px from the walls
func _blink_spot(player_pos: Vector2, margin: float) -> Vector2:
	var best := global_position
	for i in 12:
		var p := Vector2(randf_range(home.position.x + margin, home.end.x - margin),
			randf_range(home.position.y + margin, home.end.y - margin))
		if not world.is_open(Vector2i((p / World.TILE).floor())):
			continue
		best = p
		if p.distance_to(player_pos) > 90.0:
			break
	return best
