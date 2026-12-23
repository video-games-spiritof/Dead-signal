class_name Hitbox
extends RefCounted
## What a shot or a swing touches: each body is a circle on the floor (Enemy.hurt_radius, PLAYER).

const PLAYER := 6.0
const SHOT := 2.0  ## a shot's own width


## does something flying from a to b touch the circle at `at`?
static func crosses(a: Vector2, b: Vector2, at: Vector2, radius: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, a, b).distance_squared_to(at) < pow(radius + SHOT, 2.0)
