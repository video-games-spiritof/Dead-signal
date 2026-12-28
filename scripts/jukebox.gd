class_name Jukebox
extends Node2D
## The diner's jukebox: it still has power, and plays the same worn record to nobody (tools/gen_jukebox.py).
## Each player hears his own, from where he stands; the music tape covers it.

const HEARD := 230.0  ## px
const LOUD := -7.0  ## dB, right in front of it

var world: World
var _song: AudioStreamPlayer


func _ready() -> void:
	_song = AudioStreamPlayer.new()
	_song.stream = load("res://assets/music/jukebox.ogg")
	(_song.stream as AudioStreamOggVorbis).loop = true
	add_child(_song)
	var l := Flicker.new()
	l.color = Color(1.0, 0.45, 0.35)
	l.energy = 1.0
	l.reach = 4.6
	l.nerves = 0.25
	l.position = Vector2(0, 14)
	add_child(l)


func _process(_delta: float) -> void:
	var p := world.player
	var d := p.global_position.distance_to(global_position) if is_instance_valid(p) else INF
	var on := d < HEARD and not Sfx.tape_playing()
	if on != _song.playing:
		if on:
			_song.play(fmod(Time.get_ticks_msec() * 0.001, _song.stream.get_length()))  # it never stopped
		else:
			_song.stop()
	if on:
		var through := 0.0 if world.has_los(p.global_position, global_position + Vector2(0, 12)) else -9.0
		_song.volume_db = lerpf(_song.volume_db, LOUD - 24.0 * d / HEARD + through, 0.12)
