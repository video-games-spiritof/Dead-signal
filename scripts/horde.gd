class_name HordeDirector
extends Node
## The Horde (host only, child of Game). Day / night cycle:
##   day   — a countdown: explore, reboot and repair computers.
##   night — a wave marches from the far rooms of the Dormitory on the Nexus. Every night is
##           bigger; every 3rd night brings hell hounds and a boss (meat-bag, Banshee, Prisoner).
##           Computers that were online when the night fell are targets too: in an area with a
##           living player a squad comes for it for real, otherwise it slowly breaks down.
##   dawn  — once the wave is dead: everyone who died comes back, the areas' monsters respawn.
## Meanwhile the launch sequence fills up (faster for each computer online). Full = escape.
## State lives in Game.horde, which Net syncs to the clients.

const FIRST_DAY := 90.0
const DAY_TIME := 75.0
const LAUNCH_TIME := 900.0  ## seconds to launch with no computer online
const PER_COMPUTER := 0.35  ## +35% launch speed per computer online
const NEXUS_HP := 200.0
const SPAWN_EVERY := 0.35
const MAX_WAVE_ALIVE := 45
const DORM_COMPUTER_SHARE := 0.3  ## part of the Dormitory wave that goes for its computer
const BOSSES := ["boss", "banshee_boss", "prisoner_boss"]

var ended := false
var _queue: Array[String] = []
var _spawn_t := 0.0
var _targets: Array[String] = []  ## areas whose computer is a target tonight


static func initial_state() -> Dictionary:
	return {"phase": "day", "t": FIRST_DAY, "wave": 0, "launch": 0.0, "nexus": NEXUS_HP,
		"nexus_max": NEXUS_HP, "left": 0, "terms": {}}


func _process(delta: float) -> void:
	var dorm := Game.areas.get("dormitory") as World
	if ended or not Net.is_host() or dorm == null or dorm.state != "play":
		return
	var h := Game.horde
	h["launch"] = minf(1.0, float(h["launch"]) + delta * (1.0 + PER_COMPUTER * Game.online_count()) / LAUNCH_TIME)
	_sync_computers()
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
	if n % 3 == 0:  # hounds and a boss every 3rd night
		for i in 2 + n / 3:
			_queue.append("dog")
	_queue.shuffle()
	if n % 3 == 0:
		_queue.append(BOSSES[(n / 3 - 1) % BOSSES.size()])
	# computers online now are targets tonight
	_targets.clear()
	for a in Game.terminals_online:
		_targets.append(str(a))
	for a in _targets:
		if a == "dormitory":
			continue
		var w := Game.areas.get(a) as World
		if w and _defended(a):  # someone's there: a real squad comes for the computer
			var t: Terminal = w.terminals[0]
			for i in 2 + n / 2:
				w.spawn_wave_enemy("zombie", w.far_spawn_point(t.global_position), t, _hp_mult(n))
	_spawn_t = 0.0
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
		var objective: Node2D = dorm.nexus
		var term: Terminal = dorm.terminals[0]
		if "dormitory" in _targets and term.state == Terminal.ONLINE and randf() < DORM_COMPUTER_SHARE:
			objective = term
		dorm.spawn_wave_enemy(kind, dorm.far_spawn_point(dorm.nexus.global_position), objective, _hp_mult(n))
	# computers nobody defends break down during the night (the Dormitory one is attacked for real)
	for a in _targets:
		if a == "dormitory" or not Game.terminals_online.has(a) or _defended(a):
			continue
		var w := Game.areas.get(a) as World
		if w:
			(w.terminals[0] as Terminal).take_damage((1.0 + 0.25 * n) * delta)
	var left := _queue.size() + _alive_wave(dorm)
	h["left"] = left
	if left == 0:
		_dawn()


func _dawn() -> void:
	var h := Game.horde
	h["phase"] = "day"
	h["t"] = DAY_TIME
	h["left"] = 0
	_targets.clear()
	Net.revive_dead()
	for w in Game.areas.values():
		(w as World).respawn_fauna()
	Net.global_say("DAWN — NIGHT %d SURVIVED" % int(h["wave"]), Color(1.0, 0.85, 0.5))
	Net.mark_global_dirty()


## monsters get a bit tougher every night
func _hp_mult(n: int) -> float:
	return 1.0 + 0.08 * (n - 1)


func _alive_wave(w: World) -> int:
	var c := 0
	for e: Enemy in w.enemies:
		if e.wave and not e.dead:
			c += 1
	return c


## a living player stands in that area
func _defended(area: String) -> bool:
	var w := Game.areas.get(area) as World
	return w != null and w.is_inside_tree() and not w.alive_players().is_empty()


## computer health for the HUD (all areas)
func _sync_computers() -> void:
	var terms := {}
	for a in Game.areas:
		var w := Game.areas[a] as World
		if w and not w.terminals.is_empty():
			terms[a] = (w.terminals[0] as Terminal).hp
	Game.horde["terms"] = terms
