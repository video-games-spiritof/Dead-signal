class_name Prop
extends Node2D
## A piece of furniture or decor: what it is and where. View3D builds it (Props3D).

## footprint of the picture it was laid out with (px): the stamped rooms space their props by it
const SIZE := {
	"table": Vector2i(24, 16), "tank": Vector2i(16, 28), "optable": Vector2i(26, 14), "bunk": Vector2i(16, 28),
	"locker": Vector2i(12, 20), "car_stack": Vector2i(32, 30), "tires": Vector2i(18, 14), "rust_drum": Vector2i(12, 16),
	"workbench": Vector2i(24, 14), "console": Vector2i(24, 18), "chair": Vector2i(14, 16), "wheelchair": Vector2i(16, 16),
	"sarcophagus": Vector2i(24, 16), "candles": Vector2i(12, 12), "cryo_pod": Vector2i(16, 26), "counter": Vector2i(16, 14),
	"shelf": Vector2i(16, 22), "pew": Vector2i(16, 12), "pillar": Vector2i(32, 48),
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
