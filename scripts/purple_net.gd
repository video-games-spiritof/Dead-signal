class_name PurpleNet
extends Node2D
## Purple's net: flies in a straight line and catches the first monster it touches (stunned for
## `stun` seconds; bosses shrug most of it off). Walls stop it, and an enemy shot that crosses it
## tears it apart. Upgraded, the caught monster gets `spiders` mechanical spiders on it.
## Client copies are visual only. Thrown by Purple the boss (`hostile`), it catches players
## instead (dazed, and 4 hostile spiders), and the players' shots tear it apart.

var world: World
var owner_player: Player
var dir := Vector2.RIGHT
var speed := 260.0
var reach := 200.0
var stun := 2.0
var spiders := 0
var visual_only := false
var hostile := false
var on_catch: Callable  ## hostile nets: called with the caught player (host)
var _travel := 0.0
var _sprite: Sprite2D


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/net.png")
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_sprite.rotation += delta * 8.0
	var step := dir * speed * delta
	var next := global_position + step
	if not visual_only:
		if not world.has_los(global_position, next):  # into a wall
			_tear()
			return
		var foe_team := 0 if hostile else 1
		for b in world.glow.get_children():  # a shot from the other side tears it apart
			if b is Bullet and (b as Bullet).team == foe_team and (b as Bullet).ground.distance_to(global_position) < 10.0:
				b.queue_free()
				_tear()
				return
		if hostile:
			for p in world.alive_players():
				if p.global_position.distance_to(next) < 10.0:
					_catch_player(p)
					return
			global_position = next
			_travel += step.length()
			if _travel >= reach:
				queue_free()
			return
		for e: Enemy in world.enemies:
			if not e.dead and not e.disguised and e.global_position.distance_to(next) < e.hurt_radius + 6.0:
				_catch(e)
				return
	global_position = next
	_travel += step.length()
	if _travel >= reach:
		queue_free()


func _catch(e: Enemy) -> void:
	e.stun_for(stun)
	world.fx_ring(e.global_position, e.hurt_radius + 6.0, stun, Color(0.9, 0.85, 0.6), true, e)
	world.sfx_at("snap", e.global_position, 0.0, 0.0)
	if spiders > 0:
		world.spawn_spiders(owner_player, e, spiders)
	queue_free()


func _catch_player(p: Player) -> void:
	p.daze(stun)
	world.fx_ring(p.global_position, 14.0, stun, Color(0.9, 0.85, 0.6), true, p)
	world.sfx_at("snap", p.global_position, 0.0, 0.0)
	for i in spiders:
		var e := world.spawn_enemy(world.ray_end(p.global_position,
			p.global_position + Vector2.from_angle(TAU * i / maxf(1.0, spiders)) * 20.0), "mech_spider")
		if e:
			e.alert()
	if on_catch.is_valid():
		on_catch.call(p)
	queue_free()


func _tear() -> void:
	world.spawn_spark(global_position + Vector2(0, -10))
	queue_free()
