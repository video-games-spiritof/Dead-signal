class_name Rival
extends Rider
## Green or White before they join you (Game.RIVALS), in the cell their key opens. He's busy killing
## the monsters in there; once they're dead (or you hurt him) he turns on you and hunts you through
## the whole area. Beating him makes him playable for good. Subclasses: GreenBoss, WhiteBoss.

const SHOW_MAX := 14.0  ## s: he turns on you by then, whatever is left in the cell
const TURN_TIME := 1.3

var rival := ""  ## Game.RIVALS id
var taunt := ""
var color := Color.WHITE
var _phase := "wait"  # wait | show | turn | fight
var _phase_t := 0.0
var _victims: Array[Enemy] = []
var _provoked := false
var _aim := Vector2.DOWN
var _hand: Sprite2D  ## what he holds
var _hand_icon := 0  ## column in weapons.png


func _init() -> void:
	super._init()
	xp_value = 20
	frames = 4
	sprite_offset = Vector2(0, -14)
	hurt_radius = 13.0
	body_radius = 7.0


func _ready() -> void:
	super._ready()
	sprite.vframes = 3
	sprite.scale = Vector2(1.25, 1.25)
	_hand = Sprite2D.new()
	_hand.texture = preload("res://assets/sprites/weapons.png")
	_hand.region_enabled = true
	_hand.region_rect = Rect2(_hand_icon * 20, 0, 20, 10)
	_hand.offset = Vector2(8, 0)
	_hand.scale = Vector2(1.25, 1.25)
	add_child(_hand)
	var l := PointLight2D.new()  # you see him coming in the dark
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = 0.35
	l.color = color
	l.energy = 0.7
	l.shadow_enabled = false  # perf
	l.position = Vector2(0, -10)
	add_child(l)


## a monster he kills before he notices you: it only cares about him, and it's worth nothing
func add_victim(e: Enemy) -> void:
	e.sense_range = 0.0
	e.xp_value = 0
	e.medpack_chance = 0.0
	e.post = home.grow(-6.0)
	_victims.append(e)


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	_provoked = true
	super.take_damage(amount, dir, knockback)


## hearing or seeing you isn't enough while he's busy: only getting hurt is
func alert() -> void:
	if (_phase == "wait" or _phase == "show") and _provoked:
		_turn()


func _turn() -> void:
	if world.state != "play":
		return
	_phase = "turn"
	_phase_t = TURN_TIME
	aggro = true
	never_sleeps = true
	foe = null
	_struct = null
	for e in _victims:  # whatever he left alive notices you too
		if is_instance_valid(e) and not e.dead:
			e.foe = null
			e.sense_range = 190.0
	world.sfx_at("roar", global_position, 0.0, 0.5)
	world.shake_area(5.0)
	world.say(taunt, color)
	world.on_boss_awake(self, display_name)


func _next_victim() -> Enemy:
	var best: Enemy = null
	for e in _victims:
		if is_instance_valid(e) and not e.dead and (best == null
				or e.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = e
	return best


func think(delta: float, to_p: Vector2, d: float) -> void:
	_phase_t -= delta
	match _phase:
		"wait":  # until someone is close enough to watch
			for p in world.alive_players():
				if home.grow(28.0).has_point(p.global_position):
					_phase = "show"
					_phase_t = SHOW_MAX
					for e in _victims:
						if is_instance_valid(e) and not e.dead:
							e.foe = self
							e.alert()
					on_show()
					break
			_look(delta, Vector2.DOWN)
		"show":
			foe = _next_victim()
			if foe == null or _phase_t <= 0.0:
				_turn()
				return
			var to := foe.global_position - global_position
			show_fight(delta, to, to.length())
		"turn":
			_look(delta, to_p)
			if _phase_t <= 0.0:
				_phase = "fight"
		"fight":
			fight(delta, to_p, d)


## the fight with the cell's monsters starts
func on_show() -> void:
	pass


## override: kill `foe`
func show_fight(_delta: float, _to: Vector2, _d: float) -> void:
	pass


## override: kill the players
func fight(_delta: float, _to_p: Vector2, _d: float) -> void:
	pass


## face a direction, walking if he moves
func _look(delta: float, to: Vector2) -> void:
	if to.length() > 0.1:
		_aim = _aim.slerp(to.normalized(), minf(1.0, delta * 8.0)) if _aim.dot(to) > -0.99 * to.length() else to.normalized()
	var a := _aim.angle()
	var row := 2
	if a > PI * 0.25 and a < PI * 0.75:
		row = 0
	elif a < -PI * 0.25 and a > -PI * 0.75:
		row = 1
	if desired.length() > 4.0:
		anim_t += delta * 10.0
	sprite.frame = row * 4 + (int(anim_t) % 4 if desired.length() > 4.0 else 0)
	sprite.flip_h = _aim.x < 0.0


## the hand follows what the sprite shows, so clients need nothing more
func _process(_delta: float) -> void:
	var row := sprite.frame / 4
	var side := -1.0 if sprite.flip_h else 1.0
	var dir := _aim
	if puppet:
		dir = [Vector2.DOWN, Vector2.UP, Vector2(side, 0)][row]
	_hand.position = Vector2(([10.0, 10.0, 6.0][row]) * side, -11.0)
	_hand.rotation = dir.angle() + hand_shake()
	_hand.flip_v = dir.x < 0.0
	_hand.show_behind_parent = row == 1
	_hand.z_index = 0


func hand_shake() -> float:
	return 0.0


## base monsters flip with their movement: he faces what he fights
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not puppet and not dead:
		sprite.flip_h = _aim.x < 0.0


## hurt every living player within `r` and in sight, thrown back at `push`
func blast(at: Vector2, r: float, dmg: float, push: float) -> void:
	for p in world.alive_players():
		var to := p.global_position - at
		if to.length() <= r and world.has_los(at, p.global_position):
			p.hurt(dmg, to.normalized())
			p.knock = to.normalized() * push


func on_death() -> void:
	world.shake_area(10.0)
	for i in 6:
		world.spawn_spark(global_position + Vector2(randf_range(-16, 16), randf_range(-30, 0)))
	for e in _minions:  # his creations go with him
		if is_instance_valid(e) and not e.dead:
			e.take_damage(1e5, Vector2.ZERO, 0.0)
	if puppet or world.state != "play":  # not when the run is already won (every monster dies)
		return
	Game.beat_rival(rival)
	Net.global_say("%s IS BEATEN — NOW A PLAYABLE CHARACTER" % display_name, color)
