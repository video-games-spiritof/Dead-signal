class_name Cocoon
extends Node2D
## One of the five big silk cocoons along the walls of the Brood Queen's room (RoomLayouts): aliens are trapped in it
## until she tears it open (Queen). Only once: an empty one stays torn.

const HOLDS := 2  ## spitters

var world: World
var torn := false


## every machine: it bursts
func tear() -> void:
	torn = true


## where she stands to tear it, on the side of the middle of the room; where its aliens land, on each side of her
func front() -> Vector2:
	return global_position + _way() * 30.0


func landing(i: int) -> Vector2:
	return global_position + _way() * 22.0 + _way().orthogonal() * (26.0 if i % 2 == 0 else -26.0)


func _way() -> Vector2:
	var to := world.room_rect_px(world.gen.boss_room).get_center() - global_position
	return Vector2(signf(to.x), 0) if absf(to.x) / 21.0 > absf(to.y) / 17.0 else Vector2(0, signf(to.y))
