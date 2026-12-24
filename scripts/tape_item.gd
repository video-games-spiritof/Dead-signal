class_name TapeItem
extends Node2D
## The music tape: one a run, in a random room of a random area (Game.tape_area, World._spawn_tape). Walk over
## it: everyone hears the tape they picked in the options for Game.TAPE_TIME, with the bonuses that go with it.

const GLOW := Color(1.0, 0.35, 0.8)

var world: World
var _light: Lamp


func _ready() -> void:
	_light = Lamp.new()
	_light.reach = 2.4
	_light.color = GLOW
	_light.energy = 1.2
	add_child(_light)


func _process(_delta: float) -> void:
	visible = not Game.tape_found
	if not visible or world.puppet or world.state != "play":
		return
	for p in world.alive_players():
		if p.global_position.distance_to(global_position) < 16.0:
			Game.start_tape()
			world.sfx_at("levelup", global_position, -4.0, 0.0)
			Net.global_say("MUSIC TAPE  ·  +20%% SPEED  ·  %d CREDITS A KILL" % Game.TAPE_CREDITS, GLOW)
			return
