class_name Enemy
extends CharacterBody2D
## Base monster: senses the player, chases with line-of-sight or A* paths,
## takes damage, bleeds, dies and grants XP. Subclasses implement think().

const RADAR_RANGE := 220.0  ## Blind Faith's bonus: always on the map this close
const SLEEP_DISTANCE := 650.0
const EXPOSED_MULT := 1.3
const SLAM_DMG := 6.0  ## breacher: thrown against a wall
const SLAM_STUN := 1.5
const THROWN_MAX := 560.0  ## px/s: how fast the breacher can send it flying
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
var frames := 4
var heavy := false  ## bosses / prisoner: resist stuns, can't be pulled or teleported
var is_boss := false  ## area bosses: nothing the players do ever moves them (no knockback)
var never_sleeps := false  ## the Death keeps roaming (and recovering) even far from everyone
var mech := false  ## robots and drones: sparks instead of blood, blow up when they die
var bloodless := false  ## skeletons, wraiths, the Lich: sparks instead of blood, no gibs
var disguised := false  ## disguised (mimic): ignored by aim assist, builds, pulls and the minimap
var base_tint := Color.WHITE
var home := Rect2()  ## when leashed, the monster never leaves this rect (e.g. cantina zombies)
var post := Rect2()  ## where it stands guard: it stays inside until it's after someone
var home_room := -1  ## room index: the leash breaks once the player has walked into it
var leashed := false

var dead := false
var aggro := false
var desired := Vector2.ZERO
var knock := Vector2.ZERO
var flash := 0.0
var stun := 0.0  ## cannot act while > 0
var slow := 0.0  ## moves at 30% speed while > 0
var exposed := 0.0  ## Exposed: takes EXPOSED_MULT damage while > 0
var rooted := 0.0  ## bear trap: can't move while > 0
var fear := 0.0  ## Dread: runs away from `_fear_from` while > 0
var _fear_from := Vector2.ZERO
var pact_t := 0.0  ## Pact: if it dies while > 0, it gets up on `pact_peer`'s side
var pact_peer := 0
var slam_t := 0.0  ## breacher: hurt and stunned if it hits a wall while > 0
var _slam_peer := 0
var weaken := 0.0  ## upgraded mirror: half speed and half attack speed while > 0
var attack_pause := 0.0  ## bosses: no new attack (or summon) until this runs out
var sprite: Pose
var _path := PackedVector2Array()
var _path_i := 0
var _blocked_t := 0.0  ## time spent pushing against something
var _detour_t := 0.0  ## follows the path for this long, even with the target in sight
var _repath := 0.0
var _wander := Vector2.ZERO
var _wander_t := 0.0
var _sense_t := 0.0
var anim_t := 0.0
var foe: Enemy  ## another monster it fights before anyone else (Green's and White's cells)
var rogue := false  ## White's stolen creations: what they hit in `foe` really hurts
var _struct: Node2D  ## a nearby Occultist build this monster attacks instead of the player
var _struct_t := 0.0
var _lured := false  ## `_struct` is an alpha wolf or a decoy: it goes for it even if the player is closer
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
	sprite.hframes = frames
	sprite.offset = sprite_offset
	add_child(sprite)
	hp = max_hp
	_sense_t = randf() * 0.3
	anim_t = randf() * 4.0


## the player it goes after
func pick_target() -> Player:
	return world.nearest_player(global_position)


## override: set `desired` velocity and animation
func think(_delta: float, _to_player: Vector2, _dist: float) -> void:
	pass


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
	slow = maxf(0.0, slow - delta)
	weaken = maxf(0.0, weaken - delta)
	exposed = maxf(0.0, exposed - delta)
	rooted = maxf(0.0, rooted - delta)
	fear = maxf(0.0, fear - delta)
	pact_t = maxf(0.0, pact_t - delta)
	attack_pause = maxf(0.0, attack_pause - delta * Game.boss_cd_rate())
	sprite.modulate = status_tint()
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = randf_range(0.18, 0.26)
		_los = world.has_los(global_position, p.global_position)
		if not aggro and world.state == "play" and (d < 60.0 or (d < sense_range and _los)):
			alert()
		if leashed and home_room >= 0 and _los and d < sense_range:
			leashed = false  # cantina: it saw you, it follows you out
	# a shrine or snare closer than the player becomes the target
	if is_instance_valid(foe) and not foe.dead:
		_struct = foe
		to_p = foe.global_position - global_position
		d = to_p.length()
	elif aggro:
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
	desired = Vector2.ZERO
	if stun > 0.0:
		pass
	elif fear > 0.0:
		desired = (global_position - _fear_from).normalized() * maxf(speed, 60.0)
	elif world.state == "play" and not p.dead:
		world.hostile_mult = dmg_mult
		think(delta * (0.5 if weaken > 0.0 else 1.0), to_p, d)  # weakened: attacks wind up twice as slow
		world.hostile_mult = 1.0
	elif not aggro or p.dead:
		wander(delta)
	if leashed and home.has_area() and not home.has_point(global_position + desired * 0.2):
		desired = Vector2.ZERO  # stays in its room until the player has been inside
	if not aggro and post.has_area() and not post.has_point(global_position + desired * 0.2):
		desired = Vector2.ZERO
	desired *= speed_mult
	if slow > 0.0:
		desired *= 0.3  # 70% slow
	if weaken > 0.0:
		desired *= 0.5
	if rooted > 0.0:
		desired = Vector2.ZERO
	if collision_mask & 1:  # lunges and charges leap over chairs and candles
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
	# it can see its target through a gap it doesn't fit in: go around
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
	if absf(velocity.x) > 2.0:
		sprite.flip_h = velocity.x < 0.0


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
	seen = (dv < (300.0 if world.lit() else 70.0) or (dv < 230.0 and absf(v.aim.angle_to(-to_v)) < deg_to_rad(30.0))) \
		and world.has_los(global_position, v.global_position)


## client: mirror the host
func apply_net(pos: Vector2, frame_i: int, flip: bool, tint: Color) -> void:
	net_pos = pos
	if frame_i < frames:
		sprite.frame = frame_i
	sprite.flip_h = flip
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


## where to chase: the targeted shrine / snare, or the player
func target_pos() -> Vector2:
	if _struct_alive():
		return _struct.global_position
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


func slow_for(t: float) -> void:
	slow = maxf(slow, t)


## bear trap: held in place (it can still attack what's in reach)
func root_for(t: float) -> void:
	rooted = maxf(rooted, t * (0.3 if heavy else 1.0))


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
	if exposed > 0.0:
		return Color(1.5, 0.8, 0.45)
	if slow > 0.0:
		return Color(0.85, 0.85, 1.1)
	if weaken > 0.0:
		return Color(1.1, 0.75, 1.3)
	return base_tint


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if dead:
		return
	if amount < 1000.0:
		amount *= Game.relic_mult("dmg")  # team relic bonus (everything that hurts monsters is the team's)
		amount *= Game.deal_damage(world.attacker, is_boss)
		if exposed > 0.0:
			amount *= EXPOSED_MULT
	hp -= amount
	on_hurt()
	if home_room >= 0:
		leashed = false  # cantina: attacked, it comes after you
	flash = 0.07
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


func die(dir: Vector2) -> void:
	dead = true
	Game.kills += 1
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
	if pact_t > 0.0 and not heavy:
		world.raise_thrall(self)
	queue_free()


func on_death() -> void:
	pass


## right after its health falls, before the death check: a boss can still save itself here
func on_hurt() -> void:
	pass
