class_name Prop
extends Node2D
## A piece of furniture or decor: what it is and where. View3D builds it (Props3D).

## footprint (px) of the props that the stamped rooms (RoomTemplates) lay out in rows: they're spaced by it
const SIZE := {
	"table": Vector2i(24, 16), "optable": Vector2i(26, 14), "workbench": Vector2i(24, 14), "candles": Vector2i(12, 12),
}

var what := ""
var variant := 0  ## 1 = the broken one (tank); lockers, drawers and desks: Props3D.FINISH; corpses: Props3D.DEAD
var turned := false  ## head to the south (beds)
var face := 0.0  ## degrees it's turned by from facing south (90: east); a body: where its head points
var turn := 0.0  ## the same for what lies about, any angle
var placed := false  ## by hand (RoomLayouts)
var size := Vector2.ZERO  ## its solid part, px
var path: Array[Vector2] = []  ## what runs across the floor: its points, in tiles
var back := 0.0  ## px from its position back to the middle of its solid part


static func make(name: String, at: Vector2) -> Prop:
	var p := Prop.new()
	p.what = name
	p.position = at
	return p
