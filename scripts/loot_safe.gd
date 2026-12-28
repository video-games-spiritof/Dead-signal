class_name LootSafe
extends Node2D
## The safe of the commander's quarters (Bridge), on its feet: searched like a locker (Stashes), it always holds the same
## things (RoomLayouts). View3D shows it open once someone has.

var world: World
var id := 0  ## Stashes.by_id


func is_open() -> bool:
	return world.stashes.searched(id)
