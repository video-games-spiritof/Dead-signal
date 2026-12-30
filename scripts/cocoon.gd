class_name Cocoon
extends Node2D
## One of the five big silk cocoons along the walls of the Brood Queen's room (RoomLayouts): aliens are trapped in it
## until she tears it open (Queen). Players can destroy it first (CocoonHull): what's inside dies with it. Either way
## it stays torn.

const SPITTERS := 2
const SPIDERS := 6  ## the mechanical ones of the Banshee's nets

var world: World
var torn := false
var hull: CocoonHull  ## what the shots hit, while it's whole
var shudder := 0.0  ## only for the eye: it was just hit


## every machine: it bursts
func tear() -> void:
	torn = true


## where she stands to tear it, on the side of the middle of the room; where what comes out lands: the spitters on each
## side of her, the spiders all around
func front() -> Vector2:
	return global_position + way() * 30.0


func landing(i: int) -> Vector2:
	return global_position + way() * 22.0 + way().orthogonal() * (26.0 if i % 2 == 0 else -26.0)


func spider_spot(i: int) -> Vector2:
	return global_position + way().rotated(lerpf(-1.25, 1.25, float(i) / (SPIDERS - 1))) * (34.0 + 9.0 * (i % 2))


func way() -> Vector2:
	var to := world.room_rect_px(world.gen.boss_room).get_center() - global_position
	return Vector2(signf(to.x), 0) if absf(to.x) / 21.0 > absf(to.y) / 17.0 else Vector2(0, signf(to.y))
