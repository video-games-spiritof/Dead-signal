extends Node
## Tiny sound manager: a pool of players, distance attenuation toward the player.

const NAMES: Array[String] = [
	"pistol", "red_pistol", "red_reload", "machinegun", "shotgun", "throw", "explosion", "reload", "empty", "hit",
	"groan1", "groan2", "bark", "roar", "spit", "slam", "beep", "online",
	"levelup", "heal", "denied", "step", "ambient",
	"swing", "thud", "place", "snap", "bat", "summon",
	"chainsaw", "neigh", "zip", "clank", "stim", "vacuum", "portal", "ping", "channel",
	"scream", "drag", "laser", "servo", "screech", "splat", "wail", "bow", "rattle", "sniper", "gasp", "tension", "player_hit", "container_open", "cheer", "siren", "thruster", "reel_tick", "reel_stop", "jackpot", "creak", "chain_launch",
	"zombie_growl", "zombie_moan", "dog_growl", "hound_growl", "alien", "alien_boss", "banshee_wail", "banshee_cry", "banshee_net", "bell",
]
const POOL_SIZE := 20
## Long voices: how many of each can be heard at once, so that a horde doesn't cut every other sound.
const VOICES := {"zombie_growl": 3, "zombie_moan": 2, "dog_growl": 2, "hound_growl": 2, "alien": 2, "alien_boss": 2,
	"banshee_wail": 1, "banshee_cry": 2, "banshee_net": 2}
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
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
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
		var s := (_streams[sound] as AudioStreamWAV).duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
		add_child(p)
		_loops[sound] = p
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
	_tension_tween.tween_property(p, "volume_db", (-60.0 if _tape_on else -6.0) if on else -40.0, 2.5 if on else 2.0)
	if not on:
		_tension_tween.tween_callback(func() -> void:
			if not _tension_on:
				set_loop("tension", false))


## The music tape (Game._tick_tape, every frame): `at` is where it starts. Nothing stops it before its bonuses end,
## menus and pause included. It covers the Death's music.
const TAPE_DB := 0.8  ## it leads: the hum of the place stops, and a limiter keeps the whole mix from crackling
var _tape: AudioStreamPlayer
var _tape_id := ""
var _tape_on := false


func play_tape(id: String, at: float) -> void:
	if _tape_on and id == _tape_id:
		return
	if _tape == null:
		_tape = AudioStreamPlayer.new()
		_tape.volume_db = TAPE_DB
		add_child(_tape)
	_tape_on = true
	if id != _tape_id:
		_tape_id = id
		_tape.stream = load("res://assets/music/%s.ogg" % id)
		(_tape.stream as AudioStreamOggVorbis).loop = true  # time spent in menus: the bonuses can outlast it
	_tape.play(at)
	_ambient.volume_db = -60.0
	_mute_tension(true)


## the tape covers whatever else plays music (Jukebox)
func tape_playing() -> bool:
	return _tape_on


func stop_tape() -> void:
	if not _tape_on:
		return
	_tape_on = false
	_tape.stop()
	_ambient.volume_db = -6.0
	_mute_tension(false)


func _mute_tension(on: bool) -> void:
	var p: AudioStreamPlayer = _loops.get("tension")
	if p == null or not _tension_on:
		return
	if _tension_tween:
		_tension_tween.kill()
	_tension_tween = create_tween()
	_tension_tween.tween_property(p, "volume_db", -60.0 if on else -6.0, 1.0)


## the casino tune of a safe being opened (WonMenu): it loops, and fades out at the end
var _casino: AudioStreamPlayer
var _casino_tween: Tween


func casino(on: bool) -> void:
	if _casino == null:
		_casino = AudioStreamPlayer.new()
		_casino.stream = load("res://assets/music/casino.ogg")
		(_casino.stream as AudioStreamOggVorbis).loop = true
		add_child(_casino)
	if _casino_tween:
		_casino_tween.kill()
	_ambient.volume_db = -60.0 if on else -6.0
	if on:
		_casino.volume_db = -4.0
		_casino.play()
	else:
		_casino_tween = create_tween()
		_casino_tween.tween_property(_casino, "volume_db", -50.0, 1.2)
		_casino_tween.tween_callback(_casino.stop)


func ambient(on: bool) -> void:
	if on and not _ambient.playing:
		_ambient.play()
	elif not on:
		_ambient.stop()


func play(sound: String, volume_db: float = 0.0, pitch_var: float = 0.08) -> void:
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return
	if VOICES.has(sound):
		var n := 0
		for o in _pool:
			n += int(o.playing and o.stream == s)
		if n >= int(VOICES[sound]):
			return
	for i in POOL_SIZE:  # a free player if there is one, else the oldest
		if not _pool[_next].playing:
			break
		_next = (_next + 1) % POOL_SIZE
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
