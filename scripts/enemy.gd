class_name Enemy
extends CharacterBody2D
## Base monster: senses the player, chases with line-of-sight or A* paths,
## takes damage, bleeds, dies and grants XP. Subclasses implement think().

const SLEEP_DISTANCE := 650.0

var world: World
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

var dead := false
var aggro := false
var desired := Vector2.ZERO
var knock := Vector2.ZERO
var flash := 0.0
var stun := 0.0  ## cannot act while > 0
var slow := 0.0  ## moves at 30% speed while > 0
var sprite: Sprite2D
var _path := PackedVector2Array()
var _path_i := 0
var _repath := 0.0
var _wander := Vector2.ZERO
var _wander_t := 0.0
var _sense_t := 0.0
var anim_t := 0.0
var _shrine: BatShrine  ## a nearby bat shrine this monster attacks instead of the player
var _shrine_t := 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 2 | 4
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
	var p := world.player
	var to_p := p.global_position - global_position
	var d := to_p.length()
	if d > SLEEP_DISTANCE and not aggro:
		return
	flash = maxf(0.0, flash - delta)
	stun = maxf(0.0, stun - delta)
	slow = maxf(0.0, slow - delta)
	sprite.modulate = status_tint()
	if not aggro and world.state == "play":
		_sense_t -= delta
		if _sense_t <= 0.0:
			_sense_t = 0.25
			if d < 60.0 or (d < sense_range and world.has_los(global_position, p.global_position)):
				alert()
	# a bat shrine closer than the player becomes the target
	if aggro:
		_shrine_t -= delta
		if _shrine_t <= 0.0:
			_shrine_t = 0.3
			_shrine = world.structure_target(global_position, 70.0)
		if is_instance_valid(_shrine) and not _shrine.dead and global_position.distance_to(_shrine.global_position) < d:
			to_p = _shrine.global_position - global_position
			d = to_p.length()
		else:
			_shrine = null
	desired = Vector2.ZERO
	if stun > 0.0:
		pass
	elif world.state == "play" and not p.dead:
		think(delta, to_p, d)
	elif not aggro or p.dead:
		wander(delta)
	if slow > 0.0:
		desired *= 0.3  # 70% slow
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	if absf(velocity.x) > 2.0:
		sprite.flip_h = velocity.x < 0.0


func wander(delta: float) -> void:
	_wander_t -= delta
	if _wander_t <= 0.0:
		_wander_t = randf_range(1.0, 3.0)
		_wander = Vector2.ZERO if randf() < 0.4 else Vector2.from_angle(randf() * TAU) * speed * 0.4
	desired = _wander


## direction toward a target: straight if visible, otherwise follow an A* path
func chase_dir(target: Vector2, delta: float) -> Vector2:
	if world.has_los(global_position, target):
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


## where to chase: the targeted shrine, or the player
func target_pos() -> Vector2:
	return _shrine.global_position if is_instance_valid(_shrine) else world.player.global_position


## land an attack on the current target
func hit_target(amount: int, dir: Vector2) -> void:
	if is_instance_valid(_shrine) and not _shrine.dead:
		_shrine.take_damage(amount)
	else:
		world.player.hurt(amount, dir)


func stun_for(t: float) -> void:
	stun = maxf(stun, t)


func slow_for(t: float) -> void:
	slow = maxf(slow, t)


func status_tint() -> Color:
	if flash > 0.0:
		return Color(4, 4, 4)
	if stun > 0.0:
		return Color(0.7, 0.8, 1.6)
	if slow > 0.0:
		return Color(0.85, 0.85, 1.1)
	return Color.WHITE


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	if dead:
		return
	hp -= amount
	flash = 0.07
	knock += dir * knockback
	alert()
	if amount < 1000.0:
		world.spawn_blood(global_position, dir, 5, green_blood)
		Sfx.play_at("hit", global_position, -4.0)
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
