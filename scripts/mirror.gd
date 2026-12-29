class_name Mirror
extends Creation
## White's mirror (max 2, a new one replaces the oldest; destructible). With two mirrors up, anything
## that walks into one (player or monster) comes out of the other. Three mirrors (side-grade) make a loop.

const ENTER_RADIUS := 9.0
const EXIT_DIST := 16.0

var haste := false  ## upgrade: allies +30% speed and attack speed, monsters -30%, for 5 s
var help := 0.0  ## side-grade: seconds before a small wolf comes out of the last mirror placed (0 = none)
var _help_t := 0.0
var _anim := 0.0


func _init() -> void:
	hp = 4.0


func _ready() -> void:
	super()
	var l := Lamp.new()
	l.reach = 1.6
	l.color = Color(0.55, 0.75, 1.0)
	l.position = Vector2(0, -12)
	add_child(l)


func _process(delta: float) -> void:
	_anim += delta * 3.0
	pose.frame = int(_anim) % 2
	modulate.a = 1.0 if world.other_mirror(self) else 0.55  # dim until paired
	_tint(delta)


func _physics_process(delta: float) -> void:
	if puppet:
		return
	if help > 0.0 and world.owned("mirror", int(get_meta("owner", 0))).back() == self:
		_help_t += delta
		if _help_t >= help:
			_help_t = 0.0
			world.send_help(self)
	var other := world.other_mirror(self)
	if other == null:
		return
	var bodies: Array[CharacterBody2D] = []
	for p in world.alive_players():
		bodies.append(p)
	for e: Enemy in world.enemies:
		if not e.dead and not e.heavy and not e.disguised:
			bodies.append(e)
	for b in bodies:
		if b.global_position.distance_to(global_position) < ENTER_RADIUS and world.can_teleport(b):
			var dir := b.velocity.normalized() if b.velocity.length() > 5.0 else Vector2.DOWN
			var out := world.ray_end(other.global_position, other.global_position + dir * EXIT_DIST) - dir * 2.0
			b.global_position = out
			world.mark_teleported(b)
			if haste:
				if b is Player:
					(b as Player).boost(5.0, 1.3)
				elif b is Enemy:
					(b as Enemy).weaken_for(5.0)
			world.sfx_at("portal", global_position, -2.0)
			world.spawn_spark(global_position + Vector2(0, -12))
			world.spawn_spark(out + Vector2(0, -12))
