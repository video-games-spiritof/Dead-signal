class_name Enemy
extends CharacterBody2D
## Base monster: senses the player, chases with line-of-sight or A* paths,
## takes damage, bleeds, dies and grants XP. Subclasses implement think().

const SLEEP_DISTANCE := 650.0
const ENGAGE_RANGE := 130.0  ## wave monsters turn on a player this close (and in sight)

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
var medpack_chance := 0.06
var green_blood := false
var sprite_offset := Vector2(0, -14)
var frames := 4
var heavy := false  ## bosses / prisoner: resist stuns, can't be pulled or teleported
var base_tint := Color.WHITE
var home := Rect2()  ## when leashed, the monster never leaves this rect (e.g. cantina zombies)
var home_room := -1  ## room index: the leash breaks once the player has walked into it
var leashed := false
var wave := false  ## The Horde: part of a night wave, marches on `objective` (the Nexus)
var objective: Node2D
var _block: Node2D  ## wave: an Occultist creation in the way

var dead := false
var aggro := false
var desired := Vector2.ZERO
var knock := Vector2.ZERO
var flash := 0.0
var stun := 0.0  ## cannot act while > 0
var slow := 0.0  ## moves at 30% speed while > 0
var weaken := 0.0  ## upgraded mirror: half speed and half attack speed while > 0
var sprite: Sprite2D
var _path := PackedVector2Array()
var _path_i := 0
var _repath := 0.0
var _wander := Vector2.ZERO
var _wander_t := 0.0
var _sense_t := 0.0
var anim_t := 0.0
var _struct: Node2D  ## a nearby Occultist build this monster attacks instead of the player
var _struct_t := 0.0
var _next_hit_fx := 0
var _los := false  ## cached line of sight to the player (refreshed ~5 times a second)
var _los_t := 0.0
var seen := false  ## in the player's light and line of sight (shown on the minimap)
var revealed_until := 0  ## msec: also shown on the minimap until then (snare events)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0 if puppet else 4
	collision_mask = 0 if puppet else 1 | 2 | 4
	net_pos = position
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = body_radius
	shape.shape = circle
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = _texture()
	sprite.hframes = frames
	sprite.offset = sprite_offset
	add_child(sprite)
	hp = max_hp
	_sense_t = randf() * 0.3
	anim_t = randf() * 4.0


func _texture() -> Texture2D:
	return null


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
	if wave:
		_wave_tick(delta)
		return
	target_player = world.nearest_player(global_position)
	var p := target_player
	if p == null:
		velocity = knock
		knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
		move_and_slide()
		return
	var to_p := p.global_position - global_position
	var d := to_p.length()
	if d > SLEEP_DISTANCE:  # far away monsters sleep, even when hunting (big perf win)
		seen = false
		return
	flash = maxf(0.0, flash - delta)
	stun = maxf(0.0, stun - delta)
	slow = maxf(0.0, slow - delta)
	weaken = maxf(0.0, weaken - delta)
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
	if aggro:
		_struct_t -= delta
		if _struct_t <= 0.0:
			_struct_t = 0.3
			_struct = world.structure_target(global_position, 70.0)
		if _struct_alive() and global_position.distance_to(_struct.global_position) < d:
			to_p = _struct.global_position - global_position
			d = to_p.length()
		else:
			_struct = null
	desired = Vector2.ZERO
	if stun > 0.0:
		pass
	elif world.state == "play" and not p.dead:
		think(delta * (0.5 if weaken > 0.0 else 1.0), to_p, d)  # weakened: attacks wind up twice as slow
	elif not aggro or p.dead:
		wander(delta)
	if leashed and home.has_area() and not home.has_point(global_position + desired * 0.2):
		desired = Vector2.ZERO  # stays in its room until the player has been inside
	if slow > 0.0:
		desired *= 0.3  # 70% slow
	if weaken > 0.0:
		desired *= 0.5
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	if absf(velocity.x) > 2.0:
		sprite.flip_h = velocity.x < 0.0


## The Horde: head for the objective; fight players who come close and in sight on the way,
## and break the Occultist's creations that stand in the way. Never sleeps.
func _wave_tick(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	stun = maxf(0.0, stun - delta)
	slow = maxf(0.0, slow - delta)
	weaken = maxf(0.0, weaken - delta)
	sprite.modulate = status_tint()
	aggro = true
	target_player = world.nearest_player(global_position)
	var p := target_player
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = randf_range(0.18, 0.26)
		_los = p != null and world.has_los(global_position, p.global_position)
	if not is_instance_valid(objective) or bool(objective.get("dead")):
		objective = world.nexus
	var engage := p != null and _los and global_position.distance_to(p.global_position) < ENGAGE_RANGE
	_struct = null
	if not engage:
		_struct_t -= delta
		if _struct_t <= 0.0:
			_struct_t = 0.3
			_block = world.structure_target(global_position, 40.0)
		if is_instance_valid(_block) and not bool(_block.get("dead")):
			_struct = _block
		else:
			_struct = objective
	var goal := global_position
	if engage:
		goal = p.global_position
	elif _struct_alive():
		goal = _struct.global_position
	var to := goal - global_position
	desired = Vector2.ZERO
	if stun <= 0.0 and world.state == "play":
		think(delta * (0.5 if weaken > 0.0 else 1.0), to, to.length())
	if slow > 0.0:
		desired *= 0.3
	if weaken > 0.0:
		desired *= 0.5
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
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
	seen = (dv < 70.0 or (dv < 230.0 and absf(v.aim.angle_to(-to_v)) < deg_to_rad(30.0))) \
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
	if can_see:
		_path = PackedVector2Array()
		return (target - global_position).normalized()
	_repath -= delta
	if _repath <= 0.0 or _path_i >= _path.size():
		_repath = randf_range(0.35, 0.65)
		_path = world.find_path(global_position, target)
		_path_i = 1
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
	if _struct_alive():
		_struct.call("take_damage", amount, self)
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


func stun_for(t: float) -> void:
	stun = maxf(stun, t * (0.3 if heavy else 1.0))


func slow_for(t: float) -> void:
	slow = maxf(slow, t)


func weaken_for(t: float) -> void:
	weaken = maxf(weaken, t)


func status_tint() -> Color:
	if flash > 0.0:
		return Color(4, 4, 4)
	if stun > 0.0:
		return Color(0.7, 0.8, 1.6)
	if slow > 0.0:
		return Color(0.85, 0.85, 1.1)
	if weaken > 0.0:
		return Color(1.1, 0.75, 1.3)
	return base_tint


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if dead:
		return
	hp -= amount
	if home_room >= 0:
		leashed = false  # cantina: attacked, it comes after you
	flash = 0.07
	knock += dir * knockback
	alert()
	if amount < 1000.0 and Time.get_ticks_msec() >= _next_hit_fx:
		_next_hit_fx = Time.get_ticks_msec() + 120  # rapid hits (chainsaw) share one splash/sound
		world.spawn_blood(global_position, dir, 5, green_blood)
		world.sfx_at("hit", global_position, -4.0)
	if hp <= 0.0:
		die(dir)


func die(dir: Vector2) -> void:
	dead = true
	Game.kills += 1
	Game.add_xp(xp_value)
	world.on_enemy_died(self)
	world.spawn_gibs(global_position, 5, green_blood)
	world.spawn_blood(global_position, dir, 10, green_blood)
	if randf() < medpack_chance:
		world.spawn_medpack.call_deferred(global_position)
	on_death()
	queue_free()


func on_death() -> void:
	pass
