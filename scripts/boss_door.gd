class_name BossDoor
extends StaticBody2D
## A shutter across one entrance of a boss room (World._tick_boss_doors). Open, it's two posts on
## either side of the opening; locked, a striped steel shutter that blocks everyone and every shot.
## `size` is in px; the node sits at the opening's centre.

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


func _process(delta: float) -> void:
	var goal := 1.0 if locked else 0.0
	if not is_equal_approx(_k, goal):
		_k = move_toward(_k, goal, delta * 4.0)
		queue_redraw()


func _draw() -> void:
	var h := size / 2.0
	var horizontal := size.x >= size.y
	# posts on both sides of the opening
	var post := Color(0.32, 0.34, 0.38)
	if horizontal:
		draw_rect(Rect2(-h.x - 3.0, -h.y - 10.0, 3.0, size.y + 10.0), post)
		draw_rect(Rect2(h.x, -h.y - 10.0, 3.0, size.y + 10.0), post)
	else:
		draw_rect(Rect2(-h.x, -h.y - 3.0, size.x, 3.0), post)
		draw_rect(Rect2(-h.x, h.y, size.x, 3.0), post)
	if _k <= 0.0:
		return
	# the shutter slides down (a horizontal opening) or across (a vertical one)
	var r: Rect2
	if horizontal:
		var tall := (size.y + 10.0) * _k
		r = Rect2(-h.x, -h.y - 10.0, size.x, tall)
	else:
		r = Rect2(-h.x, -h.y, size.x, size.y * _k)
	draw_rect(r, Color(0.22, 0.23, 0.26))
	var stripe := Color(0.75, 0.55, 0.12) if locked else Color(0.5, 0.4, 0.15)
	# warning bands across the shutter
	if horizontal:
		var x := r.position.x + 2.0
		while x < r.end.x - 2.0:
			draw_rect(Rect2(x, r.position.y + 2.0, minf(4.0, r.end.x - 2.0 - x), maxf(0.0, r.size.y - 4.0)), stripe)
			x += 8.0
	else:
		var y := r.position.y + 2.0
		while y < r.end.y - 2.0:
			draw_rect(Rect2(r.position.x + 2.0, y, maxf(0.0, r.size.x - 4.0), minf(4.0, r.end.y - 2.0 - y)), stripe)
			y += 8.0
	draw_rect(r, Color(0.1, 0.1, 0.12), false, 1.0)
	draw_line(r.position + Vector2(0, 1), Vector2(r.end.x, r.position.y + 1), Color(0.5, 0.52, 0.58), 1.0)
