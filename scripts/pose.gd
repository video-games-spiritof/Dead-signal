class_name Pose
extends Node2D
## What an actor is showing, drawn by the 3D view (View3D): the frame says which pose (0-3 walking,
## 4 and up its attacks, see Models.POSES), `modulate` its tint. It's also all the network sends.

var frame := 0
var hframes := 1
var vframes := 1
var flip_h := false
var offset := Vector2.ZERO
