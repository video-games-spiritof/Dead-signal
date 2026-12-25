class_name Turret
extends Node2D
## White's turret (max 3, a 4th replaces the oldest). Shoots the closest monster it can see.
## 12 rounds, then 2 s to reload. Upgrade: 24 rounds, and it heals the allies around it.
## Monsters can destroy it.
## Side-grades: Second shot (now and then, a bomb that leaves a circle where monsters are slower); Tesla (its arc
## hits several at once).

const RANGE := 210.0
const FIRE_EVERY := 0.3
const HEAL_EVERY := 4.0  ## for each ally, however many turrets are around him
const TESLA_RANGE := 90.0
const TESLA_EVERY := 0.6

var world: World
var puppet := false  ## client copy: aims at the nearest monster for show, the host fires
var rounds := 12
var reload_time := 2.0
var dmg := 1.0
var heal_radius := 0.0  ## upgrade
var bomb := 0.0  ## seconds between two bombs (0 = none)
var mix := ""  ## the special ammo it was made with (Strike)
var tesla := 0  ## monsters hit by each arc
var hp := 8.0
var dead := false
var _ammo := 12
var _reload := 0.0
var _cd := 0.0
var _scan := 0.0
var _bomb_t := 1.0
var _target: Enemy
var _aim := Vector2.RIGHT
var _flash := 0.0
var _muzzle := 0.0
var pose: Pose


func _ready() -> void:
	pose = Pose.new()
	add_child(pose)
	_ammo = rounds
	if heal_radius > 0.0:
		var waves := HealWaves.new()  # shows the healing radius
		waves.radius = heal_radius
		waves.source = self
		world.glow.add_child(waves)


func _process(delta: float) -> void:
	_flash -= delta
	_muzzle -= delta
	_cd -= delta
	_scan -= delta
	pose.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	if _scan <= 0.0:
		_scan = 0.2
		_target = _find_target()
	if is_instance_valid(_target):
		_aim = _aim.slerp((_target.global_position + Vector2(0, -8) - _gun_pos()).normalized(), minf(1.0, delta * 12.0))
	if puppet:
		return
	_heal()
	_bomb_t -= delta
	if bomb > 0.0 and _bomb_t <= 0.0 and is_instance_valid(_target) and not _target.dead:
		_bomb_t = bomb
		world.attacker = int(get_meta("owner", 0))
		world.lob_goo(global_position, _target.global_position)
		world.attacker = 0
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			_ammo = rounds
		return
	if not is_instance_valid(_target) or _target.dead or _cd > 0.0:
		return
	_ammo -= 1
	_muzzle = 0.06
	if tesla > 0:
		_zap()
		return
	_cd = FIRE_EVERY
	var dir := (_target.global_position - global_position).normalized()
	world.attacker = int(get_meta("owner", 0))
	world.strike = world.strike_of(world.attacker, mix)
	world.spawn_bullet(global_position + dir * 8.0, dir.rotated(randf_range(-0.04, 0.04)), 520.0, dmg, 0.5, 0, 20.0)
	world.sfx_at("pistol", global_position, -8.0, 0.2)
	world.make_noise(global_position, 160.0)
	world.strike = null
	world.attacker = 0
	_check_ammo()


func _check_ammo() -> void:
	if _ammo <= 0:
		_reload = reload_time
		world.sfx_at("reload", global_position, -6.0)


## Tesla: one arc to each of the closest monsters
func _zap() -> void:
	_cd = TESLA_EVERY
	var near := world.enemies.filter(func(e: Enemy) -> bool:
		return not e.dead and not e.disguised and e.global_position.distance_to(global_position) < TESLA_RANGE \
			and world.has_los(global_position, e.global_position))
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	world.attacker = int(get_meta("owner", 0))
	world.strike = world.strike_of(world.attacker, mix)
	for e: Enemy in near.slice(0, tesla):
		world.fx_beam(global_position, e.global_position, 0.2, Color(0.55, 0.85, 1.0))
		e.take_damage(dmg, (e.global_position - global_position).normalized(), 0.0)
	world.sfx_at("snap", global_position, -6.0, 0.5)
	world.make_noise(global_position, 100.0)
	world.strike = null
	world.attacker = 0
	_check_ammo()


func _find_target() -> Enemy:
	var best: Enemy = null
	var best_d := RANGE if tesla <= 0 else TESLA_RANGE
	for e: Enemy in world.enemies:
		if e.dead or e.disguised:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d and world.has_los(global_position, e.global_position):
			best_d = d
			best = e
	return best


func _heal() -> void:
	if heal_radius <= 0.0:
		return
	for p in world.alive_players():
		if p.hp < p.max_hp and p.heal_mult() > 0.0 and absf(Game.run_time - p.medic_at) >= HEAL_EVERY \
				and p.global_position.distance_to(global_position) <= heal_radius:
			p.medic_at = Game.run_time
			p.heal_f(1.0)
			world.sfx_from(p, "heal", -8.0, 0.0)
			world.spawn_spark(p.global_position + Vector2(0, -16))


func _gun_pos() -> Vector2:
	return global_position + Vector2(0, -15)


func take_damage(amount: float, attacker: Node = null) -> void:
	if dead or puppet:
		return
	hp -= amount
	_flash = 0.1
	world.spawn_spark(global_position + Vector2(0, -10))
	world.sfx_at("hit", global_position, -4.0)
	if attacker is Enemy:
		(attacker as Enemy).reveal(5.0)
	if hp <= 0.0:
		dead = true
		world.minimap_ping(global_position, Color(1.0, 0.3, 0.25))
		world.sfx_at("snap", global_position, 0.0)
		queue_free()
