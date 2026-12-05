class_name HordeDirector
extends Node
## The Horde (host only, child of Game).
##   Launch sequence: fills on its own (about 15 min), faster for each computer online.
##     Full = the ship escapes (win).
##   Day: a countdown (90 s the first time, then 75 s).
##   Night: a wave comes out of the far rooms of the Dormitory and marches on the Nexus.
##     Every night is bigger and tougher; every 3rd night brings hell hounds and a boss
##     (meat-bag, Banshee, Prisoner in turn). The night ends when the whole wave is dead.
## State lives in Game.horde, which Net syncs to the clients.

const DAY_TIME := 75.0
const LAUNCH_TIME := 900.0  ## seconds to launch with no computer online
const PER_COMPUTER := 0.35  ## +35% launch speed per computer online
const SPAWN_EVERY := 0.35  ## seconds between two monsters coming in
const MAX_WAVE_ALIVE := 45
const BOSSES: Array[String] = ["boss", "banshee_boss", "prisoner_boss"]

var ended := false
var _queue: Array[String] = []
var _spawn_t := 0.0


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
		return
	if str(h["phase"]) == "day":
		h["t"] = float(h["t"]) - delta
		if float(h["t"]) <= 0.0:
			_start_night(dorm)
	else:
		_tick_night(dorm, delta)


func _start_night(dorm: World) -> void:
	var h := Game.horde
	var n := int(h["wave"]) + 1
	h["wave"] = n
	h["phase"] = "night"
	h["t"] = 0.0
	_queue.clear()
	for i in 4 + 2 * n:  # a little bigger every night
		_queue.append("zombie")
	var third := n % 3 == 0
	if third:  # hounds and a boss every 3rd night
		for i in 2 + int(n / 3.0):
			_queue.append("dog")
	_queue.shuffle()
	if third:
		_queue.append(BOSSES[(int(n / 3.0) - 1) % BOSSES.size()])
	_spawn_t = 0.0
	h["left"] = _queue.size()
	Net.global_say("NIGHT %d — THE HORDE IS COMING" % n, Color(1.0, 0.35, 0.3))
	dorm.sfx("roar", 0.0)
	Net.mark_global_dirty()


func _tick_night(dorm: World, delta: float) -> void:
	var h := Game.horde
	var n := int(h["wave"])
	_spawn_t -= delta
	if not _queue.is_empty() and _spawn_t <= 0.0 and _alive_wave(dorm) < MAX_WAVE_ALIVE:
		_spawn_t = SPAWN_EVERY
		var kind: String = _queue.pop_front()
		var hp_mult := 1.0 + 0.08 * (n - 1)  # a bit tougher every night
		dorm.spawn_wave_enemy(kind, dorm.far_spawn_point(dorm.nexus.global_position), dorm.nexus, hp_mult)
	var left := _queue.size() + _alive_wave(dorm)
	h["left"] = left
	if left == 0:
		_dawn()


func _dawn() -> void:
	var h := Game.horde
	h["phase"] = "day"
	h["t"] = DAY_TIME
	h["left"] = 0
	Net.global_say("DAWN — NIGHT %d SURVIVED" % int(h["wave"]), Color(1.0, 0.85, 0.5))
	Net.mark_global_dirty()


func _alive_wave(w: World) -> int:
	var c := 0
	for e: Enemy in w.enemies:
		if e.wave and not e.dead:
			c += 1
	return c
