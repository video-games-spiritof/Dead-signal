class_name BossDoor
extends StaticBody2D
## A shutter across one entrance of a boss room (World._tick_boss_doors). Open, it's two posts on
## either side of the opening; locked, a striped steel shutter that blocks everyone and every shot.
## `size` is in px; the node sits at the opening's centre.

var world: World
var size := Vector2(48, 16)
var locked := false
var wait_t := 0.0  ## host: how long a teammate has been waiting outside it
var for_ally := false  ## host: held open for a teammate coming in
var _shape: CollisionShape2D
var _k := 0.0  ## 0 open .. 1 shut (animated)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.disabled = true
	add_child(_shape)


func set_locked(on: bool) -> void:
	if on == locked:
		return
	locked = on
	_shape.set_deferred("disabled", not on)
	world.forget_widths()


func _process(delta: float) -> void:
	var goal := 1.0 if locked else 0.0
	if not is_equal_approx(_k, goal):
		_k = move_toward(_k, goal, delta * 4.0)
