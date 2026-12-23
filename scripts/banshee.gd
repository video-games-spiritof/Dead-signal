class_name Banshee
extends Enemy
## Laboratory banshee (a failed experiment): floats around her room keeping her distance, and screams
## to birth undead babies when she sees you.
## Boss version (the Laboratory's): tougher and bigger, 3 babies per scream, and a silk trap thrown
## in a line (dazes whoever it catches and puts 4 mechanical spiders on them, like Purple's net).
## Below 40% health she enrages: faster, her babies are fury babies (twice the stats, rot pools
## when they die), and when the silk trap catches someone, every baby near them pounces.

const SPAWN_EVERY := 4.0
const MAX_BABIES := 6
const SILK_EVERY := 7.0
const POUNCE_RANGE := 140.0  ## enraged: babies this close to a caught player jump at them
const SILK_TINT := Color(1.0, 0.95, 0.85)

var _spawn := 1.5
var _scream_t := 0.0
var _babies: Array[Baby] = []
var _float := 0.0
var spawn_every := SPAWN_EVERY
var max_babies := MAX_BABIES
var enraged := false
var _silk_cd := 3.0
var _silk_t := 0.0  ## > 0 while she winds up the throw


func _init() -> void:
	max_hp = 18.0
	speed = 30.0
	hurt_radius = 10.0
	body_radius = 6.0
	xp_value = 6
	sense_range = 220.0
	medpack_chance = 0.3
	frames = 5
	sprite_offset = Vector2(0, -20)


## Laboratory boss version: much tougher, bigger, more babies, faster screams, silk traps.
func make_boss() -> void:
	is_boss = true
	max_hp = 180.0
	hurt_radius = 14.0
	xp_value = 12
	heavy = true
	medpack_chance = 0.0  # bosses drop no med packs
	spawn_every = 3.5
	max_babies = 8


func _ready() -> void:
	super._ready()
	if is_boss:
		sprite.scale = Vector2(1.5, 1.5)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/banshee.png")


func on_alert() -> void:
	_scream()
	if is_boss:
		world.on_boss_awake(self, "THE BANSHEE")


func on_hurt() -> void:
	if is_boss and not enraged and hp > 0.0 and hp < max_hp * 0.4:
		enraged = true
		speed = 40.0
		_scream()
		world.say("THE BANSHEE SHRIEKS IN FURY", Color(0.75, 1.0, 0.6))


func think(delta: float, to_p: Vector2, d: float) -> void:
	_float += delta
	sprite.offset.y = sprite_offset.y + sin(_float * 2.5) * 2.0  # hovering
	_scream_t -= delta
	sprite.frame = 4 if _scream_t > 0.0 or _silk_t > 0.0 else int(_float * 4.0) % 4
	if not aggro:
		wander(delta)
		return
	if _silk_t > 0.0:  # winding up the silk trap: she stops to aim
		_silk_t -= delta
		sprite.flip_h = to_p.x < 0.0
		if _silk_t <= 0.0:
			world.throw_hostile_net(global_position + to_p.normalized() * 12.0, to_p.normalized(), SILK_TINT,
				_on_silk_catch if enraged else Callable())
			world.sfx_at("throw", global_position, 0.0, -0.3)
			attack_done()
		return
	# keep her distance
	if d < 80.0:
		desired = -to_p.normalized() * speed
	elif d > 150.0:
		desired = chase_dir(target_pos(), delta) * speed
	if is_boss:
		_silk_cd -= delta * Game.boss_cd_rate()
		if ready_to_attack() and _silk_cd <= 0.0 and d < 220.0 and _los:
			_silk_cd = SILK_EVERY
			_silk_t = 0.5
			world.fx_ring(global_position, 18.0, _silk_t, SILK_TINT, true, self)
			return
	_spawn -= delta * Game.boss_cd_rate()
	if ready_to_attack() and _spawn <= 0.0 and d < 240.0 and _los:
		_spawn = spawn_every
		_scream()
		for i in (3 if is_boss else 2):
			_spawn_baby()
		attack_done()


## enraged: the silk trap caught `p`, and every baby nearby jumps at them
func _on_silk_catch(p: Player) -> void:
	for e: Enemy in world.enemies:
		if e is Baby and not (e is MechSpider) and not e.dead \
				and e.global_position.distance_to(p.global_position) < POUNCE_RANGE:
			(e as Baby).pounce(p.global_position)


func _scream() -> void:
	_scream_t = 0.7
	world.sfx_at("scream", global_position, 0.0, 0.1)
	world.shake_area(2.0)


func _spawn_baby() -> void:
	for i in range(_babies.size() - 1, -1, -1):
		if not is_instance_valid(_babies[i]) or _babies[i].dead:
			_babies.remove_at(i)
	if _babies.size() >= max_babies:
		return
	var at := global_position + Vector2(randf_range(-8, 8), randf_range(4, 10))
	var b := world.spawn_enemy(at, "fury_baby" if enraged else "baby") as Baby
	if b:
		b.alert()
		_babies.append(b)
