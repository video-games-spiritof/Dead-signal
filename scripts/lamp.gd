class_name Lamp
extends Node2D
## A light of the facility (View3D draws it). `reach` is its radius in tiles. Lamps don't cast shadows:
## only the flashlight does, for old GPUs.

var color := Color.WHITE
var energy := 1.0
var reach := 5.0


static func make(c: Color, r: float, e: float = 1.0) -> Lamp:
	var l := Lamp.new()
	l.color = c
	l.reach = r
	l.energy = e
	return l
