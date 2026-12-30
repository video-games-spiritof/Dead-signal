class_name Player
extends CharacterBody2D
## Twin-stick hero. Left stick moves, right stick (or mouse) aims, RT uses the current tool.
## Stats and tools come from the chosen character (Game.CHARACTERS):
##   red   ENGINEER  pistol (upgrade: sniper rifle), shotgun, grapple, grenade · X reload
##   green BRUISER   chainsaw, stim, shock burst, aspiration
##   white OCCULTIST bat shrine, snare trap, fountain, mirror
## Every tool has its own cooldown.
## Multiplayer: the host simulates every player from their PlayerInput (`inp`); on a client
## every player is a `puppet` driven by net_state() snapshots.

const AUTO_RANGE := 230.0  ## px: auto-aim looks no further
const AUTO_NEAR := 20.0  ## px: nor further than this from the line he points along (the red one)
const BEAM := 25.0  ## degrees on each side: what his flashlight lights
const BEAM_FROM := 12.0  ## px ahead of him: where the light starts
const PULL_TIMEOUT := 0.9
const GRENADE_TAP := 0.2  ## shorter press = quick throw; hold longer to aim the landing spot
const GRENADE_MAX_RANGE := 220.0
const SPRINT_MULT := 1.5  ## holding Sprint (Shift / L3)
const SNIPER_MAX_RANGE := 320.0  ## how far the sniper crosshair goes
const AIMED_BONUS := 1.5  ## sniper: damage multiplier of a shot aimed with the crosshair

var world: World
var peer_id := 1  ## network id of the person controlling this player (1 = host / solo)
var inp := PlayerInput.new()
var puppet := false
var char_id := "red"
var max_hp := 10
var hp := 10.0
var speed := 82.0
var dead := false
var aim := Vector2.DOWN
var look := Vector2.DOWN  ## where he points by hand, and his flashlight with him: auto-aim may turn his weapon a little away from it
var weapon := 0
var ammo: Array[int] = []  ## in the magazine, for the tools that have one
var stock: Array[int] = []  ## uses left in each tool, on top of its magazine (not counted for the first)
var tool_cd: Array[float] = []
var tool_cd_total: Array[float] = []
var reloading := 0.0
var reload_total := 1.0
var iframes := 0.0
var hurt_flash := 0.0
var stim_t := 0.0  ## bruiser stim: x2 speed, regen
var armor := 0.0  ## what's left of a shield from the drug dispenser (Game.SHIELD_HP), used up after `shield`
var shield := 0.0  ## absorbs damage before health (upgraded stim / fountain), never above 25% max hp
var boost_t := 0.0  ## upgraded grapple / mirror: speed and attack speed x boost_mult
var boost_mult := 1.0
var energy_t := 0.0  ## energizing medkit: ENERGY speed and attack speed while > 0
var over_t := 0.0  ## overcharge cell: Game.OVERCHARGE more damage while > 0
var creatine_t := 0.0  ## creatine medkit: CREATINE damage more per attack while > 0
var medic_at := -100.0  ## when a medic turret last healed him (Game.run_time)
var mixes: Array = []  ## for each tool, the special uses loaded in it, the first to go first: [[letters of Game.MIXES, how many]]
var pulling := false  ## being reeled in by the grapple
var building := false  ## occultist channelling a build
var build_progress := 0.0
var knock := Vector2.ZERO

## Gold
const GADGET := 10  ## use_ammo(GADGET + n) loads the nth of Game.GADGETS
const CHAIN_REACH := 260.0  ## a chain longer than that snaps
const CHAIN_TICK := 0.25
const DOSE_TIME := 10.0  ## what a special medkit gives lasts that long
const ENERGY := 1.2
const CREATINE := 8.0
const PROTECTION := 10.0
const NET_EVERY := 4.0  ## Diamond neurons: a drone's net
var gadgets: Dictionary = {}  ## what Gold made for him: kind -> {"n": what's left, "most", "mix": special bullets, like `mixes`, "neurons"}
var craft_i := 0  ## which gadget his forge is set on
var chain_head = null  ## Vector2 while it flies
var chain_ends: Array = []  ## for the view: [where, on a monster] for each link
var chain_bonus := 0.0  ## on whoever is chained: damage bonus so far
var _chain_dir := Vector2.ZERO
var _chain_far := 0.0
var _links: Array = []  ## the monsters and allies it holds, in order
var _link_lost := 0.0
var _chain_held := false
var _chain_t := 0.0
var _drone_cd := 0.0
var _net_cd := 0.0

var _data: Dictionary
var _tools: Array[Dictionary] = []  ## this player's tools with their upgrades applied
var _tools_ver := -1
var _relics_ver := -1
var revive_progress := 0.0  ## multiplayer: a teammate is holding Interact next to my downed body
var _revive_ring: Ring
var daze_t := 0.0  ## screamer: can't move or use tools
var _venom_t := 0.0  ## a syringe's venom: time left
var _venom := 0.0  ## and what it takes a second
var slowed_t := 0.0  ## sedative darts, grain, frost: slowed while > 0
var slowed_mult := 0.5  ## speed multiplier while slowed (the strongest slow wins)
var _dot_next: Dictionary = {}  ## hazard kind -> msec of its next damage tick (Player.dot)
var _calm_t := 0.0  ## seconds since last hurt (Bridge relic: the shield comes back after a while)
var _last_attack := 0
var _regen_t := 0.0
var _dash_t := 0.0
var _dash_vel := Vector2.ZERO
var _new_blood := 0  ## health back when this dash ends
var _ground: Enemy  ## Grinder: who the chainsaw is on
var _grind_mult := 1.0
var _hook: GrappleHook
var _pull_t := 0.0
var _build_tool := -1
var _build_pos := Vector2.ZERO
var _build_ring: Ring
var _build_hum := 0.0
var _g_hold := 0.0
var _g_reticle: Ring
var _g_cross: Crosshair  ## sniper: red crosshair while fire is held
var _saw_t := 0.0  ## > 0 while the chainsaw is running
## Purple
var aboard := false  ## in the extraction pod or the metro: nothing reaches him any more
var invisible := false  ## vanish: monsters can't see him until he moves or gets hurt
var body_no := 1  ## which of his bodies he's in (I = the original, II / III = clones)
var chan := 0.0  ## 0..1: saber charge or vanish channel, drawn as a ring
var _saber_hold := -1.0  ## seconds the saber has been held (-1: not charging)
var pierce_stance := false  ## the Death's scythe: goes through Purple's defensive stance
# Purple's Vision: hold its button 3 s to record up to 10 s of play, tap to stop; tap again to
# replay it (Purple's own body, from where he stands, twice as fast). Recording again erases it.
var _vision_state := "idle"  # idle | recording | replay
var _vision_hold := 0.0
var _vision_armed := false  ## this hold already started a recording
var _vision_frames: Array[Dictionary] = []  ## recorded inputs, one per frame
var _vision_rel: Array[Vector2] = []  ## where the body was each frame, from the recording's start
var _vision_origin := Vector2.ZERO
var _vision_rec_t := 0.0
var _vision_i := 0
var _vision_replay_from := Vector2.ZERO
const SABER_TAP := 0.2  ## held shorter than this: a tap (no charge ring)
const STANCE_TIME := 2.0  ## Purple's defensive stance: the first 2 s of a saber charge
var _saber_pending := false  ## a charged dash is on: slash when it ends
var _vanish_t := -1.0  ## seconds into the vanish channel (-1: not channelling)
var _switch_cd := 0.0
# Purple's side-grades
const MULT := 3.0  ## ambush: the slash that follows
const PARRY_RANGE := 260.0
const DREAD_RADIUS := 110.0
const FUSE_BLAST := 40.0
const WOUND_SHARE := 0.5  ## of what a clone loses, the original loses that much
const CHEER_NOISE := 160.0  ## px
const MORALE_RANGE := 120.0  ## a boss this close hears you: an achievement
const WAVE_DMG := 8.0  ## Parry's and Crossing's shockwaves
var _riposte := false  ## Parry: a hit was sent back, the next slash that lands sends a shockwave
var _parry_cd := 0.0
var _dash_from := Vector2.ZERO  ## Illusion: where this dash started
var _ambush := false  ## Ambush: this dash started unseen
var _cross_cd := 0.0
var _clone_held := false
var _chan_ring: Ring
var _saw_phase := 0.0
var saw_angle := 0.0  ## chainsaw: where the blade is in its sweep, around the aim
const CHEER_TIME := 1.1
var cheer_t := 0.0  ## > 0: his fist is up in the air
var _fighting := 0  ## host: the boss that has already taken some of my health...
var _fight_from := 0.0  ## ...and since when (Game.run_time)
var muzzle_t := 0.0  ## > 0: the muzzle flash shows
var rope_to = null  ## clients: where the grapple's head is (or null)
var _last_move := Vector2.ZERO
var _net_pos := Vector2.ZERO
var _net_move := Vector2.ZERO
var _net_build_pos := Vector2.ZERO
var _has_net := false
var _auto: Enemy = null  ## who auto-aim is on
var _auto_t := 0.0
var _step_t := 0.0


func _ready() -> void:
	puppet = world.puppet
	_data = Game.char_data_for(char_id)
	_sync_relics()
	hp = float(max_hp)

	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0 if puppet else 2
	collision_mask = 0 if puppet else 1 | 4 | World.LAYER_LOW
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)

	for i in Game.tools_for(char_id).size():
		ammo.append(int(tool(i).get("mag", 0)))
		stock.append(int(tool(i).get("start", 0)))
		mixes.append([])
		tool_cd.append(0.0)
		tool_cd_total.append(1.0)
	select_weapon(0)


## carried between areas by the subway (each area has its own Player node)
func export_state() -> Dictionary:
	_purple_clear()  # Purple's clones don't ride the subway: whichever body rides is the original now
	body_no = 1
	invisible = false
	_rage(1.0)  # the stim stays behind
	_drop_chain()
	return {"gadgets": gadgets.duplicate(true), "armor": armor, "over": over_t, "hp": hp, "mhp": max_hp, "ammo": ammo.duplicate(), "stock": stock.duplicate(), "mixes": mixes.duplicate(true), "weapon": weapon}


func import_state(s: Dictionary) -> void:
	hp = float(s.get("hp", hp))
	if hp > 0.0:  # max health changed on the way (a relic, a deal): same rule as _sync_relics
		hp = minf(hp + maxf(0.0, max_hp - float(s.get("mhp", max_hp))), max_hp)
	armor = float(s.get("armor", 0.0))
	_overcharge(float(s.get("over", 0.0)))
	gadgets = (s.get("gadgets", {}) as Dictionary).duplicate(true)
	var a: Array = s.get("ammo", [])
	for i in mini(a.size(), ammo.size()):
		ammo[i] = int(a[i])
	var left: Array = s.get("stock", [])
	for i in mini(left.size(), stock.size()):
		stock[i] = int(left[i])
	var special: Array = s.get("mixes", [])
	for i in mini(special.size(), mixes.size()):
		mixes[i] = (special[i] as Array).duplicate(true)
	reloading = 0.0
	_end_pull()
	_cancel_build()
	_dash_t = 0.0
	knock = Vector2.ZERO
	select_weapon(int(s.get("weapon", 0)))


# ------------------------------------------------------------------ tools
func current() -> Dictionary:
	return tool(weapon)


## tool stats, upgrade included
func tool(i: int) -> Dictionary:
	if _tools_ver != Game.upgrades_version:
		_tools_ver = Game.upgrades_version
		_tools.clear()
		var dmg_mult := Balance.char_stat(char_id, "dmg") / 100.0  # stats menu
		for k in Game.tools_for(char_id).size():
			var t := Game.upgraded_tool(peer_id, char_id, k)
			if t.has("dmg"):
				t["dmg"] = float(t["dmg"]) * dmg_mult
			_tools.append(t)
	return _tools[i]


## uses left in a tool, magazine included (the first of each character never runs out)
func uses_left(i: int = weapon) -> int:
	if tool(i).has("credits"):
		return funds() / int(tool(i)["credits"])
	return 999 if i == 0 else stock[i] + (ammo[i] if tool(i).has("mag") else 0)


func stock_max(i: int = weapon) -> int:
	return 3 * int(tool(i).get("load", 0))


## uses the ammo carried (plain, or one of the special kinds) would add to a tool, in one go
func loads(i: int = weapon, kind: String = "ammo") -> int:
	if i == 0:
		return 0
	var w := tool(i)
	if not w.has("cost") or (":" in kind and not takes_mix(i)):
		return 0
	return maxi(0, mini(mini(int(w["load"]), stock_max(i) - stock[i]), Game.item_count(peer_id, kind) / int(w["cost"])))


## special ammo only does something in what attacks
func takes_mix(i: int) -> bool:
	var w := tool(i)
	return str(w["kind"]) in ["gun", "grenade", "hook", "burst", "vacuum"] or str(w.get("what", "")) in ["mine", "turret"]


## the ammo to load the tool in hand with, when nobody says which: plain first
func ammo_for() -> String:
	if loads(weapon) == 0:
		for kind: String in Game.specials(peer_id, "ammo"):
			if loads(weapon, kind) > 0:
				return kind
	return "ammo"


## `n` uses of a tool: the special ammo in it goes first. Returns what it was
func _use_mix(i: int = weapon, n: int = 1) -> String:
	return pour(mixes[i], n)


static func pour(from: Array, n: int) -> String:
	if from.is_empty():
		return ""
	var mix: String = from[0][0]
	while n > 0 and not from.is_empty():
		var k := mini(n, int(from[0][1]))
		n -= k
		from[0][1] = int(from[0][1]) - k
		if int(from[0][1]) <= 0:
			from.pop_front()
	return mix


static func fill_up(to: Array, mix: String, n: int) -> void:
	if mix == "":
		return
	if not to.is_empty() and to[-1][0] == mix:
		to[-1][1] = int(to[-1][1]) + n
	else:
		to.append([mix, n])


## what an attack of his does on top (null = nothing); `parts`: shared between that many hits
func new_strike(mix: String = "", parts: float = 1.0) -> Strike:
	if mix == "" and creatine_t <= 0.0:
		return null
	var k := Strike.new()
	k.world = world
	k.mix = mix
	k.bonus = CREATINE / parts if creatine_t > 0.0 else 0.0
	return k


## one use of a tool without a magazine
func _spend(i: int = weapon) -> void:
	if i > 0:
		mark("tools")
		stock[i] = maxi(0, stock[i] - 1)


## nothing left in it: says so. (Held down, it doesn't say it again at every frame.)
func _dry(i: int = weapon) -> bool:
	if uses_left(i) > 0:
		return false
	if tool_cd[i] <= 0.0:
		tool_cd[i] = 0.8
		tool_cd_total[i] = 0.8
		_sfx("empty", 0.0, 0.0)
		world.say_to(self, ("%s: NOT ENOUGH CREDITS" if tool(i).has("credits") else "%s: OUT OF AMMO") % str(tool(i)["name"]), Color(1.0, 0.5, 0.4))
	return true


func has_up(i: int) -> bool:
	return Game.has_upgrade(peer_id, i)


## host: an upgrade was just picked for tool i
func on_upgrade(i: int) -> void:
	var w := tool(i)
	if w.has("mag"):
		ammo[i] = int(w["mag"])
		if i == weapon:
			reloading = 0.0
	world.say_to(self, "UPGRADED: %s" % str(w["name"]), Color(1.0, 0.85, 0.4))
	_sfx("levelup", 0.0, 0.0)


## max health and speed with the team's relic bonuses and this player's deals (re-read when they change)
func _sync_relics() -> void:
	if _relics_ver == Game.relics_version:
		return
	var first := _relics_ver < 0
	_relics_ver = Game.relics_version
	var old_max := max_hp
	max_hp = int(round(Balance.char_stat(char_id, "hp") * Game.relic_mult("hp") * Game.deal_mult(peer_id, "hp"))) + Game.learned(peer_id, "vitality")
	if Game.deal_flag(peer_id, "one_hp"):
		max_hp = 1  # Undying Fool's malus
	speed = Balance.char_stat(char_id, "speed") * Game.relic_mult("speed") * Game.deal_mult(peer_id, "speed")
	if first or puppet or dead:
		return
	if max_hp > old_max:
		hp += max_hp - old_max  # the extra health comes filled
	hp = minf(hp, max_hp)
	shield = minf(shield, max_hp * 0.25)


## screamer's shriek: frozen in place for `t` seconds
func daze(t: float) -> void:
	if dead:
		return
	daze_t = maxf(daze_t, t)
	_cancel_build()


## slowed for `t` seconds, moving at `mult` of normal speed (sedative dart: half speed)
func slow_down(t: float, mult: float = 0.5) -> void:
	if slowed_t <= 0.0 or mult < slowed_mult:
		slowed_mult = mult
	slowed_t = maxf(slowed_t, t)


## a syringe has just taken `dps`: it takes as much again every second, until World.VENOM_TIME is up. Another one starts
## it over, they don't add up
func poison(dps: float) -> void:
	_venom = maxf(dps, _venom if _venom_t > 0.0 else 0.0)
	_venom_t = World.VENOM_TIME
	world.fx_ring(global_position, 11.0, World.VENOM_TIME, Color(0.35, 1.0, 0.55, 0.7), true, self)


func _tick_venom(delta: float) -> void:
	if _venom_t <= 0.0:
		return
	var was := ceilf(_venom_t)
	_venom_t = maxf(0.0, _venom_t - delta) if not dead else 0.0
	if ceilf(_venom_t) < was and _venom_t > 0.0:
		if drain(_venom) > 0.0:
			_sfx("player_hit", -8.0)


## standing in a hostile patch (Lich frost, the Banshee's rot): slowed while inside, and hurt
## for `dps` once a second per kind of patch, however many of them overlap
func dot(kind: String, dps: float, speed_mult: float) -> void:
	if dead:
		return
	slow_down(0.3, speed_mult)
	var now := Time.get_ticks_msec()
	if now >= int(_dot_next.get(kind, 0)):
		_dot_next[kind] = now + 1000
		hurt(dps, Vector2.ZERO)


## what the shields let through
func _soak(amount: float) -> float:
	var a := minf(shield, amount)
	shield -= a
	var b := minf(armor, amount - a)
	armor -= b
	return amount - a - b


## host: health was taken, by whatever it was (Awards)
func lost_health() -> void:
	mark("hurt")
	var boss := world.active_boss
	if boss and is_instance_valid(boss) and _fighting != boss.get_instance_id():  # its first blow
		_fighting = boss.get_instance_id()
		_fight_from = Game.run_time


## something some achievements forbid
func mark(what: String) -> void:
	var mine: Dictionary = Game.marks.get(peer_id, {})
	mine[what] = true
	Game.marks[peer_id] = mine


## life drained by a skeleton mage: no knockback and no invincibility frames (a steady leak);
## a shield soaks it first. Returns the health actually taken.
func drain(amount: float) -> float:
	if dead or world.state != "play" or _in_stance():
		return 0.0
	amount *= world.hostile_mult  # the draining monster's stats-menu damage multiplier
	amount *= Game.deal_mult(peer_id, "taken")
	amount = _soak(amount)
	var taken := minf(hp, amount)
	if taken <= 0.0:
		return 0.0
	hp -= taken
	lost_health()
	hurt_flash = maxf(hurt_flash, 0.12)
	_calm_t = 0.0
	if body_no > 1:
		wound_original(taken)
		if dead:
			return taken
	if hp <= 0.0:
		hp = 0.0
		if char_id == "purple" and _purple_survive():
			return taken
		_die()
	return taken


## Asylum relic: health slowly comes back (bonus = HP per second)
func _tick_regen(delta: float) -> void:
	var rate := Game.relic_mult("regen") - 1.0
	if rate > 0.0 and hp < max_hp:
		hp = minf(float(max_hp), hp + rate * delta * heal_mult())


## Bridge relic: a shield of `bonus` x max health that refills after SHIELD_REGEN s without getting hurt
const SHIELD_REGEN := 8.0


func _tick_deflector(delta: float) -> void:
	var frac := Game.relic_mult("shield") - 1.0
	if frac <= 0.0:
		return
	_calm_t += delta
	if _calm_t >= SHIELD_REGEN and shield < max_hp * frac - 0.01:
		add_shield(frac)
		_sfx("heal", -8.0, 0.0)


func add_shield(fraction: float) -> void:
	shield = maxf(shield, max_hp * fraction)  # refills, never stacks


func boost(seconds: float, mult: float) -> void:
	if boost_t <= 0.0 or mult >= boost_mult:
		boost_mult = mult
	boost_t = maxf(boost_t, seconds)


## attack speed: boosts, the Junkyard relic, the music tape (the stim only doubles speed)
func _atk_mult() -> float:
	return float(Game.rage.get(peer_id, 1.0)) * (boost_mult if boost_t > 0.0 else 1.0) * Game.relic_mult("atk") * Game.deal_mult(peer_id, "atk") * Game.tape_boost() \
		* Balance.char_stat(char_id, "atk") / 100.0 * (ENERGY if energy_t > 0.0 else 1.0)  # stats menu, medkit


## the person at this machine controls this player
func is_local() -> bool:
	return peer_id == Net.my_id


func uses_ammo() -> bool:
	return current().has("mag")


## White's wolves alive (leader and pups); on a client, from the host's snapshot
var _net_wolves := 0
var _net: Dictionary = {}  ## client: the last known state, and its keys in the order they are sent
var _net_keys: Array = []


func wolf_count() -> int:
	if puppet:
		return _net_wolves
	var n := 0
	for wf in world.structure_list("wolf"):
		if (wf as Wolf).owner_player == self and not (wf as Wolf).dead:
			n += 1
	return n


## where the mouse points, on the floor plan: at chest height, or on the floor for what's aimed at a spot
func mouse_spot() -> Vector2:
	if not world.is_displayed() or world.view == null:
		return global_position + aim * 50.0
	var spot: bool = str(current()["kind"]) == "grenade" or current().get("sniper", false)
	return world.view.mouse_at(0.0 if spot else 0.9)


## is he holding the katana flat over his head? (Purple's defensive stance, as everyone sees it)
func stance_shown() -> bool:
	var held := _saber_hold if not puppet else chan * float(current().get("charge_max", 3.0))
	return char_id == "purple" and str(current()["kind"]) == "saber" and held >= SABER_TAP and held < STANCE_TIME \
		and not dead and (not puppet or chan > 0.0)


## 0 = just used, 1 = ready (for the HUD)
func readiness() -> float:
	return 1.0 - tool_cd[weapon] / maxf(tool_cd_total[weapon], 0.01)


func select_weapon(i: int) -> void:
	_cancel_build()
	_cancel_grenade()
	_saber_hold = -1.0
	_vanish_t = -1.0
	chan = 0.0
	weapon = clampi(i, 0, Game.level - 1)
	reloading = 0.0
	if not current().get("utility", false):
		_last_attack = weapon
	tool_cd[weapon] = maxf(tool_cd[weapon], 0.12)


func _cycle(dir: int) -> void:
	if Game.level <= 1:
		return
	select_weapon(wrapi(weapon + dir, 0, Game.level))
	_sfx("empty", -6.0, 0.0)


func start_reload() -> void:
	var w := current()
	if not w.has("mag") or reloading > 0.0 or ammo[weapon] >= int(w["mag"]) or (weapon > 0 and stock[weapon] <= 0):
		return
	reload_total = float(w["reload"]) / Game.tape_boost()
	reloading = reload_total
	_sfx("red_reload", -1.0, 0.0)


func muzzle_ground() -> Vector2:
	return global_position + aim * 12.0


func _set_cd(seconds: float) -> void:
	seconds *= Game.deal_mult(peer_id, "cd")
	tool_cd[weapon] = seconds
	tool_cd_total[weapon] = seconds


## one-shot buttons (local presses, or received from a remote player)
func _handle_presses() -> void:
	for a in inp.take_presses():
		if dead or world.state != "play":
			continue
		match a:
			"next_weapon":
				_cycle(1)
			"prev_weapon":
				_cycle(-1)
			"reload":
				_use_ability()
			"heal":
				use_medkit()
			"stasis":
				use_stasis()
			"cheer":
				if cheer_t <= 0.0:
					cheer_t = CHEER_TIME
					_sfx("cheer", 0.0, 0.04)
					world.make_noise(global_position, CHEER_NOISE)
					if world.enemies.any(func(e: Enemy) -> bool:
							return e.is_boss and not e.dead and e.global_position.distance_to(global_position) < MORALE_RANGE):
						Net.award(peer_id, "morale")
			"tool_1", "tool_2", "tool_3", "tool_4":  # straight to a tool (1-4), if it's unlocked
				var i := int(a.right(1)) - 1
				if i == 3 and char_id == "purple":
					continue  # Purple's 4 key is the Vision button (_vision_input)
				if i < Game.level and i != weapon:
					select_weapon(i)
					_sfx("empty", -6.0, 0.0)


## Reload button: a tool with nothing left is loaded from the inventory; else the gunner reloads early
func _use_ability() -> void:
	if str(current()["kind"]) == "craft":
		if current()["what"] == "gadget":  # the other one
			_cancel_build()
			craft_i = wrapi(craft_i + 1, 0, Game.GADGETS.size())
			_sfx("beep", -8.0, 0.2)
		return
	if weapon > 0 and stock[weapon] <= 0 and (uses_left() == 0 or loads(weapon, ammo_for()) > 0):
		use_ammo(weapon, ammo_for())
	elif str(_data["ability"]) == "reload":
		start_reload()


# ------------------------------------------------------------------ frame
## revive progress ring over a downed body (every machine)
func _process(_delta: float) -> void:
	if char_id == "gold" and is_local() and not dead and not building and world.state == "play" and world.hud.prompt == "" and str(current().get("what", "")) == "gadget":
		var ally := _ally_ahead()
		world.hud.prompt = "FOR %s  ·  %s %s INSTEAD" % ["YOURSELF" if ally == null else Net.name_of(ally.peer_id).to_upper(),
			Game.btn_for("reload"), str(Game.GADGETS.values()[1 - craft_i]["name"]).get_slice(" ", 0)]
	if char_id == "purple":
		_purple_visuals()
	if dead and revive_progress > 0.0:
		if not is_instance_valid(_revive_ring):
			_revive_ring = Ring.new()
			_revive_ring.radius = 12.0
			_revive_ring.color = Color(0.5, 1.0, 0.6)
			_revive_ring.manual = true
			world.glow.add_child(_revive_ring)
		_revive_ring.hover(global_position, 26.0)
		_revive_ring.progress = revive_progress
	elif is_instance_valid(_revive_ring):
		_revive_ring.queue_free()
		_revive_ring = null


func _physics_process(delta: float) -> void:
	if aboard:
		return
	world.attacker = 0 if puppet else peer_id  # whatever this step hits, spawns or makes heard is mine
	if _vision_state == "replay" and not puppet and not dead:
		var before := global_position
		_step(delta * float(tool(3).get("replay_speed", 2.0)), delta)
		_vision_follow(before)
	else:
		_step(delta, delta)
	world.attacker = 0
	world.strike = null
	if _vision_state == "recording" and _vision_rel.size() < _vision_frames.size():
		var rel := global_position - _vision_origin
		if not _vision_rel.is_empty() and rel.distance_to(_vision_rel[-1]) > 60.0:
			# switched bodies (or teleported): the path carries on from the new body
			_vision_origin += rel - _vision_rel[-1]
			rel = _vision_rel[-1]
		_vision_rel.append(rel)


## one frame of play; `delta` runs fast during a Vision replay, `real` is the frame's own time
func _step(delta: float, real: float) -> void:
	_sync_relics()
	if puppet:
		_puppet_tick(delta)
		return
	if dead:
		return
	if is_local():
		inp.read_local(self)
	_vision_input(real)
	_handle_presses()
	iframes = maxf(0.0, iframes - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	for i in tool_cd.size():
		tool_cd[i] = maxf(0.0, tool_cd[i] - delta)
	hp = minf(hp, max_hp)  # a clone from before a deal can hold more than my max health
	_tick_stim(delta)
	_tick_deflector(delta)
	_tick_regen(delta)
	daze_t = maxf(0.0, daze_t - delta)
	slowed_t = maxf(0.0, slowed_t - delta)
	_tick_venom(delta)
	if slowed_t <= 0.0:
		slowed_mult = 0.5
	_switch_cd = maxf(0.0, _switch_cd - delta)
	_parry_cd = maxf(0.0, _parry_cd - delta)
	_cross_cd = maxf(0.0, _cross_cd - delta)
	if invisible:
		var regen := float(tool(2).get("regen", 0.0)) if char_id == "purple" else 0.0
		if regen > 0.0 and hp < max_hp:  # upgraded vanish: health comes back while unseen
			hp = minf(max_hp, hp + regen * delta * heal_mult())
	boost_t = maxf(0.0, boost_t - delta)
	energy_t = maxf(0.0, energy_t - delta)
	cheer_t = maxf(0.0, cheer_t - delta)
	creatine_t = maxf(0.0, creatine_t - delta)
	if over_t > 0.0:
		_overcharge(over_t - delta)
		if over_t <= 0.0:
			world.say_to(self, "OVERCHARGE OVER", Color(0.7, 0.7, 0.7))
	_tick_chain(delta)
	_tick_drone(delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			var need := int(current()["mag"]) - ammo[weapon]
			if weapon > 0:
				need = mini(need, stock[weapon])
				stock[weapon] -= need
			ammo[weapon] += need
	elif current().has("mag") and ammo[weapon] <= 0:
		start_reload()  # an empty gun always reloads, even after switching away mid-reload

	var playing := world.state == "play"
	# --- aim
	var stick := inp.stick
	var move := inp.move if playing and daze_t <= 0.0 else Vector2.ZERO
	_point(delta, move)
	_pick_auto(delta)
	if _auto != null:
		aim = global_position.direction_to(_auto.global_position)
	else:
		aim = look if inp.using_mouse else _assist(look)

	# --- grapple pull overrides everything
	if pulling:
		_tick_pull(delta)
		_animate(delta, Vector2.ZERO)
		return

	# --- shock-burst dash
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = _dash_vel
		move_and_slide()
		if _saber_pending and _dash_blocked_by_enemy():  # the first monster in the way takes the slash
			_dash_t = 0.0
		if _dash_t <= 0.0 and _new_blood > 0:
			heal(_new_blood)
			_new_blood = 0
			_sfx("heal", 0.0, 0.0)
			world.spawn_spark(global_position + Vector2(0, -16))
		if _dash_t <= 0.0 and _saber_pending:  # Purple's charged dash ends in a slash
			_saber_pending = false
			_saber_slash(true)
		_animate(delta, Vector2.ZERO)
		return

	# --- move
	var mult := Game.tape_boost()
	if stim_t > 0.0:
		mult *= 2.0
	if boost_t > 0.0:
		mult *= boost_mult
	if energy_t > 0.0:
		mult *= ENERGY
	if slowed_t > 0.0:
		mult *= slowed_mult
	var sneaking: bool = invisible and tool(2).has("ambush")
	if sneaking:
		mult *= 0.5
	elif inp.sprint and move.length() > 0.1:
		mult *= 1.0 + (SPRINT_MULT - 1.0) * Game.deal_mult(peer_id, "sprint")
	if _in_stance():
		mult *= 0.5  # Purple's defensive stance
	if building:
		mult = 0.0
	_last_move = move
	if invisible and move.length() > 0.2 and not sneaking:
		_set_invisible(false)  # moving gives Purple away
	velocity = move * speed * mult + knock
	knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
	_shoulder(move * speed * mult, delta)
	move_and_slide()

	# --- use tool
	var firing := playing and inp.fire and daze_t <= 0.0
	if building:
		_tick_build(delta, firing, move)
	elif str(current()["kind"]) == "grenade":
		_tick_grenade(delta, firing, stick)
	elif current().get("sniper", false):
		_tick_sniper(delta, firing, stick)
	elif str(current()["kind"]) == "saber":
		_tick_saber(delta, firing)
	elif str(current()["kind"]) == "vanish":
		_tick_vanish(delta, firing, move)
	elif str(current()["kind"]) == "vision":
		pass  # its button is read in _vision_input
	elif str(current()["kind"]) == "clone":
		if firing and not _clone_held:  # once per press; switching bodies ignores the summon cooldown
			_clone_press(current())
		_clone_held = firing
	elif str(current()["kind"]) == "chain":  # held down, it keeps its catch; pressed again, it lets go of it
		if firing and chain_head == null and (_links.is_empty() or not _chain_held):
			_try_fire()
		_chain_held = firing
	elif firing:
		_try_fire()

	_animate(delta, move)


## where he points: right stick, mouse, or the way he walks
func _point(delta: float, move: Vector2) -> void:
	if inp.stick.length() > 0.3:
		look = inp.stick.normalized()
	elif inp.using_mouse:
		var to_mouse := inp.mouse_world - global_position
		if to_mouse.length() > 4.0:
			look = to_mouse.normalized()
	elif move.length() > 0.2:
		look = Vector2.from_angle(lerp_angle(look.angle(), move.angle(), minf(1.0, delta * 10.0)))


## is it in the light of his flashlight?
func _in_beam(e: Enemy) -> bool:
	var to := e.global_position - global_position - look * BEAM_FROM
	var far := to.length()
	return far <= e.hurt_radius or absf(look.angle_to(to)) <= deg_to_rad(BEAM)


## Auto-aim (options menu), a helping hand: the monster nearest to the line he points along, if it's within AUTO_NEAR of it
## and in the light of his flashlight. It keeps the same one until another is clearly closer to that line; with none there, he aims by hand.
func _pick_auto(delta: float) -> void:
	if not inp.auto_aim:
		_auto = null
		return
	if not is_instance_valid(_auto) or _auto.dead or _auto.disguised:
		_auto = null
		_auto_t = 0.0
	_auto_t -= delta
	if _auto_t > 0.0:
		return
	_auto_t = 0.1
	var was := _auto
	_auto = null
	var best := AUTO_NEAR
	for e: Enemy in world.enemies:
		if e.dead or e.disguised or e is Reaper:
			continue
		var to := e.global_position - global_position
		if to.length() > AUTO_RANGE or to.dot(look) <= 0.0:
			continue
		var off := absf(look.cross(to))
		if off > AUTO_NEAR:
			continue
		if e == was:
			off *= 0.6
		if off < best and _in_beam(e) and world.has_los(global_position, e.global_position):
			best = off
			_auto = e


## light aim assist for the controller: snap toward an enemy within ~8 degrees
func _assist(dir: Vector2) -> Vector2:
	var best := dir
	var best_a := deg_to_rad(8.0)
	for e: Enemy in world.enemies:
		if e.dead or e.disguised:
			continue
		var to := e.global_position - global_position
		if to.length() > 260.0:
			continue
		var a := absf(dir.angle_to(to))
		if a < best_a and world.has_los(global_position, e.global_position):
			best_a = a
			best = to.normalized()
	return best


func _try_fire() -> void:
	if tool_cd[weapon] > 0.0 or reloading > 0.0 or _dry():
		return
	if weapon > 0:
		mark("tools")
	var w := current()
	var kind := str(w["kind"])
	var interval := float(w["interval"])
	if not w.get("utility", false):
		interval /= _atk_mult()  # boosts / relic
	if kind != "gun" and kind != "grenade":  # those count their shells first
		world.strike = new_strike()
	match kind:
		"gun", "grenade":
			_set_cd(interval)
			if not _fire_gun(w):
				return
		"hook":
			_set_cd(interval)
			_spend()
			world.strike = new_strike(_use_mix())
			_fire_hook(w)
		"chainsaw":
			_set_cd(interval)
			world.melee(global_position, aim, float(w["range"]), float(w["arc"]), float(w["dmg"]) * _grind(w),
				float(w["knock"]), float(w["stun"]))
			if w.has("waves"):
				world.saw_wave(global_position, aim, float(w["waves"]))
			if world.melee_kills > 0 and w.has("heal_on_kill") and hp < max_hp:  # upgraded chainsaw
				heal(int(w["heal_on_kill"]) * world.melee_kills)
				world.spawn_spark(global_position + Vector2(0, -16))
			_saw_t = tool_cd[weapon] + 0.15  # keeps running (and its engine sound playing) while fire is held
			# sparks follow the sweeping blade (every hit)
			world.fx_slash(global_position, aim.angle() + _saw_offset(),
				float(w["range"]), deg_to_rad(28.0), Color(1.0, 0.6, 0.3))
			_shake(float(w["shake"]))
			world.make_noise(global_position, float(w["noise"]))
			return
		"stim":
			_set_cd(interval)
			_spend()
			stim_t = float(w["duration"])
			_regen_t = float(w["regen_every"])
			world.say_to(self, "STIM — SPEED AND ATTACKS x2", Color(0.5, 1.0, 0.5))
			if w.has("invuln"):
				iframes = maxf(iframes, float(w["invuln"]))
				add_shield(float(w["shield"]))
			if w.has("rage"):
				_rage(1.0 + float(w["rage"]))
			select_weapon(_last_attack)
		"burst":
			_set_cd(interval)
			_spend()
			world.strike = new_strike(_use_mix())
			world.melee(global_position, aim, float(w["radius"]), 360.0, float(w["dmg"]),
				float(w["knock"]), float(w["stun"]))
			_ring_fx(float(w["radius"]), 0.2, Color(1.0, 0.85, 0.4))
			_dash_t = float(w["dash_time"])
			_dash_vel = -aim * float(w["dash"])  # dash away from where you look
			if w.has("claw"):
				world.claw(global_position, float(w["radius"]), _dash_vel, float(w["claw"]))
			_new_blood = int(w.get("new_blood", 0))
			iframes = maxf(iframes, _dash_t + 0.05)
			if w.has("bolts"):
				world.spawn_bolts(self, float(w["bolts"]))
		"vacuum":
			_set_cd(interval)
			var caught := world.vacuum(global_position, float(w["radius"]), float(w["stun"]))
			var pulled := caught.size()
			world.fx_ring(global_position, float(w["radius"]), 0.35, Color(0.6, 0.85, 1.0), true, self)
			if w.has("flames"):
				world.spawn_hazard(global_position, float(w["radius"]), float(w["flames"]), 1.5, 0.0, "flames")
			if w.has("meat") and pulled > 0:
				shield = maxf(shield, minf(shield + 2 * pulled, float(w["meat"])))
			if w.has("expose"):
				pulled += world.expose(global_position, float(w["radius"]), float(w["expose"]))
			if pulled == 0:
				world.say_to(self, "NOTHING TO PULL", Color(0.6, 0.7, 0.8))
			else:
				_spend()
				var strike := new_strike(_use_mix())
				if strike:
					world.strike = null
					for e in caught:
						if not e.dead:
							strike.land(e)
			select_weapon(_last_attack)
		"summon":
			_set_cd(interval)
			world.summon_wolves(self, w)
		"chain":
			_set_cd(interval)
			_throw_chain(w)
		"craft":
			var why := _cant_craft(w)
			if why != "":
				_set_cd(0.6)
				world.say_to(self, why, Color(1.0, 0.6, 0.5))
				_sfx("denied", -6.0, 0.0)
				return
			_start_build()
			return
		"place":
			if not world.can_place(w, self):
				_set_cd(0.6)
				return
			_set_cd(interval)
			_spend()
			world.place_structure(w, _place_pos(), peer_id)
		"build":
			if not world.can_place(w, self):
				_set_cd(0.6)
				return
			_start_build()
			return
	_sfx(str(w["sfx"]), -3.0)
	_shake(float(w.get("shake", 0.0)))
	world.make_noise(global_position, float(w.get("noise", 0.0)))


func _tick_stim(delta: float) -> void:
	if stim_t <= 0.0:
		return
	stim_t -= delta
	_regen_t -= delta
	if _regen_t <= 0.0:
		_regen_t = float(Game.GREEN_TOOLS[1]["regen_every"])
		if hp < max_hp:
			hp = minf(max_hp, hp + heal_mult())
	if stim_t <= 0.0:
		_rage(1.0)
		world.say_to(self, "STIM WORE OFF", Color(0.6, 0.7, 0.6))


# ------------------------------------------------------------------ guns
## returns false when the shot didn't happen (empty magazine)
func _fire_gun(w: Dictionary) -> bool:
	if ammo[weapon] <= 0:
		start_reload()
		return false
	var shells := mini(int(w.get("shells", 1)), ammo[weapon])
	ammo[weapon] -= shells
	world.strike = new_strike(_use_mix(weapon, shells), float(int(w.get("pellets", 1)) * shells))
	var origin := muzzle_ground()
	if not world.has_los(global_position, origin):
		origin = global_position
	if w["kind"] == "grenade":
		world.spawn_grenade(origin, aim, w)
	else:
		var spread := float(w["spread"])
		for i in int(w["pellets"]) * shells:
			var ang := aim.angle() + deg_to_rad(randf_range(-spread, spread))
			var spd := float(w["speed"]) * randf_range(0.9, 1.1)
			world.spawn_bullet(origin, Vector2.from_angle(ang), spd, float(w["dmg"]), float(w["life"]),
				0, float(w["knock"]), "bullet", 11.0, 0.0, int(w.get("bounce", 0))).slam = w.has("slam")
		if w.get("fire_trail", false):  # fire down the middle of the blast cone
			for k in [18.0, 36.0, 54.0]:
				var at := world.ray_end(origin, origin + aim * k)
				if at.distance_to(origin) < k - 4.0:
					break  # hit a wall
				world.spawn_hazard(at, 11.0, 3.0, 2.0, 0.0, "fire")
		muzzle_t = 0.07
		world.emit(["muzzle", peer_id])
		knock -= aim * float(w["shake"]) * 8.0
	if ammo[weapon] <= 0:
		start_reload()  # auto-reload; Reload (R / X) also reloads early
	return true


# ------------------------------------------------------------------ grenade
## Tap: throw at the default range. Hold: a reticle appears, aim it (mouse position, or
## right-stick direction with the tilt setting the distance), release to throw there.
func _tick_grenade(delta: float, firing: bool, stick: Vector2) -> void:
	var w := current()
	if tool_cd[weapon] > 0.0 or reloading > 0.0:
		_cancel_grenade()
		return
	if ammo[weapon] <= 0:
		start_reload()
		if firing:
			_dry()
		return
	if firing:
		_g_hold += delta
		if _g_hold >= GRENADE_TAP and is_local():
			_show_reticle(_grenade_target(stick), float(w["radius"]))
		return
	if _g_hold <= 0.0:
		return
	var target := muzzle_ground() + aim * float(w["range"])
	if _g_hold >= GRENADE_TAP or _auto != null:
		target = _grenade_target(stick)
	_cancel_grenade()
	_set_cd(float(w["interval"]) / _atk_mult())
	ammo[weapon] -= 1
	world.strike = new_strike(_use_mix())
	var origin := muzzle_ground() if world.has_los(global_position, muzzle_ground()) else global_position
	world.spawn_grenade_at(origin, target, w)
	_sfx(str(w["sfx"]), -3.0)
	world.make_noise(global_position, float(w["noise"]))
	if ammo[weapon] <= 0:
		start_reload()


func _grenade_target(stick: Vector2) -> Vector2:
	var v: Vector2
	if _auto != null:
		v = (_auto.global_position - global_position).limit_length(GRENADE_MAX_RANGE)
	elif inp.using_mouse:
		v = (inp.mouse_world - global_position).limit_length(GRENADE_MAX_RANGE)
	else:
		var tilt := clampf((stick.length() - 0.3) / 0.7, 0.0, 1.0)
		v = aim * lerpf(40.0, GRENADE_MAX_RANGE, tilt)
	return world.ray_end(global_position, global_position + v)


func _show_reticle(pos: Vector2, radius: float) -> void:
	if not is_instance_valid(_g_reticle):
		_g_reticle = Ring.new()
		_g_reticle.manual = true
		_g_reticle.color = Color(1.0, 0.6, 0.2)
		world.glow.add_child(_g_reticle)
	_g_reticle.radius = radius
	_g_reticle.progress = 1.0
	_g_reticle.global_position = pos


func _cancel_grenade() -> void:
	_g_hold = 0.0
	if is_instance_valid(_g_reticle):
		_g_reticle.queue_free()
	_g_reticle = null
	if is_instance_valid(_g_cross):
		_g_cross.queue_free()
	_g_cross = null


# ------------------------------------------------------------------ sniper rifle (pistol upgrade)
## Tap: a normal shot where you aim. Hold: a red crosshair appears; move it (mouse position, or
## right-stick direction with the tilt setting the distance), release to fire at it with perfect
## accuracy and +50% damage. Shares the grenade's hold timer (only one is ever equipped).
func _tick_sniper(delta: float, firing: bool, stick: Vector2) -> void:
	var w := current()
	if tool_cd[weapon] > 0.0 or reloading > 0.0:
		_cancel_grenade()
		return
	if ammo[weapon] <= 0:
		start_reload()
		return
	if firing:
		_g_hold += delta
		if _g_hold >= GRENADE_TAP and is_local():
			_show_crosshair(_sniper_target(stick))
		return
	if _g_hold <= 0.0:
		return
	var aimed := _g_hold >= GRENADE_TAP
	var target := _sniper_target(stick)
	_cancel_grenade()
	if not aimed:
		_try_fire()  # quick shot along the aim, with the rifle's small spread
		return
	_set_cd(float(w["interval"]) / _atk_mult())
	ammo[weapon] -= 1
	world.strike = new_strike(_use_mix())
	var origin := muzzle_ground()
	if not world.has_los(global_position, origin):
		origin = global_position
	var dir := (target - origin).normalized() if target.distance_to(origin) > 2.0 else aim
	world.spawn_bullet(origin, dir, float(w["speed"]), float(w["dmg"]) * AIMED_BONUS, float(w["life"]),
		0, float(w["knock"]), "bullet", 11.0, 0.0, int(w.get("bounce", 0)))
	muzzle_t = 0.07
	world.emit(["muzzle", peer_id])
	knock -= dir * float(w["shake"]) * 8.0
	_sfx(str(w["sfx"]), -3.0)
	_shake(float(w["shake"]))
	world.make_noise(global_position, float(w["noise"]))
	if ammo[weapon] <= 0:
		start_reload()


func _sniper_target(stick: Vector2) -> Vector2:
	var v: Vector2
	if _auto != null:
		v = _auto.global_position - global_position
	elif inp.using_mouse:
		v = (inp.mouse_world - global_position).limit_length(SNIPER_MAX_RANGE)
	else:
		var tilt := clampf((stick.length() - 0.3) / 0.7, 0.0, 1.0)
		v = aim * lerpf(60.0, SNIPER_MAX_RANGE, tilt)
	return world.ray_end(global_position, global_position + v)


func _show_crosshair(pos: Vector2) -> void:
	if not is_instance_valid(_g_cross):
		_g_cross = Crosshair.new()
		world.glow.add_child(_g_cross)
	_g_cross.global_position = pos


# ------------------------------------------------------------------ grapple
func _fire_hook(w: Dictionary) -> void:
	if is_instance_valid(_hook):
		_hook.queue_free()
	_hook = GrappleHook.new()
	_hook.world = world
	_hook.player = self
	_hook.ground = muzzle_ground() if world.has_los(global_position, muzzle_ground()) else global_position
	_hook.dir = aim
	_hook.speed = float(w["speed"])
	_hook.max_range = float(w["range"])
	_hook.dmg = float(w["dmg"])
	_hook.stun = float(w["stun"])
	_hook.pull_speed = float(w["pull"])
	_hook.harpoon = w.has("harpoon")
	_hook.swap = w.has("swap")
	_hook.strike = world.strike
	world.glow.add_child(_hook)


## called by the hook when it bites into a wall, object or monster
func start_pull(hook: GrappleHook) -> void:
	_cancel_build()
	_hook = hook
	pulling = true
	_pull_t = 0.0
	if tool(2).has("haste"):
		boost(float(tool(2)["haste"]) + 0.3, 2.0)


## Walking into monsters pushes them out of his way, slower than he walks: a pack can't pin him against a wall.
## Not the bosses, nor what doesn't move.
const SHOVE := 0.6


func _shoulder(walk: Vector2, delta: float) -> void:
	if walk.length() < 1.0:
		return
	for e: Enemy in world.enemies:
		if e.dead or not e.can_be_shoved():
			continue
		var to := e.global_position - global_position
		if to.length() < 5.0 + e.body_radius + 2.0 and to.dot(walk) > 0.0:
			e.shove((walk.normalized() + to.normalized()).normalized() * walk.length() * SHOVE * delta)


func _tick_pull(delta: float) -> void:
	_pull_t += delta
	if not is_instance_valid(_hook):
		_end_pull()
		return
	if _hook.swapping():
		return  # it carries him
	var to := _hook.ground - global_position
	var stop := 12.0
	if is_instance_valid(_hook.target_enemy):
		stop += _hook.target_enemy.body_radius + 4.0
	if to.length() <= stop or _pull_t > PULL_TIMEOUT:
		_end_pull()
		return
	var before := global_position
	velocity = to.normalized() * _hook.pull_speed
	move_and_slide()
	if _pull_t > 0.1 and global_position.distance_to(before) < 0.5:
		_end_pull()  # blocked by something


func end_swap() -> void:
	iframes = maxf(iframes, 0.3)
	_end_pull()


func _end_pull() -> void:
	pulling = false
	knock = Vector2.ZERO
	if is_instance_valid(_hook):
		_hook.queue_free()
	_hook = null


# ------------------------------------------------------------------ builds (occultist)
func _place_pos() -> Vector2:
	return world.ray_end(global_position, global_position + aim * 28.0) - aim * 4.0


func _start_build() -> void:
	building = true
	build_progress = 0.0
	_build_tool = weapon
	_build_pos = _place_pos()
	_build_hum = 0.0
	_build_ring = Ring.new()
	_build_ring.radius = 10.0
	_build_ring.color = Color(0.8, 0.55, 1.0)
	_build_ring.manual = true
	_build_ring.global_position = _build_pos
	world.glow.add_child(_build_ring)


## channelling: hold the attack button and stand still for build_time seconds
func _tick_build(delta: float, firing: bool, move: Vector2) -> void:
	var w := current()
	if not firing or move.length() > 0.2 or _build_tool != weapon:
		_cancel_build()
		return
	build_progress += delta / float(w["build_time"])
	_build_hum -= delta
	if _build_hum <= 0.0:
		_build_hum = 0.5
		_sfx("channel", -6.0, 0.0)
	_build_ring.visible = true
	_build_ring.progress = build_progress
	if self == world.player:
		world.hud.prompt = "CHANNELLING %s…" % str(w["name"]) if not w.has("credits") else "MAKING: %s…" % (str(w["name"]) if w["what"] != "gadget" else str(Game.GADGETS[craft_kind()]["name"]))
	if build_progress >= 1.0:
		var pos := _build_pos
		_cancel_build()
		_set_cd(float(w["interval"]))
		if w.has("credits"):
			_craft(w)
		else:
			_spend()
			world.place_structure(w.merged({"mix": _use_mix()}), pos, peer_id)
		_sfx(str(w["sfx"]), -2.0)


func _cancel_build() -> void:
	building = false
	build_progress = 0.0
	if is_instance_valid(_build_ring):
		_build_ring.queue_free()
	_build_ring = null


# ------------------------------------------------------------------ Gold: the chain
func _throw_chain(w: Dictionary) -> void:
	_drop_chain()
	chain_head = muzzle_ground() if world.has_los(global_position, muzzle_ground()) else global_position
	_chain_dir = aim
	_chain_far = float(w["range"])
	world.sfx_from(self, "chain_launch", -2.0, 0.05)


func _drop_chain() -> void:
	chain_head = null
	for n in _links:  # untyped: one may have died and been freed since
		_let_go(n)
	_links.clear()
	chain_ends = []


func _let_go(n: Variant) -> void:
	if is_instance_valid(n) and n is Player:
		(n as Player).chain_bonus = 0.0
		Game.chained.erase((n as Player).peer_id)


## host: it flies, then holds on
const CHAIN_BOSS := 0.5  ## how much of its damage bosses take


func _tick_chain(delta: float) -> void:
	if char_id != "gold":
		return
	if chain_head != null:
		_fly_chain(delta)
	if _links.is_empty():
		return
	var w := tool(0)
	var from := global_position
	for i in _links.size():  # it breaks where a link is gone, too far, or (the first one) out of sight
		var n: Variant = _links[i]
		var ok: bool = is_instance_valid(n) and not n.dead and (n as Node2D).is_inside_tree() \
			and from.distance_to(n.global_position) < CHAIN_REACH
		if ok and i == 0:
			_link_lost = 0.0 if world.has_los(global_position, n.global_position) else _link_lost + delta
			ok = _link_lost < 0.8
		if not ok:
			for k in range(i, _links.size()):
				_let_go(_links[k])
			_links.resize(i)
			world.sfx_at("snap", from, -8.0, 0.1)
			break
		from = n.global_position
	_chain_t -= delta
	var hit := _chain_t <= 0.0
	if hit:
		_chain_t = CHAIN_TICK
	chain_ends = []
	for n: Node2D in _links.duplicate():
		chain_ends.append([n.global_position, n is Enemy])
		if n is Player:
			var p := n as Player
			p.chain_bonus = minf(float(w["most"]), p.chain_bonus + float(w["rate"]) * delta)
			Game.chained[p.peer_id] = p.chain_bonus
		elif hit:
			var e := n as Enemy  # it turns on the others; without Domination, half as hard, and the chain still hurts it
			if w.has("dominate"):
				if e.obey(self, float(w["dmg"]) * _atk_mult()):
					continue
			else:
				e.obey(self, float(w["dmg"]) * 0.5 * _atk_mult(), false)
			world.strike = new_strike("", 1.0 / CHAIN_TICK)
			e.chained = true
			e.take_damage(float(w["dmg"]) * CHAIN_TICK * _atk_mult() * (CHAIN_BOSS if e.is_boss else 1.0), Vector2.ZERO, 0.0)
			world.strike = null


func _fly_chain(delta: float) -> void:
	var from: Vector2 = chain_head
	var step := minf(float(tool(0)["speed"]) * delta, _chain_far)
	var to := world.ray_end(from, from + _chain_dir * step)
	var e := world.enemy_on_segment(from, to)
	var best: Node2D = e
	for p in world.alive_players():
		if p != self and not p.aboard and Hitbox.crosses(from, to, p.global_position, Hitbox.PLAYER + 4.0) \
				and (best == null or from.distance_squared_to(p.global_position) < from.distance_squared_to(best.global_position)):
			best = p
	if best:
		chain_head = null
		_link_lost = 0.0
		_chain_t = 0.0
		_links = [best]
		while _links.size() < int(tool(0)["links"]):  # forked: on to whoever is near the last one
			var next := _next_link(_links[-1])
			if next == null:
				break
			_links.append(next)
		world.sfx_at("clank", best.global_position, 0.0, 0.1)
		world.spawn_spark(best.global_position + Vector2(0, -8))
		return
	_chain_far -= step
	chain_head = null
	if _chain_far > 0.0 and to.distance_to(from + _chain_dir * step) < 1.0:
		chain_head = to


func _next_link(last: Node2D) -> Node2D:
	var best: Node2D = null
	var near := 95.0
	for n: Node2D in world.enemies + world.alive_players():
		if n == self or n in _links or n.dead or (n is Enemy and (n as Enemy).disguised) or (n is Player and (n as Player).aboard):
			continue
		var d := n.global_position.distance_to(last.global_position)
		if d < near and world.has_los(last.global_position, n.global_position):
			near = d
			best = n
	return best


# ------------------------------------------------------------------ Gold: what he makes
## the credits this player has saved
func funds() -> int:
	return Game.credits if is_local() else inp.credits


func craft_kind() -> String:
	return Game.GADGETS.keys()[craft_i]


## who his next gadget is for: the ally in front of him, or himself (null)
func _ally_ahead() -> Player:
	var best: Player = null
	var near := 56.0
	for p in world.alive_players():
		var to := p.global_position - global_position
		if p != self and not p.aboard and to.length() < near and absf(aim.angle_to(to)) < 0.9:
			near = to.length()
			best = p
	return best


## what a gadget from this forge is like, brand new
func _new_gadget(kind: String) -> Dictionary:
	var w := tool(3)
	var g := {"most": int(Game.GADGETS[kind]["most"]) * (2 if w.has("double") else 1)}
	g["n"] = g["most"]
	if w.has("neurons"):
		g["neurons"] = float(w["neurons"])
	return g


## the item a craft tool makes: a plain one, or a special one
func _made(w: Dictionary) -> String:
	var mix := ""
	for k: String in Game.MIXES:
		if w.has(Game.MIXES[k]["flag"]):
			mix += k
	return str(w["what"]) + (":" + mix if mix != "" else "")


func _cant_craft(w: Dictionary) -> String:
	if funds() < int(w["credits"]):
		return "NOT ENOUGH CREDITS"
	if w["what"] != "gadget":
		return "" if Game.room_for(peer_id, _made(w)) else "NO ROOM FOR MORE"
	var ally := _ally_ahead()
	var has: Dictionary = (ally if ally else self).gadgets.get(craft_kind(), {})
	return "ALREADY FULL" if not has.is_empty() and int(has["n"]) >= int(_new_gadget(craft_kind())["most"]) else ""


## host: it's done, and paid
func _craft(w: Dictionary) -> void:
	if _cant_craft(w) != "":
		return
	Net.charge(peer_id, int(w["credits"]))
	inp.credits -= int(w["credits"])  # until his machine says so itself
	if w["what"] == "gadget":
		var ally := _ally_ahead()
		(ally if ally else self).take_gadget(craft_kind(), _new_gadget(craft_kind()))
		return
	take_item(_made(w), int(w["n"]))


func take_gadget(kind: String, g: Dictionary) -> void:
	gadgets[kind] = g
	world.sfx_from(self, "levelup", -4.0, 0.2)
	world.fx_ring(global_position, 22.0, 0.4, Color(1.0, 0.75, 0.3), true, self)
	world.say_to(self, "%s%s" % [Game.GADGETS[kind]["name"], "  ·  PRESS %s" % Game.btn_for("stasis") if kind == "stasis" and is_local() else ""], Color(1.0, 0.8, 0.4))


## what a load would add to it, with the ammo he has (special ammo only does something in the drone)
func gadget_loads(kind: String, item: String = "ammo") -> int:
	if not gadgets.has(kind) or (":" in item and kind != "drone"):
		return 0
	var spec: Dictionary = Game.GADGETS[kind]
	var room := int(gadgets[kind]["most"]) - int(gadgets[kind]["n"])
	return mini(mini(int(spec["load"]), room), Game.item_count(peer_id, item) / int(spec["ammo"]))


func _load_gadget(k: int, item: String) -> void:
	if k < 0 or k >= Game.GADGETS.size():
		return
	var kind: String = Game.GADGETS.keys()[k]
	var n := gadget_loads(kind, item)
	if n <= 0:
		_sfx("denied", -6.0, 0.0)
		return
	Game.add_item(peer_id, item, -n * int(Game.GADGETS[kind]["ammo"]))
	gadgets[kind]["n"] = int(gadgets[kind]["n"]) + n
	if ":" in item:
		if not gadgets[kind].has("mix"):
			gadgets[kind]["mix"] = []
		fill_up(gadgets[kind]["mix"], Game.mix_of(item), n)
	_sfx("reload", 0.0, 0.0)
	world.say_to(self, "%s  +%d" % [Game.GADGETS[kind]["name"], n], DroppedItem.COLORS["ammo"])


## its key: everything around him stops
func use_stasis() -> void:
	var g: Dictionary = gadgets.get("stasis", {})
	if g.is_empty():
		return
	if int(g["n"]) <= 0:
		world.say_to(self, "STASIS MODULE: EMPTY", Color(1.0, 0.5, 0.4))
		_sfx("empty", 0.0, 0.0)
		return
	g["n"] = int(g["n"]) - 1
	var spec: Dictionary = Game.GADGETS["stasis"]
	var reach := float(spec["radius"])
	for e: Enemy in world.enemies:
		if not e.dead and not e.disguised and e.global_position.distance_to(global_position) < reach + e.hurt_radius \
				and world.has_los(global_position, e.global_position):
			e.stun_for(float(spec["time"]))
			if g.has("neurons"):
				e.burn("stasis", float(g["neurons"]), float(spec["time"]) * (0.3 if e.heavy else 1.0), peer_id)
	world.fx_ring(global_position, reach, 0.45, Color(0.3, 0.65, 1.0))
	world.fx_ring(global_position, reach * 0.6, 0.35, Color(0.6, 0.85, 1.0))
	_sfx("portal", 0.0, 0.3)
	_shake(2.0)


## where his drone hovers
func drone_at() -> Vector2:
	var a := Time.get_ticks_msec() / 1000.0 * 1.3 + peer_id
	return global_position + Vector2(cos(a), sin(a)) * 13.0


## host: it only wastes bullets on what's coming for someone
func _tick_drone(delta: float) -> void:
	var g: Dictionary = gadgets.get("drone", {})
	if g.is_empty() or int(g["n"]) <= 0:
		return
	_drone_cd -= delta
	_net_cd -= delta
	if _drone_cd > 0.0:
		return
	_drone_cd = 0.1
	var spec: Dictionary = Game.GADGETS["drone"]
	var best: Enemy = null
	var near := float(spec["range"])
	for e: Enemy in world.enemies:
		if e.dead or e.disguised or not (e.aggro or e.is_boss) or e is Reaper:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < near and world.has_los(global_position, e.global_position):
			near = d
			best = e
	if best == null:
		return
	_drone_cd = float(spec["every"])
	g["n"] = int(g["n"]) - 1
	var at := drone_at() if world.has_los(global_position, drone_at()) else global_position
	var dir := at.direction_to(best.global_position)
	world.strike = new_strike(pour(g.get("mix", []), 1))
	world.spawn_bullet(at, dir.rotated(randf_range(-0.03, 0.03)), 520.0, float(spec["dmg"]), 0.45, 0, 10.0, "bullet", 22.0)
	world.strike = null
	if g.has("neurons") and _net_cd <= 0.0:
		_net_cd = NET_EVERY
		world.throw_net(at, dir, 2.0)
		world.sfx_at("throw", at, -6.0, 0.2)
	world.sfx_at("pistol", at, -12.0, 0.5)
	if int(g["n"]) <= 0:
		world.say_to(self, "DRONE: OUT OF BULLETS", Color(1.0, 0.5, 0.4))
		_sfx("empty", 0.0, 0.0)


# ------------------------------------------------------------------ fx
## current chainsaw sweep angle around the aim direction: left to right and back, half its arc
## each way (±30°)
func _saw_offset() -> float:
	return sin(_saw_phase) * deg_to_rad(float(tool(0).get("arc", 70.0)) / 2.0) if _saw_t > 0.0 else 0.0


func _ring_fx(radius: float, duration: float, color: Color) -> void:
	world.fx_ring(global_position, radius, duration, color, false, self)


# ------------------------------------------------------------------ health
# ------------------------------------------------------------------ Purple
## Saber: tap to slash; hold (up to charge_max) and release to dash toward the aim, then slash.
## 1 / 2 / 3 s of charge = short / medium / long dash. Charging doesn't break invisibility.
func _tick_saber(delta: float, firing: bool) -> void:
	var w := current()
	if firing and tool_cd[weapon] <= 0.0 and _dash_t <= 0.0:
		if _saber_hold < 0.0:
			_saber_hold = 0.0
		var before := int(_saber_hold)
		_saber_hold = minf(_saber_hold + delta, float(w["charge_max"]))
		if int(_saber_hold) > before:  # each charge level clicks in
			_sfx("beep", -8.0 + 2.0 * int(_saber_hold), 0.0)
		# the charge ring only shows once the button is really held, not on a quick tap
		chan = _saber_hold / float(w["charge_max"]) if _saber_hold >= SABER_TAP else 0.0
		return
	if _saber_hold < 0.0:
		if _riposte:
			chan = 1.0  # the ring says the next slash is a strong one
		return
	var level := int(_saber_hold)  # 0 = a plain slash
	_saber_hold = -1.0
	chan = 0.0
	_set_cd(float(w["interval"]) / (_atk_mult() * (1.0 + 0.01 * Game.learned(peer_id, "speed"))))
	if level <= 0:
		_saber_slash(false)
		return
	var dist: float = (w["dashes"] as Array)[level - 1]
	var to := world.ray_end(global_position, global_position + aim * dist)
	_dash_vel = aim * 420.0
	_dash_t = global_position.distance_to(to) / 420.0
	iframes = maxf(iframes, _dash_t + 0.05)
	_dash_from = global_position
	_ambush = invisible and tool(2).has("ambush")
	_set_invisible(false)  # dashing is moving
	_sfx("drag", -2.0, 0.3)
	if _dash_t <= 0.02:
		_dash_t = 0.0
		_saber_slash(true)
	else:
		_saber_pending = true


## Purple's defensive stance: for the first 2 s of a saber charge, nothing but the Death hurts him
func _in_stance() -> bool:
	return char_id == "purple" and _saber_hold >= 0.0 and _saber_hold < STANCE_TIME and not dead


# ------------------------------------------------------------------ Purple's Vision
## reads the Vision button (the 4 key, or Attack while Vision is the selected tool), records the
## frame while recording, and feeds the recorded inputs back in while replaying
func _vision_input(real: float) -> void:
	if char_id != "purple":
		return
	var vt := tool(3)
	var is_vision_tool := str(current()["kind"]) == "vision"
	var btn := Game.level >= 4 and (inp.vision or (is_vision_tool and inp.fire))
	if btn:
		_vision_hold += real
		if not _vision_armed and _vision_hold >= float(vt["hold"]):
			_vision_armed = true
			chan = 0.0
			_vision_start_recording()
		elif not _vision_armed and _vision_hold >= SABER_TAP:
			chan = _vision_hold / float(vt["hold"])
	elif _vision_hold > 0.0:  # released
		if not _vision_armed:
			chan = 0.0
			match _vision_state:
				"recording":
					_vision_stop_recording()
				"replay":
					_vision_state = "idle"
					world.say_to(self, "VISION STOPPED", Color(0.7, 0.6, 0.85))
				_:
					_vision_start_replay()
		_vision_hold = 0.0
		_vision_armed = false
	match _vision_state:
		"recording":
			var f := inp.to_dict()
			f["v"] = false
			f["mw"] = inp.mouse_world - global_position  # aim point, relative to the body
			if is_vision_tool:
				f["f"] = false  # the Vision button itself isn't part of the vision
			var pr: Array = []
			for a in inp.presses:
				if a != "tool_4":
					pr.append(a)
			f["p"] = pr
			_vision_frames.append(f)
			_vision_rec_t += real
			if _vision_rec_t >= float(vt["max_time"]):
				_vision_stop_recording()  # 10 s: it stops on its own
		"replay":
			if dead or _vision_i >= _vision_frames.size():
				_vision_state = "idle"
				return
			var a := _vision_frames[_vision_i]
			var b := _vision_frames[mini(_vision_i + 1, _vision_frames.size() - 1)]
			inp.from_dict(b)
			inp.fire = bool(a.get("f", false)) or bool(b.get("f", false))
			inp.mouse_world = global_position + (b["mw"] as Vector2)
			inp.presses.clear()
			for p in (a["p"] as Array) + (b["p"] as Array):
				inp.presses.append(str(p))
			_vision_i += 2


func _vision_start_recording() -> void:
	mark("tools")
	_vision_frames.clear()
	_vision_rel.clear()
	_vision_origin = global_position
	_vision_rec_t = 0.0
	_vision_state = "recording"
	_sfx("beep", -2.0, 0.3)
	world.say_to(self, "VISION: RECORDING (TAP TO STOP)", Color(1.0, 0.4, 0.5))


func _vision_stop_recording() -> void:
	_vision_state = "idle"
	_sfx("beep", -2.0, -0.2)
	world.say_to(self, "VISION RECORDED (%.1f s)" % _vision_rec_t, Color(0.85, 0.6, 1.0))


func _vision_start_replay() -> void:
	if _vision_frames.is_empty():
		world.say_to(self, "NO VISION YET: HOLD 3 S TO RECORD ONE", Color(0.7, 0.6, 0.85))
		return
	if _dry(3):
		return
	_spend(3)
	_vision_state = "replay"
	_vision_i = 0
	_vision_replay_from = global_position
	_sfx("portal", -2.0, 0.4)
	world.fx_ring(global_position, 16.0, 0.4, Color(0.85, 0.6, 1.0), false, self)


## the replayed body follows the recorded path (knockbacks included), from where it started
func _vision_follow(before: Vector2) -> void:
	if _vision_state != "replay":
		return
	var k := mini(_vision_i - 1, _vision_rel.size() - 1)
	if k < 0:
		return
	if global_position.distance_to(before) > 60.0:
		# switched bodies (or teleported), as recorded: the path carries on from the new body
		_vision_replay_from = global_position - _vision_rel[k]
		if _vision_i >= _vision_frames.size():
			_vision_state = "idle"
		return
	move_and_collide(_vision_replay_from + _vision_rel[k] - global_position)
	if _vision_i >= _vision_frames.size():
		_vision_state = "idle"


## Purple's charged dash: is a living monster right in front of him (or did he bump into one)?
## Grinder: +25% per hit in a row on the same target
func _grind(w: Dictionary) -> float:
	if not w.has("grind"):
		return 1.0
	var on := world.melee_target(global_position, aim, float(w["range"]), float(w["arc"]))
	if on == null or on != _ground or _saw_t <= 0.0:
		_ground = on
		_grind_mult = 1.0
	else:
		_grind_mult = minf(float(w["grind"]), _grind_mult + 0.25)
	if _grind_mult >= 1.75 and on:
		world.spawn_spark(on.global_position + Vector2(0, -10))
	return _grind_mult


func _dash_blocked_by_enemy() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is Enemy:
			return true
	var dir := _dash_vel.normalized()
	for e: Enemy in world.enemies:
		if e.dead or e.disguised:
			continue
		var to := e.global_position - global_position
		if to.length() < e.hurt_radius + 12.0 and dir.dot(to.normalized()) > 0.3:
			return true
	return false


func _saber_slash(charged: bool) -> void:
	var w := tool(0)
	var mult := float(w["charged_mult"]) if charged else 1.0
	var sneak: bool = _ambush or (invisible and tool(2).has("ambush"))
	if sneak:
		_ambush = false
		_set_invisible(false)
		mult += MULT - 1.0  # it adds up with a charged slash's bonus, it doesn't multiply
	var at := global_position
	var reach := float(w["range"]) + (8.0 if charged else 0.0)
	world.strike = new_strike()
	var hits := world.melee(at, aim, reach, float(w["arc"]), (float(w["dmg"]) + Game.learned(peer_id, "strength")) * mult, float(w["knock"]), 0.0)
	var killed := world.melee_kills > 0
	if _riposte and hits > 0:  # Parry
		_riposte = false
		chan = 0.0
		world.saw_wave(at, aim, WAVE_DMG, true)
		_sfx("slam", -4.0, 0.3)
	world.strike = null
	world.fx_slash(at, aim.angle(), reach, deg_to_rad(float(w["arc"])),
		Color(1.0, 0.35, 0.6) if sneak else (Color(0.85, 0.45, 1.0) if charged else Color(0.9, 0.8, 1.0)))
	world.sfx_at(str(w["sfx"]), at, -2.0 if charged else -4.0)
	world.make_noise(at, float(w["noise"]))
	_shake(float(w["shake"]) * (2.0 if charged else 1.0))
	if charged and w.has("smoke"):  # upgrade: a smoke cloud hides him where he lands
		world.spawn_smoke(at, float(w["smoke"]))
	if charged and w.has("illusion") and not killed:
		world.fx_ring(at, 14.0, 0.3, Color(0.85, 0.6, 1.0), true)
		global_position = _dash_from
		velocity = Vector2.ZERO
		iframes = maxf(iframes, 0.2)
		world.fx_ring(_dash_from, 14.0, 0.3, Color(0.85, 0.6, 1.0), false, self)
		_sfx("zip", -4.0, 0.3)


## a monster died by my hand (or by something of mine)
func on_kill() -> void:
	if char_id != "purple" or _vision_state != "replay":
		return
	for row: Array in [["speed", "MASTERY: KATANA +%d%% SPEED"], ["strength", "MASTERY: KATANA +%d DAMAGE"], ["vitality", "MASTERY: +%d MAX HEALTH"]]:
		if tool(3).has("learn_" + str(row[0])):
			Game.learn(peer_id, row[0])
			world.say_to(self, str(row[1]) % Game.learned(peer_id, row[0]), Color(0.85, 0.6, 1.0))


## Parry: what the stance just blocked goes back to whoever stands on that side
func _parry(from_dir: Vector2) -> void:
	var dmg := float(tool(0).get("parry", 0.0))
	if dmg <= 0.0 or _parry_cd > 0.0 or from_dir == Vector2.ZERO:
		return
	_parry_cd = 0.4
	_riposte = true
	_sfx("clank", 0.0, 0.3)
	world.fx_ring(global_position, 16.0, 0.25, Color(1.0, 0.85, 0.5), false, self)
	var foe: Enemy = null
	var best := PARRY_RANGE
	for e: Enemy in world.enemies:
		var to := e.global_position - global_position
		if not e.dead and to.length() < best and absf(to.angle_to(-from_dir)) < deg_to_rad(35.0) \
				and world.has_los(global_position, e.global_position):
			best = to.length()
			foe = e
	if foe:
		var turn := world.attacker  # we're in the middle of that monster's attack
		world.attacker = peer_id
		world.fx_beam(global_position, foe.global_position, 0.2, Color(1.0, 0.85, 0.5))
		foe.take_damage(dmg, -from_dir, 80.0)
		world.attacker = turn


## Hidden fuse: a clone was killed
func blow_fuse(at: Vector2) -> void:
	if not tool(1).has("blast"):
		return
	var turn := world.attacker
	world.attacker = peer_id
	world.explode(at, FUSE_BLAST, float(tool(1)["blast"]))
	world.attacker = turn


## a clone lost that much health: body I, the original, loses half of it
func wound_original(amount: float) -> void:
	if amount <= 0.0 or dead or aboard:
		return
	if body_no > 1:
		for b in purple_bodies():
			if (b as PurpleBody).body_no == 1:
				(b as PurpleBody).lose(amount * WOUND_SHARE)
		return
	hp -= amount * WOUND_SHARE
	lost_health()
	hurt_flash = 0.35
	_calm_t = 0.0
	_sfx("player_hit", -4.0)
	if hp <= 0.0:
		hp = 0.0
		_die()


## Vanish: stand still for `channel` seconds, then invisible until he moves or gets hurt. With a
## clone out, control then passes to the next body (the invisible one stays where it is).
func _tick_vanish(delta: float, firing: bool, move: Vector2) -> void:
	var w := current()
	if _vanish_t < 0.0:
		if firing and tool_cd[weapon] <= 0.0 and not invisible and not _dry():
			_vanish_t = 0.0
		return
	if move.length() > 0.2:
		_vanish_t = -1.0
		chan = 0.0
		return
	_vanish_t += delta
	chan = _vanish_t / float(w["channel"])
	if _vanish_t < float(w["channel"]):
		return
	_vanish_t = -1.0
	chan = 0.0
	_set_cd(float(w["interval"]))
	_spend()
	_set_invisible(true)
	select_weapon(_last_attack)  # vanishing never switches bodies: only the clone skill does


func _set_invisible(on: bool) -> void:
	if invisible == on:
		return
	invisible = on
	world.fx_ring(global_position, 12.0, 0.3, Color(0.8, 0.45, 1.0), on, self)
	_sfx("zip", -6.0, 0.4 if on else -0.2)
	if not on and not puppet and char_id == "purple" and tool(2).has("dread"):
		world.frighten(global_position, DREAD_RADIUS, float(tool(2)["dread"]))


## the original's health, whichever body he's in: what a saved run keeps
func own_hp() -> float:
	if body_no > 1:
		for b: PurpleBody in purple_bodies():
			if b.body_no == 1:
				return b.hp
	return hp


## host: Purple's bodies left standing (clones), not counting the one he's in
func purple_bodies() -> Array:
	return world.structure_list("clone").filter(
		func(n: Node) -> bool: return (n as PurpleBody).owner_peer == peer_id and not (n as PurpleBody).dead)


## Clone: the original summons a body and takes control of it; otherwise switch to the next body
func _clone_press(w: Dictionary) -> void:
	var bodies := purple_bodies()
	if body_no == 1 and bodies.size() < int(w["max"]) and (uses_left() > 0 or bodies.is_empty()):
		if tool_cd[weapon] > 0.0 or _dry():
			return
		_set_cd(float(w["interval"]))
		_spend()
		var used := [1]
		for b in bodies:
			used.append((b as PurpleBody).body_no)
		var new_no := 2 if not (2 in used) else 3
		world.spawn_clone_body(self, global_position, hp, 1, invisible)  # the original stays here
		body_no = new_no
		invisible = false
		global_position = world.ray_end(global_position, global_position + aim * 16.0)
		world.spawn_spark(global_position + Vector2(0, -10))
		_sfx(str(w["sfx"]), -2.0)
		world.say_to(self, "CLONE %s — PRESS AGAIN TO SWITCH BODY" % PurpleBody.ROMAN[new_no], Color(0.85, 0.6, 1.0))
	elif not bodies.is_empty():
		if _switch_cd > 0.0:
			return
		_switch_cd = 0.3
		_switch_to(_next_body())
		_cross()
	elif tool_cd[weapon] <= 0.0:
		world.say_to(self, "ONLY THE ORIGINAL CAN CLONE", Color(0.7, 0.6, 0.8))
		_set_cd(0.5)


## the body with the next number after mine (wrapping around)
func _next_body() -> PurpleBody:
	var bodies := purple_bodies()
	var best: PurpleBody = null
	var lowest: PurpleBody = null
	for n in bodies:
		var b := n as PurpleBody
		if b.body_no > body_no and (best == null or b.body_no < best.body_no):
			best = b
		if lowest == null or b.body_no < lowest.body_no:
			lowest = b
	return best if best else lowest


## Crossing: a shockwave runs between all his bodies
func _cross() -> void:
	var every := float(tool(1).get("crossing", 0.0))
	if every <= 0.0 or _cross_cd > 0.0:
		return
	_cross_cd = every
	var at: Array[Vector2] = [global_position]
	for b in purple_bodies():
		at.append((b as PurpleBody).global_position)
	var hit: Array = []
	world.strike = new_strike()
	for i in at.size():
		for k in range(i + 1, at.size()):
			world.shock_line(at[i], at[k], WAVE_DMG, hit)
	world.strike = null
	_sfx("slam", -2.0, 0.3)


## take over another body: we trade places, health, numbers and invisibility
func _switch_to(b: PurpleBody) -> void:
	if b == null:
		return
	var pos := global_position
	var h := hp
	var n := body_no
	var iv := invisible
	global_position = b.global_position
	hp = b.hp
	body_no = b.body_no
	invisible = b.invisible
	b.global_position = pos
	b.net_pos = pos
	b.hp = h
	b.body_no = n
	b.invisible = iv
	_saber_hold = -1.0
	_saber_pending = false
	_vanish_t = -1.0
	_dash_t = 0.0
	chan = 0.0
	knock = Vector2.ZERO
	velocity = Vector2.ZERO
	world.fx_ring(global_position, 12.0, 0.25, Color(0.85, 0.6, 1.0), true, self)
	_sfx("zip", -8.0, 0.2)


## host: one of the bodies I'm not in was killed (PurpleBody.take_damage)
func purple_body_lost(b: PurpleBody) -> void:
	if b.body_no != 1:
		return
	_purple_clear()  # the original is gone: every clone goes with him
	if not dead:
		hp = 0.0
		_die()


## host: the body I'm in is dying. A clone's death hands control to the next body; the
## original's takes every clone with it.
func _purple_survive() -> bool:
	var bodies := purple_bodies()
	if body_no == 1 or bodies.is_empty():
		return false
	var nb := _next_body()
	world.spawn_gibs(global_position, 4)
	blow_fuse(global_position)
	global_position = nb.global_position
	hp = nb.hp
	body_no = nb.body_no
	invisible = nb.invisible
	nb.dead = true
	nb.queue_free()
	iframes = 1.0
	world.say_to(self, "CLONE LOST — NOW %s" % PurpleBody.ROMAN[body_no], Color(0.85, 0.6, 1.0))
	return true


func _purple_clear() -> void:
	if char_id != "purple" or puppet:
		return
	for n in purple_bodies():
		(n as PurpleBody).dead = true
		world.spawn_spark((n as PurpleBody).global_position + Vector2(0, -10))
		n.queue_free()


## Purple's look on every machine: see-through while invisible, the charge ring, my body number
func _purple_visuals() -> void:
	modulate.a = 0.3 if invisible else 1.0
	if chan > 0.0 and not dead:
		if not is_instance_valid(_chan_ring):
			_chan_ring = Ring.new()
			_chan_ring.radius = 11.0
			_chan_ring.color = Color(0.85, 0.5, 1.0)
			_chan_ring.manual = true
			world.glow.add_child(_chan_ring)
		_chan_ring.hover(global_position, 32.0)
		_chan_ring.progress = chan
	elif is_instance_valid(_chan_ring):
		_chan_ring.queue_free()
		_chan_ring = null


func hurt(amount: float, from_dir: Vector2) -> void:
	if dead or aboard or iframes > 0.0 or world.state != "play":
		return
	if _in_stance() and not pierce_stance:
		world.spawn_spark(global_position + Vector2(0, -28))  # the blade turns it aside
		_parry(from_dir)
		return
	_cancel_build()
	_calm_t = 0.0
	if invisible:
		_set_invisible(false)  # getting hurt gives Purple away
	amount *= world.hostile_mult  # hit by a monster during its turn: its stats-menu damage multiplier
	amount *= maxf(0.2, 2.0 - Game.relic_mult("armor"))  # relic "armor" bonus (none in the game right now)
	amount *= Game.deal_mult(peer_id, "taken")
	if shield + armor > 0.0:
		amount = _soak(amount)
		if amount <= 0.0:
			iframes = 0.5
			hurt_flash = 0.12
			_sfx("clank", -2.0)
			return
	var lost := minf(hp, amount)
	hp -= amount
	lost_health()
	iframes = 0.8
	hurt_flash = 0.35
	knock += from_dir * 140.0
	_sfx("player_hit", 0.0)
	_shake(5.0)
	world.spawn_blood(global_position, from_dir, 6)
	if body_no > 1:
		wound_original(lost)
		if dead:
			return
	if hp <= 0.0:
		hp = 0.0
		if char_id == "purple" and _purple_survive():
			return
		_die()


## medkits restore 40% of max health
func heal_amount() -> int:
	return maxi(1, int(ceil(max_hp * 0.4)))


func heal(amount: int) -> void:
	heal_f(float(amount))


func heal_f(amount: float) -> void:
	hp = minf(max_hp, hp + amount * heal_mult())  # Famine halves it


## healing received: Famine halves it, Leech's malus stops it
func heal_mult() -> float:
	return world.heal_mult_at(global_position) * Game.deal_mult(peer_id, "heal")


## the medkit his button uses: a plain one if he has any ("" = none at all)
func medkit_at_hand() -> String:
	if Game.medkits_of(peer_id) > 0:
		return "medkit"
	var special := Game.specials(peer_id, "medkit")
	return "" if special.is_empty() else str(special[0])


## from the inventory, or straight from its button. A special one is good even at full health
func use_medkit(kind: String = medkit_at_hand()) -> void:
	var mix := Game.mix_of(kind)
	var why := ""
	if kind == "" or Game.item_count(peer_id, kind) <= 0:
		why = "NO MEDKIT"
	elif mix == "" and hp >= max_hp:
		why = "FULL HEALTH"
	elif mix == "" and heal_mult() <= 0.0:
		why = "NOTHING HEALS YOU"
	if why != "":
		world.say_to(self, why, Color(1.0, 0.6, 0.5))
		_sfx("denied", -6.0, 0.0)
		return
	Game.add_item(peer_id, kind, -1)
	var before := hp
	heal(heal_amount())
	var got: Array[String] = []
	if hp > before:
		got.append("+%d HP" % ceili(hp - before))
	if "p" in mix:
		armor = maxf(armor, PROTECTION)
		got.append("+%d SHIELD" % int(PROTECTION))
	if "c" in mix:
		creatine_t = DOSE_TIME
		got.append("+%d DAMAGE" % int(CREATINE))
	if "e" in mix:
		energy_t = DOSE_TIME
		got.append("+20% SPEED")
	world.sfx_from(self, "heal", 0.0, 0.0)
	world.say_to(self, "  ·  ".join(got), Color(0.5, 1.0, 0.6))


## a shield from the inventory: one at a time
func use_shield() -> void:
	if armor > 0.0 or Game.item_count(peer_id, "shield") <= 0:
		_sfx("denied", -6.0, 0.0)
		return
	Game.add_item(peer_id, "shield", -1)
	armor = Game.SHIELD_HP
	world.sfx_from(self, "levelup", -4.0, 0.3)
	world.say_to(self, "SHIELD  +%d" % int(armor), DroppedItem.COLORS["shield"])


## an overcharge cell from the inventory: one at a time
func use_overcharge() -> void:
	if over_t > 0.0 or Game.item_count(peer_id, "overcharge") <= 0:
		_sfx("denied", -6.0, 0.0)
		return
	Game.add_item(peer_id, "overcharge", -1)
	_overcharge(Game.OVERCHARGE_TIME)
	world.sfx_from(self, "levelup", -4.0, -0.2)
	world.say_to(self, "OVERCHARGE  +%d%% DAMAGE" % roundi(Game.OVERCHARGE * 100), DroppedItem.COLORS["overcharge"])


## `left`: seconds of it (0 = none)
func _overcharge(left: float) -> void:
	over_t = maxf(0.0, left)
	if over_t > 0.0:
		Game.overcharged[peer_id] = true
	else:
		Game.overcharged.erase(peer_id)


## ammo from the inventory, into a tool: the one picked there, or the one in hand
func use_ammo(i: int = weapon, kind: String = "ammo") -> void:
	if i >= GADGET:
		_load_gadget(i - GADGET, kind)
		return
	if i < 0 or i >= Game.level:
		return
	var n := loads(i, kind)
	if n <= 0:
		var why := "NOT ENOUGH AMMO"
		if i == 0 or not tool(i).has("cost"):
			why = "%s: NEEDS NO AMMO" % str(tool(i)["name"])
		elif stock[i] >= stock_max(i):
			why = "FULLY LOADED"
		elif ":" in kind and not takes_mix(i):
			why = "%s: PLAIN AMMO ONLY" % str(tool(i)["name"])
		world.say_to(self, why, Color(1.0, 0.6, 0.5))
		_sfx("denied", -6.0, 0.0)
		return
	Game.add_item(peer_id, kind, -n * int(tool(i)["cost"]))
	stock[i] += n
	fill_up(mixes[i], Game.mix_of(kind), n)
	_sfx("red_reload" if char_id == "red" else "reload", 0.0, 0.0)
	world.say_to(self, "%s  +%d" % [str(tool(i)["name"]), n], DroppedItem.COLORS["ammo"])


## something found, bought or picked up goes in the inventory
func take_item(kind: String, n: int = 1) -> void:
	Game.add_item(peer_id, kind, n)
	world.sfx_from(self, "heal", -8.0, 0.4)
	world.say_to(self, "%s  x%d" % [Game.kind_name(kind), Game.item_count(peer_id, kind)],
		Color(0.5, 1.0, 0.6) if kind == "medkit" else DroppedItem.tint(kind))


## Undying Fool: instead of dying, back at this area's subway station with half my health
func _undying() -> bool:
	if not Game.use_deal_charge(peer_id, "undying"):
		return false
	_purple_clear()
	body_no = 1
	invisible = false
	_cancel_build()
	_cancel_grenade()
	_end_pull()
	_dash_t = 0.0
	_saber_hold = -1.0
	_saber_pending = false
	_vanish_t = -1.0
	_vision_state = "idle"
	chan = 0.0
	velocity = Vector2.ZERO
	world.spawn_gibs(global_position, 6)
	global_position = world.station.arrival_point()
	hp = maxf(1.0, max_hp * 0.5)
	iframes = 2.0
	world.fx_ring(global_position, 20.0, 0.5, Color(1.0, 0.45, 0.35), true, self)
	world.say_to(self, "THE UNDYING FOOL RISES", Color(1.0, 0.6, 0.45))
	_sfx("portal", 0.0, -0.3)
	return true


## Second heart: a stim still running keeps him from dying, once
func _second_heart() -> bool:
	if stim_t <= 0.0 or not tool(1).has("heart"):
		return false
	stim_t = 0.0
	_rage(1.0)
	hp = maxf(1.0, max_hp * float(tool(1)["heart"]))
	iframes = 2.0
	world.fx_ring(global_position, 26.0, 0.5, Color(0.5, 1.0, 0.5), false, self)
	world.say_to(self, "SECOND HEART", Color(0.5, 1.0, 0.5))
	_sfx("stim", 0.0, -0.3)
	return true


## damage and attack speed multiplier (Game.deal_damage, _atk_mult); 1 = none
func _rage(mult: float) -> void:
	if mult > 1.0:
		Game.rage[peer_id] = mult
	else:
		Game.rage.erase(peer_id)


func _die() -> void:
	if _second_heart() or _undying():
		return
	_rage(1.0)
	_overcharge(0.0)
	_purple_clear()
	_drop_chain()
	invisible = false
	dead = true
	_die_visual()
	var boss := world.active_boss
	if boss and is_instance_valid(boss) and _fighting == boss.get_instance_id() and Game.run_time - _fight_from < Awards.QUICK:
		Net.award(peer_id, "dead_fast")
	if cheer_t > 0.0:
		Net.award(peer_id, "optimist")
	if not Net.online:
		world.spawn_gibs(global_position, 6)  # online you're only down: the gibs come if nobody revives you
	world.on_player_dead(self)


## host: a teammate got me back up
func revive(hp_frac: float) -> void:
	hp = maxf(1.0, max_hp * hp_frac)
	shield = 0.0
	armor = 0.0
	iframes = 1.5
	revive_progress = 0.0
	_revive_visual()
	_sfx("heal", 0.0, 0.0)


func _revive_visual() -> void:
	dead = false


## host: nobody revived me in time
func bleed_out() -> void:
	revive_progress = 0.0
	world.spawn_gibs(global_position, 6)
	world.spawn_blood(global_position, Vector2.ZERO, 12, false)


func _die_visual() -> void:
	dead = true
	_cancel_grenade()
	if self == world.player:
		Sfx.set_loop("chainsaw", false)
	_cancel_build()
	_end_pull()
	velocity = Vector2.ZERO


## visuals living in the shared glow layer go with the player
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in [_build_ring, _g_reticle, _g_cross, _revive_ring, _chan_ring]:
			if is_instance_valid(n):
				n.queue_free()


# ------------------------------------------------------------------ network
## a player's own sound (full volume for that player, positional for the others)
func _sfx(sound: String, vol: float = 0.0, pitch: float = 0.08) -> void:
	world.sfx_from(self, sound, vol, pitch)


## screen shake for whoever is this player
func _shake(amount: float) -> void:
	if self == world.player:
		world.add_shake(amount)
	world.emit(["shake_p", peer_id, amount])


func flash_muzzle() -> void:
	muzzle_t = 0.07


## host -> clients: everything needed to draw this player and fill its owner's HUD
## host: into the extraction pod, or the metro
func board(at: Vector2) -> void:
	aboard = true
	position = at
	velocity = Vector2.ZERO
	inp.interact = false
	inp.fire = false
	_drop_chain()
	collision_layer = 0
	Sfx.set_loop("chainsaw", false)


## host: out of the metro
func step_off(at: Vector2) -> void:
	aboard = false
	position = at
	collision_layer = 2
	iframes = maxf(iframes, 1.0)


## what the friends see of him. Rounded (to fractions a 32-bit float holds exactly), so that it changes less often:
## only what changes is sent
func net_state() -> Dictionary:
	var hook_pos = null
	if is_instance_valid(_hook) and (pulling or _hook.reeling() or _hook.swapping()):
		hook_pos = _hook.ground
	return {"gd": gadgets, "ci": craft_i, "ce": chain_ends, "cp": chain_head, "cb": chain_bonus, "id": peer_id, "c": char_id, "at": position.snappedf(0.0625), "a": aim.snappedf(0.0078125), "mv": _last_move.snappedf(0.0625),
		"w": weapon, "hp": ceilf(hp * 16.0) / 16.0, "dd": dead, "st": _round(stim_t), "if": _round(iframes),
		"sw": snappedf(_saw_t, 0.03125), "bd": building, "bp": snappedf(build_progress, 0.03125), "bx": _build_pos, "am": ammo, "sk": stock, "mx": mixes, "en": _round(energy_t), "co": _round(cheer_t), "cr": _round(creatine_t), "ov": _round(over_t),
		"rl": _round(reloading), "rlt": reload_total, "cd": tool_cd.map(_round), "cdt": tool_cd_total,
		"hk": hook_pos, "hf": _round(hurt_flash), "wf": wolf_count(),
		"sh": snappedf(shield, 0.0625), "ar": snappedf(armor, 0.0625), "bt": _round(boost_t), "rv": snappedf(revive_progress, 0.03125), "iv": invisible, "ab": aboard, "bn": body_no, "ch": snappedf(chan, 0.03125)}


## a time left: rounded up, so that it only reads 0 once it's over
static func _round(t: float) -> float:
	return ceilf(t * 8.0) / 8.0


## client: some of it changed. `which`: positions in net_state()
func merge_net_state(which: PackedByteArray, values: Array) -> void:
	if _net_keys.is_empty():
		_net_keys = net_state().keys()
	for i in which.size():
		_net[_net_keys[which[i]]] = values[i]
	if _net.size() == _net_keys.size():  # nothing is missing any more
		apply_net_state(_net)


func apply_net_state(d: Dictionary) -> void:
	_net_pos = d["at"]
	if not _has_net or position.distance_to(_net_pos) > 64.0:
		position = _net_pos  # first snapshot, or a teleport (mirror, subway)
	_has_net = true
	aim = d["a"]
	_net_move = d["mv"]
	_net_wolves = int(d.get("wf", 0))
	if int(d["w"]) != weapon and int(d["w"]) < Game.level:
		weapon = int(d["w"])
	gadgets = d["gd"]
	craft_i = int(d["ci"])
	chain_ends = d["ce"]
	chain_head = d["cp"]
	chain_bonus = float(d["cb"])
	hp = float(d["hp"])
	stim_t = float(d["st"])
	iframes = float(d["if"])
	_saw_t = float(d["sw"])
	building = bool(d["bd"])
	build_progress = float(d["bp"])
	_net_build_pos = d["bx"]
	var am: Array = d["am"]
	for i in mini(am.size(), ammo.size()):
		ammo[i] = int(am[i])
	var sk: Array = d["sk"]
	for i in mini(sk.size(), stock.size()):
		stock[i] = int(sk[i])
	mixes = d["mx"]
	energy_t = float(d["en"])
	cheer_t = float(d["co"])
	creatine_t = float(d["cr"])
	over_t = float(d["ov"])
	reloading = float(d["rl"])
	reload_total = float(d["rlt"])
	var cd: Array = d["cd"]
	var cdt: Array = d["cdt"]
	for i in mini(cd.size(), tool_cd.size()):
		tool_cd[i] = float(cd[i])
		tool_cd_total[i] = float(cdt[i])
	hurt_flash = float(d["hf"])
	shield = float(d["sh"])
	armor = float(d["ar"])
	boost_t = float(d["bt"])
	rope_to = d["hk"]
	revive_progress = float(d.get("rv", 0.0))
	aboard = bool(d.get("ab", false))
	invisible = bool(d.get("iv", false))
	body_no = int(d.get("bn", 1))
	chan = float(d.get("ch", 0.0))
	if bool(d["dd"]) and not dead:
		_die_visual()
	elif not bool(d["dd"]) and dead:
		_revive_visual()


## client: follow the host's copy smoothly and redraw from the synced state
func _puppet_tick(delta: float) -> void:
	position = position.lerp(_net_pos, minf(1.0, delta * 15.0))
	if dead:
		rope_to = null
		return
	# channelling ring for the occultist
	if building:
		if not is_instance_valid(_build_ring):
			_build_ring = Ring.new()
			_build_ring.radius = 10.0
			_build_ring.color = Color(0.8, 0.55, 1.0)
			_build_ring.manual = true
			world.glow.add_child(_build_ring)
		_build_ring.global_position = _net_build_pos
		_build_ring.progress = build_progress
	elif is_instance_valid(_build_ring):
		_build_ring.queue_free()
	if is_local():
		_point(delta, inp.move)
	else:
		look = aim
	_pick_auto(delta)
	# my own grenade reticle / sniper crosshair is drawn locally (my input never leaves this machine for that)
	var sniper: bool = current().get("sniper", false)
	if is_local() and (str(current()["kind"]) == "grenade" or sniper):
		if inp.fire and tool_cd[weapon] <= 0.0 and reloading <= 0.0:
			_g_hold += delta
			if _g_hold >= GRENADE_TAP:
				if sniper:
					_show_crosshair(_sniper_target(inp.stick))
				else:
					_show_reticle(_grenade_target(inp.stick), float(current()["radius"]))
		else:
			_cancel_grenade()
	_animate(delta, _net_move)


# ------------------------------------------------------------------ visuals
func _animate(delta: float, move: Vector2) -> void:
	if move.length() > 0.1 and not building:
		var rate := 16.0 if stim_t > 0.0 or boost_t > 0.0 or inp.sprint else 10.0
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 3.0 / rate
			if world.is_displayed():  # footsteps are made locally on every machine
				if self == world.player:
					Sfx.play("step", -10.0, 0.2)
				else:
					Sfx.play_at("step", global_position, -10.0, 0.2)
	# chainsaw: the blade sweeps left-right in front while it runs (engine loop while held)
	if self == world.player and world.is_displayed():
		Sfx.set_loop("chainsaw", _saw_t > 0.0 and not dead, -4.0)
	if _saw_t > 0.0:
		_saw_t -= delta
		_saw_phase += delta * 9.0
	else:
		_saw_phase = 0.0
	saw_angle = _saw_offset()
	muzzle_t -= delta


## the sniper's red crosshair on the floor (View3D draws it)
class Crosshair:
	extends Node2D
