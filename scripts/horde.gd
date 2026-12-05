class_name HordeDirector
extends Node
## The Horde (host only, child of Game). Runs the launch sequence: it fills on its own
## (about 15 min) and faster for each computer online; full = the ship escapes.
## Day / night waves come in the next step. State lives in Game.horde (synced by Net).

const LAUNCH_TIME := 900.0  ## seconds to launch with no computer online
const PER_COMPUTER := 0.35  ## +35% launch speed per computer online

var ended := false


func _process(delta: float) -> void:
	var dorm := Game.areas.get("dormitory") as World
	if ended or not Net.is_host() or dorm == null or dorm.state != "play" or Game.horde.is_empty():
		return
	var h := Game.horde
	var rate := (1.0 + PER_COMPUTER * Game.online_count()) / LAUNCH_TIME
	h["launch"] = minf(1.0, float(h["launch"]) + rate * delta)
	if float(h["launch"]) >= 1.0:
		ended = true
		dorm._win("LAUNCH SEQUENCE COMPLETE — THE SHIP BREAKS FREE")
