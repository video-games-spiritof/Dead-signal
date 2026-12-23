class_name Reaper
extends Enemy
## The Death: an unkillable grim reaper roaming the ship (Game.death_area). Every Game.DEATH_HOP
## seconds it moves on to a station next to its own. It drifts around until it sees a player, then
## runs at them, then raises its scythe for 3 s (a ring closes in); whoever is still within REACH,
## in its sight, when the blade comes down takes REAP_DAMAGE and drops.
## Enough damage (STUN_HP) only stuns it for STUN_TIME seconds; then it gets up and hunts again.
## It gives no XP, isn't a kill, and is never knocked back, pulled or teleported.

const REACH := 18.0
const WINDUP := 3.0
const STUN_HP := 100.0
const STUN_TIME := 5.0
const REAP_PAUSE := 4.0  ## after dropping someone it stands over them this long before hunting again

var _state := "hunt"  # hunt | windup | swing | stunned | depart
var _t := 0.0
var _hurt_fx := 0
var _grudge: Dictionary = {}  ## peers who attacked it here: no longer ignored (Marked Soul)
var _ignoring := false  ## everyone it could go after is to be ignored: it only drifts


func _init() -> void:
	max_hp = STUN_HP
	speed = 70.0  # a bit slower than a survivor (82): you can outrun it
	hurt_radius = 10.0
	body_radius = 7.0
	xp_value = 0
	sense_range = 230.0
	medpack_chance = 0.0
	heavy = true
	is_boss = true  # never knocked back
	never_sleeps = true  # it roams the whole area, not just near you
	bloodless = true
	frames = 7
	sprite_offset = Vector2(0, -20)


func _ready() -> void:
	super._ready()
	var eyes := PointLight2D.new()  # two red points in the dark
	eyes.texture = preload("res://assets/sprites/light_radial.png")
	eyes.texture_scale = 0.12
	eyes.color = Color(1.0, 0.15, 0.1)
	eyes.energy = 0.8
	eyes.position = Vector2(0, -27)
	add_child(eyes)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/death.png")


## Marked Soul: under its malus, that player comes first and it always knows where they are; under its
## bonus it ignores them, unless they attacked it
func pick_target() -> Player:
	var best: Player = null
	var best_d := INF
	var marked := false
	for p in world.alive_players():
		var m := Game.deal_flag(p.peer_id, "marked")
		if not m and (p.invisible or world.is_smoked(p.global_position)):
			continue
		if Game.deal_flag(p.peer_id, "death_ignores") and not _grudge.has(p.peer_id):
			continue
		var d := p.global_position.distance_squared_to(global_position)
		if (m and not marked) or (m == marked and d < best_d):
			best = p
			best_d = d
			marked = m
	_ignoring = best == null
	if marked:
		alert()
	elif _ignoring:
		aggro = false
	return best if best else world.nearest_player(global_position)


func alert() -> void:
	if not _ignoring:
		super.alert()


func on_alert() -> void:
	world.sfx_at("wail", global_position, 0.0, -0.5)


## it can't die: enough damage only knocks it down for a while
## it never dies: only World._sync_death takes it away
func die(_dir: Vector2) -> void:
	pass


func take_damage(amount: float, _dir: Vector2, _knockback: float) -> void:
	if dead or _state == "stunned":
		return
	if amount < 1000.0:
		amount *= Game.relic_mult("dmg") * Game.deal_damage(world.attacker, false)
	if world.attacker > 0:
		_grudge[world.attacker] = true  # Marked Soul's bonus only holds for whoever leaves it alone
		_ignoring = false
	hp -= amount
	flash = 0.07
	alert()
	if Time.get_ticks_msec() >= _hurt_fx:
		_hurt_fx = Time.get_ticks_msec() + 150
		world.spawn_spark(global_position + Vector2(0, -18))
		world.sfx_at("hit", global_position, -8.0, -0.4)
	if hp <= 0.0:
		_state = "stunned"
		_t = STUN_TIME
		desired = Vector2.ZERO
		world.sfx_at("rattle", global_position, 2.0, -0.4)


func think(delta: float, to_p: Vector2, d: float) -> void:
	_t -= delta
	if _state != "depart" and Game.death_leaving_soon():
		# about to move on: it stops where it is and black smoke gathers around it for 3 s
		_state = "depart"
		world.spawn_hazard(global_position, 26.0, Game.DEATH_WARN + 0.3, 0.0, false, "death_smoke")
		world.sfx_at("wail", global_position, -2.0, -0.7)
	elif _state == "depart" and not Game.death_leaving_soon():
		_state = "hunt"  # its marked prey just walked in: it stays
	if _ignoring and _state == "windup":
		_state = "hunt"
	match _state:
		"depart":
			sprite.frame = 4
			desired = Vector2.ZERO
		"stunned":
			sprite.frame = 6
			desired = Vector2.ZERO
			if _t <= 0.0:
				hp = max_hp
				_state = "hunt"
				world.sfx_at("wail", global_position, 0.0, -0.3)
		"windup":
			sprite.frame = 4
			sprite.flip_h = to_p.x < 0.0
			if _t <= 0.0:
				_state = "swing"
				_t = 0.3
				world.sfx_at("swing", global_position, 2.0, -0.3)
				if d < REACH and target_player and not target_player.dead \
						and world.has_los(global_position, target_player.global_position):  # never through a wall
					_reap(target_player)
					_t = REAP_PAUSE  # it takes its time with the soul: the others get a chance to run
		"swing":
			sprite.frame = 5
			if _t <= 0.0:
				_state = "hunt"
		_:
			anim_t += delta * 4.0
			sprite.frame = int(anim_t) % 4
			if not aggro:
				wander(delta)
				desired *= 0.6  # drifting
				return
			desired = chase_dir(target_pos(), delta) * speed
			if d < REACH and target_player and _los:
				_state = "windup"
				_t = WINDUP
				world.fx_ring(global_position, 30.0, WINDUP, Color(0.75, 0.85, 1.0), true, self)
				world.sfx_at("wail", global_position, -4.0, -0.6)


const REAP_DAMAGE := 200.0  ## far more than anyone's health: one hit drops you

## one scythe hit on one player: REAP_DAMAGE, through shield and invincibility frames
## (online: down, revivable)
func _reap(p: Player) -> void:
	p.iframes = 0.0
	p.shield = 0.0
	p.pierce_stance = true  # not even Purple's defensive stance stops it
	p.hurt(REAP_DAMAGE, (p.global_position - global_position).normalized())
	p.pierce_stance = false
	world.shake_area(8.0)
