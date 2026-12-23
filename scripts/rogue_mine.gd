class_name RogueMine
extends Enemy
## White's mine, laid for you (WhiteBoss). Step close: it blinks and beeps, then blows up (3, and half
## speed for 2 s). One shot from afar gets rid of it.

const TRIGGER := 24.0
const BLAST := 34.0
const FUSE := 0.55

var _fuse := -1.0


func _init() -> void:
	max_hp = 3.0
	speed = 0.0
	hurt_radius = 7.0
	body_radius = 4.0
	xp_value = 0
	medpack_chance = 0.0
	mech = true
	heavy = true
	frames = 2
	sprite_offset = Vector2(0, -4)


func _texture() -> Texture2D:
	return preload("res://assets/sprites/mine.png")


func _ready() -> void:
	super._ready()
	collision_layer = 0  # you can walk right onto it


func take_damage(amount: float, dir: Vector2, _knockback: float) -> void:
	super.take_damage(amount, dir, 0.0)


func think(delta: float, _to_p: Vector2, _d: float) -> void:
	anim_t += delta * (18.0 if _fuse >= 0.0 else 2.0)
	sprite.frame = int(anim_t) % 2
	if _fuse < 0.0:
		for p in world.alive_players():
			if p.global_position.distance_to(global_position) < TRIGGER:
				_fuse = FUSE
				world.sfx_at("beep", global_position, 0.0, 0.0)
				world.fx_ring(global_position, BLAST, FUSE, Color(1.0, 0.3, 0.2), true)
				break
		return
	_fuse -= delta
	if _fuse > 0.0:
		return
	for p in world.alive_players():
		var to := p.global_position - global_position
		if to.length() <= BLAST and world.has_los(global_position, p.global_position):
			p.hurt(3.0, to.normalized())
			p.slow_down(2.0)
	take_damage(1e5, Vector2.ZERO, 0.0)  # blows up like any machine
