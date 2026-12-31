class_name Extraction
extends Node2D
## The way out: the extraction pod on its landing pad, in the city. Calling it starts a 2 minute countdown that only
## runs while a living player stands in the circle, and wave after wave of the dead comes for them. Then everybody
## still alive climbs aboard, it takes off, and the run is won. From the call on, the dead go for the pod itself
## (Enemy._goes_for_pod): if it's destroyed, nobody leaves and the run is lost. Host-run; friends get net().

enum {IDLE, COUNT, READY, AWAY, LOST}
const TIME := 120.0
const RADIUS := 150.0  ## px, the circle to hold
const RANGE := 36.0
const CALL_TIME := 1.5
const HP := 200.0
const ARMOR := 0.3  ## share of a monster's blow that gets through. At 1, a crowd breaks it in 30 s whatever one player does
const WARN := [0.5, 0.25]  ## said out loud when it has that much left
const WRECK := 3.5  ## s between its end and the run's
const FLIGHT := 5.0  ## s between the hatch closing and the end of the run
const GREEN := Color(0.4, 1.0, 0.7)
const RED := Color(1.0, 0.35, 0.3)
## the waves
const PAUSE := 11.0  ## s between two
const FIRST := 10  ## zombies in the first one, three more in each after it
const SPEED := Vector2(60, 84)  ## px/s of those, a bit more with every wave: walking (82) isn't enough, sprinting is
const FASTER := 3.0
const FASTEST := 104.0
const TEAM := 0.5  ## that much bigger for each teammate
const ALIVE := 46  ## of them at once (14 more for each teammate)

var world: World
var room := 0
var state: int = IDLE
var hp := HP
var dead := false
var wreck_t := 0.0  ## s since it was destroyed
var _warned := 0
var _hit_t := 0.0
var left := TIME
var held := false  ## somebody's in the circle
var _steady := true  ## and never left it empty since the call (Awards)
var progress := 0.0
var wave := 0
var flight := 0.0  ## s since it closed its hatch
var _wave_t := 0.0
var _beep := 0
var _ways: Array = []  ## for each way into the square: the cells they come from
var _light: Lamp


func _ready() -> void:
	_light = Lamp.make(RED, 9.0, 1.1)
	_light.position = Vector2(0, 10)
	add_child(_light)


## everybody left by the subway: the countdown stops too
func _exit_tree() -> void:
	_steady = false


## from the call to the take-off, they're after it
func besieged() -> bool:
	return state in [COUNT, READY] and not dead


## what a monster at `from` walks to: the side of it that faces him
func edge(from: Vector2) -> Vector2:
	return global_position + global_position.direction_to(from) * 24.0


## host
func take_damage(amount: float, _attacker: Node = null) -> void:
	if not besieged() or world.puppet or world.state != "play":
		return
	hp = maxf(0.0, hp - amount * ARMOR)
	if _hit_t <= 0.0:  # a crowd on it: one noise for all of them
		_hit_t = 0.25
		world.spawn_spark(global_position + Vector2(randf_range(-14, 14), randf_range(-22, 6)))
		world.sfx_at("clank", global_position, -3.0, 0.25)
	if hp <= 0.0:
		_destroyed()
	elif _warned < WARN.size() and hp <= HP * float(WARN[_warned]):
		while _warned < WARN.size() and hp <= HP * float(WARN[_warned]):
			_warned += 1
		world.sfx("siren", -4.0, 0.2)
		Net.global_say("THE POD IS AT %d%%  ·  DEFEND IT" % ceili(hp / HP * 100.0), RED)


func _destroyed() -> void:
	dead = true
	state = LOST
	for i in 4:
		world.sfx_at("explosion", global_position, 4.0, 0.2)
		world.emit(["explode", global_position + Vector2.from_angle(TAU * i / 4) * 14.0])
		world._explode_visual(global_position + Vector2.from_angle(TAU * i / 4) * 14.0)
	world.shake_area(10.0)
	Net.global_say("THE POD IS DESTROYED  ·  NOBODY IS LEAVING", RED)
	world.stranded(WRECK)


func in_circle(at: Vector2) -> bool:
	return at.distance_to(global_position) <= RADIUS


## [aboard, still alive], wherever they are
func crew() -> Vector2i:
	var n := Vector2i.ZERO
	for p in world.players:
		if is_instance_valid(p) and not p.dead:
			n += Vector2i(int(p.aboard), 1)
	if Net.online:  # a friend in another area isn't left behind
		n.y = maxi(n.y, Net.living())
	return n


func _process(delta: float) -> void:
	_light.color = GREEN if state in [READY, AWAY] else RED  # as the lamps around the pad (View3D)
	_light.energy = 0.9 + 0.3 * sin(Time.get_ticks_msec() / 250.0)
	_hit_t -= delta
	if state == AWAY:
		flight += delta
	elif state == LOST:
		wreck_t += delta
	elif not world.puppet and world.state == "play":
		_tick(delta)
	var v := world.player
	if is_instance_valid(v) and not v.dead and world.state == "play" and v.global_position.distance_to(global_position) < RANGE:
		match state:
			IDLE:
				world.hud.prompt = "HOLD %s: CALL FOR EXTRACTION" % Game.btn_for("interact")
			READY:
				if not v.aboard:
					world.hud.prompt = "%s CLIMB ABOARD" % Game.btn_for("interact")


func _tick(delta: float) -> void:
	match state:
		IDLE:
			var calling := world.alive_players().any(func(p: Player) -> bool:
				return p.inp.interact and p.global_position.distance_to(global_position) < RANGE)
			progress = maxf(0.0, progress + (delta if calling else -delta) / CALL_TIME)
			if progress >= 1.0:
				_call()
		COUNT:
			held = world.alive_players().any(func(p: Player) -> bool: return in_circle(p.global_position))
			_steady = _steady and held
			if held:
				left = maxf(0.0, left - delta)
				if left < 10.0 and ceili(left) != _beep:
					_beep = ceili(left)
					world.sfx("beep", 0.0, 0.0)
			_tick_waves(delta)
			if left <= 0.0:
				state = READY
				if _steady:
					Net.award_all("hold")
				world.sfx("online", 2.0, 0.0)
				Net.global_say("THE POD IS READY  ·  CLIMB ABOARD", GREEN)
		READY:
			_tick_waves(delta)
			for p in world.alive_players():
				if not p.aboard and p.inp.interact and p.global_position.distance_to(global_position) < RANGE:
					p.board(global_position)
					world.sfx_at("clank", global_position, 0.0, 0.1)
			var c := crew()
			if c.y > 0 and c.x >= c.y:
				state = AWAY
				world.sfx("thruster", 3.0, 0.0)
				world.shake_area(6.0)
				world.extracted(FLIGHT)


func _call() -> void:
	state = COUNT
	held = true
	_wave_t = 4.0
	world.sfx("siren", 0.0, 0.0)
	world.shake_area(3.0)
	Net.global_say("EXTRACTION CALLED  ·  HOLD THE CIRCLE FOR 2 MINUTES", RED)
	_find_ways()
	for e: Enemy in world.enemies.duplicate():  # those left far behind make room for the waves
		var at := e.global_position
		if not e.aggro and at.distance_to(global_position) > 600.0 \
				and world.alive_players().all(func(p: Player) -> bool: return p.global_position.distance_to(at) > 350.0):
			world.dismiss(e)


# ------------------------------------------------------------------ the waves
## the street cells a few steps outside the square, on each side one can come from
func _find_ways() -> void:
	var r := world.gen.rooms[room]
	world.gen._bfs(Vector2i((global_position / World.TILE).floor()) + Vector2i(0, 2))
	var sides := {}
	for y in MapGen.H:
		for x in MapGen.W:
			var c := Vector2i(x, y)
			var d := world.gen.dist[world.gen.idx(x, y)]
			if d >= 21 and d <= 33 and not r.has_point(c) and world.is_street(c) and world.is_open(c):
				var side := "w" if x < r.position.x else ("s" if y >= r.end.y else "n")
				if not sides.has(side):
					sides[side] = []
				sides[side].append(c)
	_ways = sides.values()


func _tick_waves(delta: float) -> void:
	_wave_t -= delta
	if _wave_t > 0.0 or _ways.is_empty():
		return
	_wave_t = PAUSE
	wave += 1
	var team := maxi(1, world.alive_players().size()) - 1
	var big := 1.0 + TEAM * team
	var kinds: Array[String] = []
	for k in roundi((FIRST + 3 * mini(wave - 1, 9)) * big):
		kinds.append("zombie")
	for k in roundi((2 + wave * 2 / 3) * big):
		kinds.append("dog")
	for k in roundi((wave / 3) * big):
		kinds.append("mutant")
	kinds.shuffle()
	var here := world.enemies.filter(func(e: Enemy) -> bool: return e.aggro or e.global_position.distance_to(global_position) < 600.0)
	var room_left := ALIVE + 14 * team - here.size() - world._horde.size()
	var ways := _ways.duplicate()
	ways.shuffle()
	ways = ways.slice(0, mini(ways.size(), 1 + wave))  # one way more for each wave
	for i in mini(kinds.size(), room_left):
		var from: Array = ways[i % ways.size()]
		for again in 12:
			var c: Vector2i = from[randi() % from.size()]
			if world.alive_players().all(func(p: Player) -> bool: return p.global_position.distance_to(world.cell_center(c)) > 200.0):
				world._horde.append([c, kinds[i], minf(FASTEST, randf_range(SPEED.x, SPEED.y) + FASTER * wave)])
				break
	world.sfx("roar", -2.0, 0.2)
	world.sfx("zombie_moan", 0.0, 0.1)
	if state == COUNT:
		world.say("WAVE %d" % wave, Color(1.0, 0.5, 0.35))


# ------------------------------------------------------------------ friends
func net() -> Array:
	return [state, left, held, progress, wave, hp]


func net_set(d: Array) -> void:
	state = int(d[0])
	if absf(float(d[1]) - left) > 0.3 or state != COUNT:
		left = float(d[1])
	held = bool(d[2])
	progress = float(d[3])
	wave = int(d[4])
	hp = float(d[5])
	dead = state == LOST
