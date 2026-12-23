class_name ThrownCleaver
extends Node2D
## The Prisoner's cleaver, thrown in a straight line: it goes through players, hurting each once, then
## lies on the floor until he comes to pick it up (Prisoner, World.cleaver). Client copies are visual only.

const SPEED := 290.0
const DAMAGE := 5.0
const WIDTH := 14.0

var world: World
var from: Node = null
var to := Vector2.ZERO  ## where it lands
var dmg_mult := 1.0
var visual_only := false
var landed := false
var _sprite: Sprite2D
var _hit: Array = []
var _t := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/cleaver.png")
	_sprite.scale = Vector2(1.25, 1.25)
	_sprite.offset = Vector2(0, -8)
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_t += delta
	if landed:
		queue_redraw()
		return
	_sprite.rotation += delta * 18.0
	global_position = global_position.move_toward(to, SPEED * delta)
	if not visual_only:
		for p in world.alive_players():
			if not p in _hit and p.global_position.distance_to(global_position) < WIDTH:
				_hit.append(p)
				p.hurt(DAMAGE * dmg_mult, global_position.direction_to(to))
		var st := world.structure_target(global_position, WIDTH)
		if st and not st in _hit:
			_hit.append(st)
			st.call("take_damage", DAMAGE * dmg_mult, from if is_instance_valid(from) else null)
	if global_position.distance_to(to) < 1.0:
		landed = true
		_sprite.rotation = 0.6
		_sprite.offset = Vector2(0, -3)
		if not visual_only:
			world.sfx_at("clank", global_position, 4.0, -0.2)
			world.shake_area(3.0)


## on the floor: a slow pulse shows where he's going
func _draw() -> void:
	if landed:
		draw_arc(Vector2.ZERO, 14.0 + 2.0 * sin(_t * 6.0), 0.0, TAU, 28, Color(1.0, 0.8, 0.4, 0.7), 1.5)
