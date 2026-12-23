extends Node
## Tiny sound manager: a pool of players, distance attenuation toward the player.

const NAMES: Array[String] = [
	"pistol", "machinegun", "shotgun", "throw", "explosion", "reload", "empty", "hit",
	"groan1", "groan2", "bark", "roar", "spit", "slam", "hurt", "beep", "online",
	"levelup", "heal", "denied", "step", "ambient",
	"swing", "thud", "place", "snap", "bat", "summon",
	"chainsaw", "neigh", "zip", "clank", "stim", "vacuum", "portal", "ping", "channel",
	"scream", "drag", "laser", "servo", "screech", "splat", "wail", "bow", "rattle", "sniper", "gasp", "tension",
]
const POOL_SIZE := 20
const HEAR_RANGE := 520.0

var listener := Vector2.ZERO
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _ambient: AudioStreamPlayer
var _loops: Dictionary = {}  ## sound -> AudioStreamPlayer for held sounds (chainsaw)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = _streams.get("ambient")
	_ambient.volume_db = -6.0
	add_child(_ambient)
	_ambient.finished.connect(_ambient.play)


## Start/stop a continuously looping sound (e.g. the chainsaw while the trigger is held).
func set_loop(sound: String, on: bool, volume_db: float = 0.0) -> void:
	var p: AudioStreamPlayer = _loops.get(sound)
	if p == null:
		if not on:
			return
		p = AudioStreamPlayer.new()
		p.stream = _streams.get(sound)
		add_child(p)
		p.finished.connect(func() -> void:
			if p.get_meta("on", false):
				p.play())
		_loops[sound] = p
	p.set_meta("on", on)
	p.volume_db = volume_db
	if on and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()


## The Death is in your area: a gasp, then a slow tense loop fading in; it fades out when it leaves.
var _tension_on := false
var _tension_tween: Tween


func set_tension(on: bool) -> void:
	if on == _tension_on:
		return
	_tension_on = on
	if on:
		play("gasp", 0.0, 0.03)
		set_loop("tension", true, -40.0)
	var p: AudioStreamPlayer = _loops.get("tension")
	if p == null:
		return
	if _tension_tween:
		_tension_tween.kill()
	_tension_tween = create_tween()
	_tension_tween.tween_property(p, "volume_db", -6.0 if on else -40.0, 2.5 if on else 2.0)
	if not on:
		_tension_tween.tween_callback(func() -> void:
			if not _tension_on:
				set_loop("tension", false))


func ambient(on: bool) -> void:
	if on and not _ambient.playing:
		_ambient.play()
	elif not on:
		_ambient.stop()


func play(sound: String, volume_db: float = 0.0, pitch_var: float = 0.08) -> void:
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


## Positional-ish: quieter the further from the listener, silent beyond HEAR_RANGE.
func play_at(sound: String, pos: Vector2, volume_db: float = 0.0, pitch_var: float = 0.1) -> void:
	var d := pos.distance_to(listener)
	if d > HEAR_RANGE:
		return
	play(sound, volume_db - 18.0 * (d / HEAR_RANGE), pitch_var)
