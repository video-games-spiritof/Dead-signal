extends Node
## Global run state, weapon table, XP/levels, settings and the rebindable input map.

signal xp_changed
signal leveled_up(new_level: int)
signal message(text: String, color: Color)

## XP needed to reach level index+1 (level 1 is free).
const XP_LEVELS: Array[int] = [0, 8, 24, 50]
const MAX_LEVEL := 4

## Red's weapons, one unlocked per level (Game.level >= index + 1). "icon" = column in weapons.png.
## spread = half-angle in degrees (dispersion grows with distance). 
## Every tool but the first of each character runs on ammo: "cost" = units of it for one use, "load" = uses
## put in at a time (three loads at most), "start" = uses it comes with (plus a full magazine).
const WEAPONS: Array[Dictionary] = [
	{"name": "PISTOL", "icon": 0, "kind": "gun", "dmg": 4.0, "interval": 0.6, "spread": 1.5, "pellets": 1,
		"mag": 12, "reload": 0.9, "speed": 520.0, "life": 0.6, "knock": 40.0,
		"sfx": "red_pistol", "shake": 1.0, "noise": 220.0},
	{"name": "SHOTGUN", "cost": 1, "load": 8, "start": 8, "icon": 1, "kind": "gun", "dmg": 2.0, "interval": 0.8, "spread": 24.0, "pellets": 7,
		"mag": 4, "reload": 1.3, "speed": 430.0, "life": 0.32, "knock": 70.0,
		"sfx": "shotgun", "shake": 3.5, "noise": 300.0},
	{"name": "GRAPPLE", "cost": 2, "load": 5, "start": 5, "icon": 2, "kind": "hook", "interval": 0.9, "range": 230.0, "speed": 620.0,
		"pull": 430.0, "dmg": 2.0, "stun": 0.5, "sfx": "zip", "shake": 0.5, "noise": 60.0},
	{"name": "GRENADE", "cost": 3, "load": 3, "start": 2, "icon": 3, "kind": "grenade", "dmg": 10.0, "interval": 0.4, "mag": 1, "reload": 2.2,
		"range": 130.0, "fuse": 1.0, "radius": 56.0, "sfx": "throw", "shake": 0.5, "noise": 120.0},
]

## Green: close combat. "utility" tools (stim, aspiration) hand back the last attack tool after use.
const GREEN_TOOLS: Array[Dictionary] = [
	{"name": "CHAINSAW", "icon": 4, "kind": "chainsaw", "dmg": 4.4, "interval": 0.4, "range": 22.0,
		"arc": 60.0, "knock": 0.0, "stun": 0.0, "sfx": "chainsaw", "shake": 0.6, "noise": 200.0},
	{"name": "STIM PACK", "cost": 5, "load": 2, "start": 2, "icon": 5, "kind": "stim", "utility": true, "interval": 20.0, "duration": 10.0,
		"regen_every": 1.5, "sfx": "stim", "noise": 0.0},
	{"name": "SHOCK BURST", "cost": 2, "load": 4, "start": 4, "icon": 6, "kind": "burst", "interval": 3.0, "radius": 40.0, "dmg": 8.0,
		"knock": 180.0, "stun": 0.4, "dash": 340.0, "dash_time": 0.22, "sfx": "slam", "shake": 4.0, "noise": 200.0},
	{"name": "ASPIRATION", "cost": 3, "load": 3, "start": 3, "icon": 7, "kind": "vacuum", "utility": true, "interval": 10.0, "radius": 110.0,
		"stun": 0.7, "sfx": "vacuum", "shake": 2.0, "noise": 150.0},
]

## White: builder. kind "build" = channel for build_time seconds standing still (max 0 = no limit),
## kind "place" = instant. Mirrors replace the oldest one when over the limit.
const WHITE_TOOLS: Array[Dictionary] = [
	{"name": "CYBER WOLF", "icon": 12, "kind": "summon", "what": "wolf", "interval": 6.0,
		"hp_frac": 0.5, "dmg": 2.0, "pups": 0, "sfx": "summon", "noise": 0.0},
	{"name": "MINE", "cost": 3, "load": 3, "start": 3, "icon": 13, "kind": "build", "what": "mine", "build_time": 3.0, "max": 5, "replace": true,
		"interval": 0.5, "dmg": 2.0, "blast": 30.0, "slow_time": 4.0, "sfx": "place", "noise": 0.0},
	{"name": "TURRET", "cost": 5, "load": 2, "start": 2, "icon": 14, "kind": "build", "what": "turret", "build_time": 3.0, "max": 3, "replace": true,
		"interval": 0.5, "hp": 8.0, "rounds": 12, "reload_time": 2.0, "dmg": 1.0, "sfx": "place", "noise": 0.0},
	{"name": "MIRROR", "cost": 4, "load": 2, "start": 2, "icon": 11, "kind": "place", "what": "mirror", "max": 2, "replace": true,
		"interval": 1.5, "sfx": "portal", "noise": 0.0},
]

## Purple (unlocked by beating Purple in the Dormitory vault): a masked assassin.
## - Saber: tap to slash in an arc; hold up to 3 s, release to dash toward the aim (1 / 2 / 3 s of
##   charge = short / medium / long) and slash at the end.
## - Clone: summons a body and takes control of it (Player._purple_*). Pressing it again switches
##   between bodies (I, II, III); only the original (I) can summon. If I dies, every clone dies.
##   I takes half of what a clone loses.
## - Vanish: 1 s standing still, then invisible (monsters lose you) until you move or get hurt;
##   if you have a clone, control passes to the next body.
const PURPLE_TOOLS: Array[Dictionary] = [
	{"name": "KATANA", "icon": 15, "kind": "saber", "dmg": 8.0, "interval": 1.0, "range": 32.0, "arc": 120.0,
		"knock": 60.0, "charge_max": 3.0, "dashes": [70.0, 120.0, 170.0], "charged_mult": 1.0,
		"sfx": "swing", "shake": 1.0, "noise": 60.0},
	{"name": "CLONE", "cost": 5, "load": 2, "start": 2, "icon": 16, "kind": "clone", "interval": 12.0, "max": 1,
		"sfx": "portal", "noise": 0.0},
	{"name": "VANISH", "cost": 3, "load": 3, "start": 3, "icon": 17, "kind": "vanish", "utility": true, "interval": 4.0, "channel": 1.0,
		"sfx": "zip", "noise": 0.0},
	{"name": "VISION", "cost": 5, "load": 2, "start": 2, "icon": 19, "kind": "vision", "interval": 0.0, "hold": 3.0, "max_time": 10.0,
		"replay_speed": 2.0, "noise": 0.0},
]

## Gold (unlocked at the memorial of the Extraction Site): a craftsman who keeps the others standing.
## - Chain: flies straight and links to the first monster (damage every second) or ally (more and more damage
##   dealt) it meets, until it's thrown again, too long or out of sight (Player._tick_chain).
## - "craft" tools are paid with the credits saved between runs ("credits"), not with ammo: stand still and hold.
##   The last one makes a gadget (GADGETS) for an ally in front of him, or for himself; Reload changes which.
const GOLD_TOOLS: Array[Dictionary] = [
	{"name": "CHAIN", "icon": 21, "kind": "chain", "dmg": 6.0, "interval": 0.7, "range": 200.0, "speed": 700.0, "links": 1,
		"rate": 0.01, "most": 0.2, "sfx": "throw", "noise": 60.0},
	{"name": "MEDKIT", "icon": 22, "kind": "craft", "what": "medkit", "credits": 10, "n": 1, "build_time": 1.5, "interval": 0.4,
		"sfx": "place", "noise": 0.0},
	{"name": "AMMO", "icon": 23, "kind": "craft", "what": "ammo", "credits": 10, "n": 10, "build_time": 1.5, "interval": 0.4,
		"sfx": "place", "noise": 0.0},
	{"name": "FORGE", "icon": 24, "kind": "craft", "what": "gadget", "credits": 30, "build_time": 2.5, "interval": 0.6,
		"sfx": "place", "noise": 0.0},
]
## What Gold's forge makes: one more weapon for whoever gets it, loaded from the inventory like the others.
## "most": what it holds; "ammo": what one bullet or charge costs, and "load" how many go in at once
const GADGETS: Dictionary = {
	"drone": {"name": "DRONE", "icon": 25, "most": 50, "load": 50, "ammo": 1, "dmg": 2.0, "every": 0.35, "range": 170.0},
	"stasis": {"name": "STASIS MODULE", "icon": 26, "most": 3, "load": 1, "ammo": 10, "time": 3.0, "radius": 110.0},
}

## Skill upgrades, won at the slot machine; a tool takes two at most.
## "set" overrides the tool's stats (Player.tool()); flags are read by the code using the tool.
const UPGRADES: Dictionary = {
	"red": [
		{"desc": "Becomes the Eagle, a sniper rifle: 5x damage. Hold fire to aim a red crosshair: perfect accuracy, +50% damage.",
			"set": {"name": "EAGLE", "icon": 18, "sniper": true, "dmg": 20.0, "interval": 0.9, "spread": 2.0, "mag": 5,
				"reload": 1.8, "speed": 900.0, "life": 0.45, "knock": 80.0, "sfx": "sniper", "shake": 3.0,
				"noise": 320.0}},
		{"desc": "Leaves a trail of fire in the middle of the blast for 3 s.",
			"set": {"name": "FIRE SHOTGUN", "fire_trail": true}},
		{"desc": "A successful grapple gives 3 s of x2 speed and fire rate.",
			"set": {"name": "GRAPPLE+", "haste": 3.0}},
		{"desc": "Explodes again in 3 smaller blasts around the first one.",
			"set": {"name": "CLUSTER GRENADE", "cluster": true}},
	],
	"green": [
		{"desc": "Each kill heals you by 2 HP.",
			"set": {"name": "CHAINSAW+", "heal_on_kill": 2}},
		{"desc": "Also 1 s of invincibility, then a shield of 25% of your health.",
			"set": {"name": "STIM PACK+", "invuln": 1.0, "shield": 0.25}},
		{"desc": "3 electric bolts circle you for 5 s, hurting and slowing monsters.",
			"set": {"name": "SHOCK BURST+", "bolts": 5.0}},
		{"desc": "Leaves a circle of flames as wide as the pull.",
			"set": {"name": "ASPIRATION+", "flames": 4.0}},
	],
	"white": [
		{"desc": "The wolf gets your full health and bites harder; 2 small wolves follow it.",
			"set": {"name": "WOLF PACK", "hp_frac": 1.0, "dmg": 4.0, "pups": 2}},
		{"desc": "Pops out of the ground and runs at monsters nearby to explode.",
			"set": {"name": "SEEKER MINE", "seek": true}},
		{"desc": "24 rounds, and it heals the allies around it: 1 HP every 4 s.",
			"set": {"name": "MEDIC TURRET", "rounds": 24, "heal_radius": 96.0}},
		{"desc": "Allies going through get +30% speed and attack speed for 5 s; monsters get -30%.",
			"set": {"name": "MIRROR+", "haste": true}},
	],
	"purple": [
		{"desc": "A charged slash deals x3 and leaves a smoke cloud for 3 s that hides you.",
			"set": {"name": "DEADLY SMOKE", "charged_mult": 3.0, "smoke": 3.0}},
		{"desc": "A second clone: up to three bodies (I, II, III).",
			"set": {"name": "CLONE+", "max": 2}},
		{"desc": "Health slowly comes back while unseen.",
			"set": {"name": "VANISH+", "regen": 0.5}},
		{"desc": "Each monster killed during a Vision replay gives +1% katana attack speed for the rest of the run (no limit).",
			"set": {"name": "MASTER OF SPEED", "learn_speed": true}},
	],
	"gold": [
		{"desc": "Twice the damage, and a chained ally grows stronger twice as fast, up to +30% damage.",
			"set": {"name": "GOLDEN CHAIN", "dmg": 12.0, "rate": 0.02, "most": 0.3}},
		{"desc": "Makes medkits that also give a shield of 10 HP.",
			"set": {"name": "PROTECTIVE MEDKIT", "protective": true}},
		{"desc": "Each attack of a weapon loaded with it also makes a small explosion: 4 damage.",
			"set": {"name": "EXPLOSIVE AMMO", "explosive": true}},
		{"desc": "What he forges holds twice as much: 100 bullets, or 6 charges.",
			"set": {"name": "BIGGER MAGAZINE", "double": true}},
	],
}

## Side-grades: other versions of an upgrade, bought for good in the shop (`sides`: indices in these lists).
## Same format as UPGRADES; two rows of one per tool. A "pick" (what `upgrades` holds) is a tool (0-3) for its
## upgrade, or SIDE + the side-grade's index: pick % SIDE is always the tool.
const SIDE := 4
const SIDE_GRADES: Dictionary = {
	"red": [
		{"desc": "Fast automatic fire. Light bullets that spread with distance.",
			"set": {"name": "MACHINE GUN", "icon": 20, "dmg": 2.0, "interval": 0.09, "spread": 6.0, "mag": 30,
				"reload": 1.5, "knock": 12.0, "sfx": "machinegun", "shake": 0.5, "noise": 260.0}},
		{"desc": "Blows monsters away. Thrown against a wall: 6 damage and stunned for 1.5 s.",
			"set": {"name": "BREACHER", "knock": 130.0, "slam": true}},
		{"desc": "Pulls the monster to you, stunned for 3 s. You still fly to walls, objects and bosses.",
			"set": {"name": "HARPOON", "harpoon": true, "stun": 3.0}},
		{"desc": "Sticks to the first monster or boss it touches, pulls the others to it, then explodes.",
			"set": {"name": "VORTEX GRENADE", "vortex": 90.0}},
		{"desc": "Bullets bounce off walls twice, and hit 50% harder after each bounce.",
			"set": {"name": "RICOCHET", "bounce": 2}},
		{"desc": "Fires 2 shells at once, then takes longer to fire again.",
			"set": {"name": "DOUBLE BARREL", "shells": 2, "interval": 1.3, "shake": 6.0}},
		{"desc": "You and the monster you hook trade places. You still fly to walls, objects and bosses.",
			"set": {"name": "SWAP", "swap": true}},
		{"desc": "The explosion leaves a circle of flames for 4 s.",
			"set": {"name": "NAPALM GRENADE", "napalm": 4.0}},
	],
	"green": [
		{"desc": "Each swing throws a cutting wave ahead: 3 damage to everything on its way.",
			"set": {"name": "CLEAVE WAVES", "waves": 3.0}},
		{"desc": "+50% damage and attack speed while it lasts.",
			"set": {"name": "RAGE", "rage": 0.5}},
		{"desc": "Monsters hit are dragged backwards with you, and move at half speed for 3 s.",
			"set": {"name": "HELL'S CLAW", "claw": 3.0}},
		{"desc": "Everything around you, bosses included, takes +30% damage from the whole team for 4 s.",
			"set": {"name": "EXPOSED", "expose": 4.0}},
		{"desc": "Damage climbs up to x2.5 while you stay on the same target.",
			"set": {"name": "GRINDER", "grind": 2.5}},
		{"desc": "If you'd die while it's active, it ends and you come back at 30% health.",
			"set": {"name": "SECOND HEART", "heart": 0.3}},
		{"desc": "The dash backwards ends with 5 HP back.",
			"set": {"name": "NEW BLOOD", "new_blood": 5}},
		{"desc": "2 points of shield per monster pulled, up to 16.",
			"set": {"name": "MEAT SHIELD", "meat": 16}},
	],
	"white": [
		{"desc": "One big wolf with twice your health that bites for 6. Monsters go for it first.",
			"set": {"name": "ALPHA", "alpha": true, "hp_frac": 2.0, "dmg": 6.0}},
		{"desc": "A mine that kills leaves 10 ammo behind.",
			"set": {"name": "GOODBYE GIFT", "gift": 10}},
		{"desc": "Every 4 s, also fires a bomb that leaves a circle on the ground for 3 s: monsters in it move 40% slower.",
			"set": {"name": "SECOND SHOT", "bomb": 4.0}},
		{"desc": "A third mirror: they make a loop, 1 to 2 to 3 to 1.",
			"set": {"name": "THREE MIRRORS", "max": 3}},
		{"desc": "Explodes when it's killed: 12 damage.",
			"set": {"name": "MARTYR", "martyr": 12.0}},
		{"desc": "The explosion leaves a small fire for 4 s: 2 damage a second, and monsters in it move 40% slower.",
			"set": {"name": "STICKY FIRE", "napalm": 4.0}},
		{"desc": "Short range, but its arc hits 3 monsters at once.",
			"set": {"name": "TESLA", "tesla": 3, "dmg": 2.0}},
		{"desc": "Every 15 s, a small wolf comes out of the last mirror placed and hunts. One at a time.",
			"set": {"name": "UNEXPECTED HELP", "help": 15.0}},
	],
	"purple": [
		{"desc": "A hit blocked in the defensive stance is sent back, and your next slash that lands sends a shockwave through monsters.",
			"set": {"name": "PARRY", "parry": 8.0}},
		{"desc": "A clone explodes when it's killed: 12 damage.",
			"set": {"name": "HIDDEN FUSE", "blast": 12.0}},
		{"desc": "Walk unseen at half speed. The slash that breaks it deals x3.",
			"set": {"name": "AMBUSH", "ambush": true}},
		{"desc": "Each monster killed during a Vision replay gives +1 katana damage for the rest of the run (no limit).",
			"set": {"name": "MASTER OF STRENGTH", "learn_strength": true}},
		{"desc": "When a dash's slash kills nothing, you're back where it started.",
			"set": {"name": "ILLUSION", "illusion": true}},
		{"desc": "Switching bodies sends a shockwave between them all: 8 damage to every monster on its way (every 4 s).",
			"set": {"name": "CROSSING", "crossing": 4.0}},
		{"desc": "When you reappear, monsters nearby flee for 3 s.",
			"set": {"name": "DREAD", "dread": 3.0}},
		{"desc": "Each monster killed during a Vision replay gives +1 max health for the rest of the run (no limit).",
			"set": {"name": "MASTER OF VITALITY", "learn_vitality": true}},
	],
	"gold": [
		{"desc": "A chained monster hits the others twice as hard, and takes no damage from the chain.",
			"set": {"name": "DOMINATION", "dominate": true}},
		{"desc": "Makes medkits that also give +8 damage per attack for 10 s.",
			"set": {"name": "CREATINE MEDKIT", "creatine": true}},
		{"desc": "Each attack of a weapon loaded with it also slows by 20%, up to 80%.",
			"set": {"name": "CRIPPLING AMMO", "crippling": true}},
		{"desc": "Every 4 s, drones also fire a net that stuns for 2 s. Stasis deals 2 damage a second to what it holds.",
			"set": {"name": "DIAMOND NEURONS", "neurons": 2.0}},
		{"desc": "The chain jumps on to 2 more monsters or allies near the first one.",
			"set": {"name": "FORKED CHAIN", "links": 3}},
		{"desc": "Makes medkits that also give +20% speed and attack speed for 10 s.",
			"set": {"name": "ENERGIZING MEDKIT", "energizing": true}},
		{"desc": "Each attack of a weapon loaded with it also poisons: 2 damage a second, up to 15.",
			"set": {"name": "POISONOUS AMMO", "poisonous": true}},
		{"desc": "The forge costs 10 credits instead of 30.",
			"set": {"name": "FIRST PRINCIPLES", "credits": 10}},
	],
}
## picks that can't go together on one tool
const CLASHES: Dictionary = {
	"red": [[0, 4]],  # Eagle, machine gun
}
const TOOL_PICKS := 2  ## upgrades and side-grades a tool can take in a run

## Playable characters. "ability" is what the Reload button does ("reload" for the gunner, nothing otherwise).
const CHARACTERS: Dictionary = {
	"red": {"name": "ENGINEER", "color": Color(0.85, 0.35, 0.2), "hp": 20, "speed": 82.0,
		"ability": "reload", "texture": "res://assets/icons/hero_red.png"},
	"green": {"name": "BRUISER", "color": Color(0.4, 0.85, 0.3), "hp": 25, "speed": 82.0,
		"ability": "", "texture": "res://assets/icons/hero_green.png"},
	"white": {"name": "OCCULTIST", "color": Color(0.85, 0.8, 1.0), "hp": 15, "speed": 82.0,
		"ability": "", "texture": "res://assets/icons/hero_white.png"},
	"purple": {"name": "PURPLE", "color": Color(0.7, 0.35, 1.0), "hp": 15, "speed": 94.3,
		"ability": "", "texture": "res://assets/icons/hero_purple.png"},
	"gold": {"name": "GOLD", "color": Color(1.0, 0.75, 0.3), "hp": 20, "speed": 82.0,
		"ability": "", "texture": "res://assets/icons/hero_gold.png"},
}
const CHARACTER_ORDER: Array[String] = ["red", "green", "white", "purple", "gold"]


## the characters this machine can pick: Red, then whoever has been beaten
func playable_characters() -> Array[String]:
	return CHARACTER_ORDER.filter(is_unlocked)


func is_unlocked(c: String) -> bool:
	if c == "purple":
		return purple_unlocked
	if c == "gold":
		return gold_unlocked
	return not RIVALS.has(c) or rivals[c] & BEATEN != 0

## Areas, reached by subway. Each is its own scene (a World with `area` set), built
## on the first visit and kept in memory afterwards (dead monsters stay dead).
## Layouts: ShipMaps. "floor" = room floor tiles (World.tiles, drawn by View3D),
## "lamps" = lamp colours, "boss" = boss kind ("" = none).
## Optional: "corridor" = corridor tile (default: metal grating).
const AREAS: Dictionary = {
	"dormitory": {"name": "DORMITORY", "scene": "res://scenes/dormitory.tscn", "boss": "meatbag",
		"floor": [0], "corridor": 0,
		"lamps": [Color(1.0, 0.85, 0.6), Color(1.0, 0.25, 0.2)]},
	"laboratory": {"name": "LABORATORY", "scene": "res://scenes/laboratory.tscn", "boss": "banshee",
		"floor": [13], "corridor": 13,
		"lamps": [Color(0.5, 1.0, 0.6), Color(0.85, 0.95, 1.0)]},
	"prison": {"name": "PRISON", "scene": "res://scenes/prison.tscn", "boss": "prisoner",
		"floor": [12], "corridor": 12,
		"lamps": [Color(0.7, 0.8, 1.0), Color(1.0, 0.25, 0.2)]},
	"cantina": {"name": "CANTINA", "scene": "res://scenes/cantina.tscn", "boss": "ravener",
		"floor": [11], "corridor": 11,
		"lamps": [Color(1.0, 0.75, 0.45)]},
	"junkyard": {"name": "JUNKYARD", "scene": "res://scenes/junkyard.tscn", "boss": "foreman",
		"floor": [15], "corridor": 15,
		"lamps": [Color(1.0, 0.7, 0.35), Color(0.95, 0.85, 0.6)]},
	"bridge": {"name": "BRIDGE", "scene": "res://scenes/bridge.tscn", "boss": "queen",
		"floor": [16], "corridor": 16,
		"lamps": [Color(0.5, 0.7, 1.0), Color(0.8, 0.4, 1.0)]},
	"asylum": {"name": "ASYLUM", "scene": "res://scenes/asylum.tscn", "boss": "doctor",
		"floor": [17], "corridor": 17,
		"lamps": [Color(1.0, 0.74, 0.38), Color(1.0, 0.80, 0.50), Color(1.0, 0.30, 0.16)]},
	"crypt": {"name": "CRYPT", "scene": "res://scenes/crypt.tscn", "boss": "lich",
		"floor": [18], "corridor": 18,
		"lamps": [Color(1.0, 0.6, 0.3), Color(0.6, 0.4, 1.0)]},
	"city": {"name": "EXTRACTION SITE", "scene": "res://scenes/city.tscn", "boss": "",
		"floor": [12], "corridor": 12,
		"lamps": [Color(1.0, 0.85, 0.6), Color(0.75, 0.85, 1.0)]},
}
## the areas with a computer (and a boss, a relic...): all but the city, where runs end
const AREA_ORDER: Array[String] = ["dormitory", "laboratory", "prison", "cantina", "junkyard", "bridge",
	"asylum", "crypt"]

## Subway network: from the Dormitory to the Cantina, where it forks in two:
## Prison - Bridge - Junkyard, and Laboratory - Asylum - Crypt. Both lines end at the Extraction Site.
## You can only ride to a station directly linked to the one you're at.
const SUBWAY_LINES: Array[Dictionary] = [
	{"name": "LINE A", "color": Color(0.95, 0.55, 0.15),
		"stops": ["dormitory", "cantina", "prison", "bridge", "junkyard", "city"]},
	{"name": "LINE B", "color": Color(0.7, 0.4, 0.95), "stops": ["cantina", "laboratory", "asylum", "crypt", "city"]},
]
## where each station sits on the subway map (screen pixels, 640x360)
const STATION_POS: Dictionary = {
	"dormitory": Vector2(80, 184), "cantina": Vector2(190, 184),
	"prison": Vector2(280, 108), "bridge": Vector2(380, 108), "junkyard": Vector2(480, 108),
	"laboratory": Vector2(280, 260), "asylum": Vector2(380, 260), "crypt": Vector2(480, 260), "city": Vector2(564, 184),
}


## stations one ride away from `id`
func subway_links(id: String) -> Array[String]:
	var out: Array[String] = []
	for line in SUBWAY_LINES:
		var stops: Array = line["stops"]
		var i := stops.find(id)
		if i < 0:
			continue
		for j in [i - 1, i + 1]:
			if j >= 0 and j < stops.size() and not (stops[j] in out):
				out.append(stops[j])
	return out


## The Death: one unkillable reaper roaming the facility. It starts away from the Dormitory and the
## Cantina, and every DEATH_HOP seconds it moves on to a station next to its own (host-owned).
const DEATH_HOP := 120.0
const DEATH_WARN := 3.0  ## it gathers black smoke this long before it leaves an area
var death_area := ""
var death_prev := ""  ## the area it just left: it doesn't turn straight back unless it must
var death_t := 0.0
var death_suspended := false  ## the pale rider's fight is on: the roaming Death is away


## host: the Death is about to move on (it shows it: World / Reaper)
func death_leaving_soon() -> bool:
	return not death_suspended and death_t >= DEATH_HOP - DEATH_WARN and marked_area() != death_area


## where a living player under Marked Soul's malus is ("" = nobody's marked, or out of its reach in the city)
func marked_area() -> String:
	for peer in deals:
		if deal_flag(peer, "marked"):
			if not Net.online:
				return current_area if current_area != "city" else ""
			var p: Dictionary = Net.players.get(peer, {})
			if not p.is_empty() and not bool(p["dead"]) and str(p["area"]) != "city":
				return str(p["area"])
	return ""


## subway rides between two stations
func _rides(from: String, to: String) -> int:
	var seen := {from: 0}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var a: String = queue.pop_front()
		if a == to:
			return seen[a]
		for b in subway_links(a):
			if not seen.has(b) and b != "city":
				seen[b] = int(seen[a]) + 1
				queue.append(b)
	return 99


## host: called once per frame while a run is being played
func tick_death(delta: float) -> void:
	if death_suspended:
		return
	death_t += delta
	if death_t < DEATH_HOP:
		return
	death_t = 0.0
	var links := subway_links(death_area)
	links.erase("city")  # it never leaves the facility
	var prey := marked_area()
	if prey != "":  # it comes for the marked player, and stays with them
		if prey != death_area:
			links.sort_custom(func(a: String, b: String) -> bool: return _rides(a, prey) < _rides(b, prey))
			death_prev = death_area
			death_area = links[0]
		return
	if links.size() > 1:
		links.erase(death_prev)  # it moves on along the line instead of bouncing back
	if not links.is_empty():
		death_prev = death_area
		death_area = links[randi() % links.size()]


## Devil deals, offered by the merchants (see merchant.gd): one in the
## Dormitory, the Prison and the Asylum (ShipMaps), one deal per player with each.
## A deal's malus ("m") applies until any boss dies, then its bonus ("b") until the end of the run.
## Numbers are multipliers read by deal_mult(), true values are flags read by deal_flag().
##   hp / speed / dmg / atk: as named; taken: damage taken; cd: tool cooldowns; boss_dmg: damage to bosses
##   heal: healing received; noise: how far your noise carries; sprint: scales sprint's extra speed
## "team": the malus hits the whole team (once, however many players took it).
##   credits: what a won run pays
## "n": charges the bonus starts with.
## "perk": only offered to those who bought this contract in the shop (PERKS).
const DEALS: Dictionary = {
	"titans": {"name": "HUNTER OF TITANS", "type": "STATS", "team": true,
		"malus": "Boss cooldowns -40%", "bonus": "+20% damage to bosses",
		"m": {"boss_haste": true}, "b": {"boss_dmg": 1.2}},
	"protein": {"name": "PROTEIN SHAKE", "type": "STATS",
		"malus": "You take +40% damage", "bonus": "+20% max health",
		"m": {"taken": 1.4}, "b": {"hp": 1.2}},
	"boots": {"name": "LEAD BOOTS", "type": "STATS",
		"malus": "-20% move speed", "bonus": "+15% damage",
		"m": {"speed": 0.8}, "b": {"dmg": 1.15}},
	"blade": {"name": "BLUNT BLADE", "type": "STATS",
		"malus": "-30% damage", "bonus": "+10% move speed",
		"m": {"dmg": 0.7}, "b": {"speed": 1.1}},
	"trigger": {"name": "RUSTY TRIGGER", "type": "STATS",
		"malus": "Your tools' cooldowns +40%", "bonus": "+15% attack speed",
		"m": {"cd": 1.4}, "b": {"atk": 1.15}},
	"undying": {"name": "UNDYING FOOL", "type": "SKILL", "n": 2,
		"malus": "You are limited to 1 health", "bonus": "When you die, you come back at the subway with half your health (twice)",
		"m": {"one_hp": true}, "b": {}},
	"blind": {"name": "BLIND FAITH", "type": "SKILL",
		"malus": "No map and no locator", "bonus": "Monsters near you always show on the map",
		"m": {"no_map": true}, "b": {"radar": true}},
	"loud": {"name": "LOUD MOUTH", "type": "SKILL",
		"malus": "Your noise carries twice as far", "bonus": "Your attacks make no noise",
		"m": {"noise": 2.0}, "b": {"noise": 0.0}},
	"marked": {"name": "MARKED SOUL", "type": "SKILL", "team": true,
		"malus": "The Death always knows where you are", "bonus": "The Death ignores you, unless you attack it",
		"m": {"marked": true}, "b": {"death_ignores": true}},
	"leech": {"name": "LEECH", "type": "SKILL",
		"malus": "Nothing heals you", "bonus": "Every 10th kill heals 1 health",
		"m": {"heal": 0.0}, "b": {"leech": true}},
	"ankle": {"name": "BROKEN ANKLE", "type": "SKILL",
		"malus": "You can't sprint", "bonus": "Sprint is x1.8 instead of x1.5",
		"m": {"sprint": 0.0}, "b": {"sprint": 1.6}},
	"cannon": {"name": "GLASS CANNON", "type": "STATS", "perk": "deal:cannon",
		"malus": "-50% max health", "bonus": "+30% damage",
		"m": {"hp": 0.5}, "b": {"dmg": 1.3}},
	"blood": {"name": "BLOOD MONEY", "type": "STATS", "perk": "deal:blood",
		"malus": "You take +25% damage", "bonus": "+50% credits if you win the run",
		"m": {"taken": 1.25}, "b": {"credits": 1.5}},
}


## product of a stat over this player's deals (1.0 = no effect)
func deal_mult(peer: int, stat: String) -> float:
	var m := 1.0
	for d: Dictionary in deals.get(peer, []):
		m *= float((DEALS[d["id"]]["b" if d["on"] else "m"] as Dictionary).get(stat, 1.0))
	return m


func deal_flag(peer: int, flag: String) -> bool:
	for d: Dictionary in deals.get(peer, []):
		if (DEALS[d["id"]]["b" if d["on"] else "m"] as Dictionary).has(flag):
			return true
	return false




## damage dealt to monsters by this player (0 = nobody in particular)
func deal_damage(peer: int, to_boss: bool) -> float:
	var m := float(rage.get(peer, 1.0)) * (1.0 + float(chained.get(peer, 0.0)) + (OVERCHARGE if overcharged.has(peer) else 0.0))
	if not deals.has(peer):
		return m
	return m * deal_mult(peer, "dmg") * (deal_mult(peer, "boss_dmg") if to_boss else 1.0)


## how fast boss cooldowns run (Hunter of Titans: -40% while anyone's malus is on)
func boss_cd_rate() -> float:
	for peer in deals:
		if deal_flag(peer, "boss_haste"):
			return 1.0 / 0.6
	return 1.0


func pending_deal(peer: int) -> Dictionary:
	for d: Dictionary in deals.get(peer, []):
		if not d["on"]:
			return d
	return {}


## this player already made a deal with the merchant of `area`
func dealt_in(peer: int, area: String) -> bool:
	return (deals.get(peer, []) as Array).any(func(d: Dictionary) -> bool: return d["area"] == area)


## seconds before the malus of a deal turns into its bonus (run time: menus and rides don't count offline)
const MALUS_TIME := 120.0


func malus_left(peer: int) -> float:
	var d := pending_deal(peer)
	return 0.0 if d.is_empty() else maxf(0.0, float(d["until"]) - run_time)


## Loyal customer (shop): the first deal of a run has no malus
func deal_is_free(peer: int) -> bool:
	return "loyal" in perks_of(peer) and (deals.get(peer, []) as Array).is_empty()


## why the merchant of `area` won't deal with this player ("" = he will)
func deal_refusal(peer: int, area: String) -> String:
	if dealt_in(peer, area):
		return "Our business is done."
	if not pending_deal(peer).is_empty():
		return "Still on the curse? Come back in %d s." % ceili(malus_left(peer))
	return ""


## What the merchant of `area` offers this player: a STATS deal, a SKILL deal and a third of either type
## (a fourth with the Fourth card), never one they already took, nor a contract they don't own. It's the same for a
## given run, until they ask for others (Second offer): then none of the first ones comes back.
const DEAL_CHOICES := 3


func deal_offers(peer: int, area: String) -> Array[String]:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(run_seed) + area + _save_key(peer))
	var mine := perks_of(peer)
	var taken: Array = (deals.get(peer, []) as Array).map(func(d: Dictionary) -> String: return d["id"])
	var out := _draw_deals(taken, mine, r)
	if deal_redrawn(peer, area):
		out = _draw_deals(taken + out, mine, r)
	return out


func _draw_deals(without: Array, mine: Array, r: RandomNumberGenerator) -> Array[String]:
	# every deal goes in the shuffle, so taking one elsewhere doesn't change the others
	var ids := DEALS.keys()
	for i in range(ids.size() - 1, 0, -1):
		var k := r.randi() % (i + 1)
		var swap: String = ids[i]
		ids[i] = ids[k]
		ids[k] = swap
	var pool := ids.filter(func(id: String) -> bool:
		return not (id in without) and (not DEALS[id].has("perk") or DEALS[id]["perk"] in mine))
	var out: Array[String] = []
	for type in ["STATS", "SKILL", ""]:
		for id: String in pool:
			if not (id in out) and (type == "" or DEALS[id]["type"] == type):
				out.append(id)
				if type != "" or out.size() >= DEAL_CHOICES + (1 if "card4" in mine else 0):
					break
	return out


## this player already asked the merchant of `area` for other deals
func deal_redrawn(peer: int, area: String) -> bool:
	return area in (redraws.get(peer, []) as Array)


func can_redraw(peer: int, area: String) -> bool:
	return "reoffer" in perks_of(peer) and not deal_redrawn(peer, area) and not dealt_in(peer, area)


## host: `peer` asks the merchant of `area` for other deals
func redraw_deals(peer: int, area: String) -> void:
	if not can_redraw(peer, area):
		return
	redraws[peer] = (redraws.get(peer, []) as Array) + [area]
	Net.mark_global_dirty()
	if save_area != "":
		save_run(save_area)


## the PERKS this player owns (online, everyone's are sent with their progress in the lobby)
func perks_of(peer: int) -> Array:
	if not Net.online or peer == Net.my_id:
		return perks
	return (Net.players.get(peer, {}).get("prog", {}) as Dictionary).get("perks", [])


## what the others need to know of this machine's progress: key halves, unlocks, perks
func shared_progress() -> Dictionary:
	return rivals.merged({"perks": perks.duplicate(), "gold": not gold_unlocked and gold_given > 0 and memorial_left() == 0, "gold_in": gold_paid_in})


func _deals_changed() -> void:
	relics_version += 1  # players rebuild their max health and speed
	Net.mark_global_dirty()


## host: `peer` takes a deal from the merchant of `area`: the malus first, then the bonus (tick_deals)
func choose_deal(peer: int, area: String, id: String) -> void:
	if deal_refusal(peer, area) != "" or not (id in deal_offers(peer, area)):
		return
	var free := deal_is_free(peer)
	var list: Array = deals.get(peer, [])
	list.append({"id": id, "area": area, "on": free, "until": run_time + MALUS_TIME,
		"n": int(DEALS[id].get("n", 0)) if free else 0})
	deals[peer] = list
	if list.size() >= 3:
		Net.award(peer, "deals")
	_deals_changed()
	var who := Net.name_of(peer) + " TOOK A DEAL" if Net.online else "DEAL"
	Net.global_say("%s: %s" % [who, DEALS[id]["name"]], Color(1.0, 0.45, 0.35))
	if save_area != "":
		save_run(save_area)


## host: every malus whose time is up turns into its bonus
func tick_deals() -> void:
	for peer in deals:
		var d := pending_deal(peer)
		if d.is_empty() or run_time < float(d["until"]):
			continue
		d["on"] = true
		var info: Dictionary = DEALS[d["id"]]
		d["n"] = int(info.get("n", 0))
		tell(peer, "%s PAID: %s" % [info["name"], str(info["bonus"]).to_upper()], Color(0.5, 1.0, 0.6))
		_deals_changed()


## host: a message for one player, wherever they are
func tell(peer: int, text: String, color: Color) -> void:
	for id in areas:
		var w := areas[id] as World
		var p := w.player_by_peer(peer)
		if p:
			w.say_to(p, text, color)


## host: spend one charge of an active deal's bonus
func use_deal_charge(peer: int, id: String) -> bool:
	for d: Dictionary in deals.get(peer, []):
		if d["id"] == id and d["on"] and int(d["n"]) > 0:
			d["n"] = int(d["n"]) - 1
			Net.mark_global_dirty()
			return true
	return false


## host: this player killed a monster (Leech heals 1 every 10 kills)
func on_player_kill(p: Player) -> void:
	p.on_kill()
	for d: Dictionary in deals.get(p.peer_id, []):
		if d["id"] == "leech" and d["on"]:
			d["n"] = int(d["n"]) + 1
			if int(d["n"]) >= 10:
				d["n"] = 0
				if p.hp < p.max_hp:
					p.heal(1)
					p.world.spawn_spark(p.global_position + Vector2(0, -16))


## Hidden relics: one per area except the dormitory, in its own themed room (RoomTemplates.RELIC_ROOMS),
## not shown by the locator.
## Whoever takes it gives the whole team a permanent bonus for the rest of the run.
## "stat": hp (max health) | dmg (damage to monsters) | speed (move speed) | atk (attack speed)
## | shield (a shield of `bonus` x max health that comes back after 8 s unhurt)
## | regen (health per second) | armor (fraction of damage taken away); "bonus" adds up.
## | key (no bonus: a floppy disk that opens the Dormitory vault, see VAULT_KEYS)
## "frame" = column pair in relics.png (untouched, taken).
const RELICS: Dictionary = {
	"laboratory": {"name": "VITALITY SERUM", "frame": 0, "stat": "hp", "bonus": 0.2, "desc": "MAX HEALTH +20%"},
	"prison": {"name": "RED FLOPPY DISK", "frame": 1, "stat": "key", "bonus": 0.0, "desc": "VAULT KEY",
		"color": Color(1.0, 0.25, 0.25)},
	"cantina": {"name": "ESPRESSO MACHINE", "frame": 2, "stat": "speed", "bonus": 0.1, "desc": "SPEED +10%"},
	"junkyard": {"name": "OVERCLOCK CHIP", "frame": 3, "stat": "atk", "bonus": 0.2, "desc": "ATTACK SPEED +20%"},
	"bridge": {"name": "COMMANDER'S DEFLECTOR", "frame": 4, "stat": "shield", "bonus": 0.25,
		"desc": "SHIELD 25% OF HEALTH, REFILLS"},
	"asylum": {"name": "BLUE FLOPPY DISK", "frame": 5, "stat": "key", "bonus": 0.0, "desc": "VAULT KEY",
		"color": Color(0.3, 0.55, 1.0)},
	"crypt": {"name": "GREEN FLOPPY DISK", "frame": 6, "stat": "key", "bonus": 0.0, "desc": "VAULT KEY",
		"color": Color(0.35, 0.9, 0.4)},
}
## the three floppy disks that open the Dormitory vault, in slot order (red, blue, green)
const VAULT_KEYS: Array[String] = ["prison", "asylum", "crypt"]

## The four riders of the apocalypse, fought in turn in the Dormitory vault, one per run. Beating
## the rider gives a piece of the purple mask; winning the run with it saves it (user://progress.cfg),
## and the next run's vault holds the next rider. With all four pieces, the vault holds Purple
## (fully upgraded) instead: beating him unlocks Purple as a playable character (and he stays there).
const RIDERS: Array[Dictionary] = [
	{"kind": "conquest", "name": "CONQUEST, THE FIRST RIDER"},
	{"kind": "war", "name": "WAR, THE SECOND RIDER"},
	{"kind": "famine", "name": "FAMINE, THE THIRD RIDER"},
	{"kind": "pale_rider", "name": "DEATH, THE FOURTH RIDER"},
	{"kind": "purple_boss", "name": "PURPLE"},  # with all four mask pieces
]
const MASK_PIECES := 4
const PROGRESS_PATH := "user://progress.cfg"

## Green and White, each locked in a cell of the facility until someone beats them there (scripts/rival.gd),
## which makes them playable for good. The cell's key is in two halves: one sold in the shop, the other
## lying in the last area of the opposite line. Both are kept for good. "cell" / "half": the areas.
const RIVALS: Dictionary = {
	"green": {"kind": "green_boss", "cell": "prison", "half": "crypt", "color": Color(0.35, 0.95, 0.4)},
	"white": {"kind": "white_boss", "cell": "laboratory", "half": "junkyard", "color": Color(0.92, 0.92, 1.0)},
}
## prices in the shop (the Stats menu can override them: Balance.price)
const PRICES: Dictionary = {"half": 400, "side": 1000, "chest": 2000, "reroll": 1000, "discount": 3000,
	"loyal": 2000, "reoffer": 1000, "card4": 1600, "deal": 600, "tape": 600, "kit": 4000, "drug_medkit": 50, "drug_shield": 100, "ammo_pack": 50, "overcharge": 100,
	"memorial": 100000}
const KIT: Dictionary = {"medkit": 2, "ammo": 30}  ## the Soldier kit (its text in PERKS says it too)
## permanent things that change every run: what you start with, the slot machine, the devil deals, the tapes
const PERKS: Dictionary = {
	"kit": {"name": "SOLDIER KIT", "for": "kit", "desc": "You start every run with 2 medkits and 30 ammo."},
	"reroll:1": {"name": "SECOND CHANCE", "for": "slot", "desc": "One reroll at the slot machine, every run."},
	"reroll:2": {"name": "THIRD CHANCE", "for": "slot", "desc": "One more reroll at the slot machine, every run."},
	"discount": {"name": "LOADED MACHINE", "for": "slot", "desc": "Every spin costs 1 chip less: the first one is free."},
	"loyal": {"name": "LOYAL CUSTOMER", "for": "deal", "desc": "The first deal of every run has no curse."},
	"reoffer": {"name": "SECOND OFFER", "for": "deal", "desc": "Once per merchant, ask him for other deals."},
	"card4": {"name": "FOURTH CARD", "for": "deal", "desc": "Merchants show 4 deals instead of 3."},
	"deal:cannon": {"name": "CONTRACT: GLASS CANNON", "for": "deal", "desc": "New deal: -50% max health, then +30% damage."},
	"deal:blood": {"name": "CONTRACT: BLOOD MONEY", "for": "deal", "desc": "New deal: you take +25% damage, then +50% credits if you win the run."},
	"tape:metal_1": {"name": "TAPE: BONE SAW", "for": "tape", "desc": "Pick it in the options: it's what the music tape plays."},
	"tape:phonk_1": {"name": "TAPE: BLACK PLAGUE", "for": "tape", "desc": "Pick it in the options: it's what the music tape plays."},
	"tape:phonk_2": {"name": "TAPE: NIGHT SHIFT", "for": "tape", "desc": "Pick it in the options: it's what the music tape plays."},
	"tape:synthwave_1": {"name": "TAPE: LAST TRAIN OUT", "for": "tape", "desc": "Pick it in the options: it's what the music tape plays."},
	"tape:synthwave_2": {"name": "TAPE: AFTERGLOW", "for": "tape", "desc": "Pick it in the options: it's what the music tape plays."},
}
## the music tape: id (assets/music/<id>.ogg) -> name. The first is everyone's, the others are PERKS ("tape:<id>")
const TAPES: Dictionary = {"metal_2": "BLOOD RAIN", "metal_1": "BONE SAW", "phonk_1": "BLACK PLAGUE", "phonk_2": "NIGHT SHIFT",
	"synthwave_1": "LAST TRAIN OUT", "synthwave_2": "AFTERGLOW"}
const FIRST_TAPE := "metal_2"
const TAPE_COLOR := Color(1.0, 0.35, 0.8)
const TAPE_TIME := 240.0  ## as long as each track
const TAPE_BOOST := 1.2  ## move, attack and reload speed meanwhile
const TAPE_CREDITS := 10  ## for each kill meanwhile, paid in full even if the run is lost
const CHEST_ITEMS := 3

## The daily gift: a small safe on the title screen, with one thing from the shop in it. A new day starts at
## GIFT_HOUR. The GIFT_WEEK-th day in a row, it's a regular safe with GIFT_ITEMS.
const GIFT_HOUR := 6
const GIFT_WEEK := 7
const GIFT_ITEMS := 3
const GIFT_CREDITS := 500  ## instead of each item, once there's nothing left to give
var gift_day := 0  ## the day the last one was opened (see today)
var gift_streak := 0  ## days in a row, that one included
## what the dispensers sell, straight into the inventory: the drugs in the Asylum, the ammo at the extraction site.
## Never Gold's special ones (MIXES): those are what he is for
const SOLD: Dictionary = {
	"drugs": ["medkit", "shield"],
	"ammo": ["ammo", "overcharge"],
}
const SOLD_AS: Dictionary = {"medkit": "drug_medkit", "shield": "drug_shield", "ammo": "ammo_pack", "overcharge": "overcharge"}  ## its PRICES key
const SHIELD_HP := 30.0
const OVERCHARGE := .25  ## damage added by an overcharge cell
const OVERCHARGE_TIME := 20.0  ## seconds
const MAX_STACK := 99  ## of one item in the inventory
const AMMO_FOUND := 10  ## units of ammo in one find
## what a player has of a rival (bit flags, `rivals`)
const HALF_SHOP := 1
const HALF_SHIP := 2
const BEATEN := 4
const FULL_KEY := HALF_SHOP | HALF_SHIP

## Credits, the money kept between runs (spent in the shop). Paid once, at the end of a won run (a lost one pays nothing):
## - its time: the first line whose limit (in seconds) it beat, else CREDITS_SLOW;
## - every boss killed pays CREDITS_BOSS (vault bosses are optional but pay too);
## - every area boss killed multiplies the boss credits by CREDITS_ALL_BOSSES.
const CREDITS_TIME: Array = [[300.0, 800], [480.0, 250], [780.0, 100], [1080.0, 50]]
const CREDITS_SLOW := 30
const CREDITS_BOSS := 20
const CREDITS_ALL_BOSSES := 1.5
const CREDITS_SAFE := 100  ## each safe cracked (one in the Cantina, one in the Bridge)
const CREDITS_COMMANDER := 50  ## what the commander kept in his (LootSafe)
const COMMANDER_SAFE := "commander"  ## that one, in safes_open

const SETTINGS_PATH := "user://settings.cfg"

## Rebindable actions, in options-menu order: [action, label, deadzone]
const ACTIONS: Array = [
	["move_up", "Move up", 0.2], ["move_down", "Move down", 0.2],
	["move_left", "Move left", 0.2], ["move_right", "Move right", 0.2],
	["aim_up", "Aim up", 0.25], ["aim_down", "Aim down", 0.25],
	["aim_left", "Aim left", 0.25], ["aim_right", "Aim right", 0.25],
	["fire", "Attack", 0.3], ["reload", "Reload", 0.5],
	["prev_weapon", "Previous tool", 0.5], ["next_weapon", "Next tool", 0.5],
	["interact", "Interact", 0.5], ["locator", "Locator", 0.5], ["map", "Full map", 0.5],
	["inventory", "Inventory", 0.5], ["heal", "Use a medkit", 0.5], ["stasis", "Stasis module", 0.5], ["cheer", "Cheer", 0.5],
	["sprint", "Sprint (on / off)", 0.5], ["tool_1", "Tool 1", 0.5], ["tool_2", "Tool 2", 0.5],
	["tool_3", "Tool 3", 0.5], ["tool_4", "Tool 4", 0.5], ["pause", "Pause", 0.5],
]

## Default bindings: one keyboard/mouse input and one controller input per action.
## Encoded as small dictionaries so they can be saved in a ConfigFile:
##   {"t":"key","c":keycode} {"t":"mouse","b":button} {"t":"btn","b":button} {"t":"axis","a":axis,"v":+-1}
## Keys are matched by position (WASD stays under your fingers on AZERTY), except when "label" is
## true: then by the letter printed on the key (the map is on M whatever the layout).
const DEFAULT_BINDINGS: Dictionary = {
	"move_up": [{"t": "key", "c": KEY_W}, {"t": "axis", "a": JOY_AXIS_LEFT_Y, "v": -1.0}],
	"move_down": [{"t": "key", "c": KEY_S}, {"t": "axis", "a": JOY_AXIS_LEFT_Y, "v": 1.0}],
	"move_left": [{"t": "key", "c": KEY_A}, {"t": "axis", "a": JOY_AXIS_LEFT_X, "v": -1.0}],
	"move_right": [{"t": "key", "c": KEY_D}, {"t": "axis", "a": JOY_AXIS_LEFT_X, "v": 1.0}],
	"aim_up": [{}, {"t": "axis", "a": JOY_AXIS_RIGHT_Y, "v": -1.0}],
	"aim_down": [{}, {"t": "axis", "a": JOY_AXIS_RIGHT_Y, "v": 1.0}],
	"aim_left": [{}, {"t": "axis", "a": JOY_AXIS_RIGHT_X, "v": -1.0}],
	"aim_right": [{}, {"t": "axis", "a": JOY_AXIS_RIGHT_X, "v": 1.0}],
	"fire": [{"t": "mouse", "b": MOUSE_BUTTON_LEFT}, {"t": "axis", "a": JOY_AXIS_TRIGGER_RIGHT, "v": 1.0}],
	"reload": [{"t": "key", "c": KEY_R}, {"t": "btn", "b": JOY_BUTTON_X}],
	"prev_weapon": [{"t": "key", "c": KEY_Q}, {"t": "btn", "b": JOY_BUTTON_LEFT_SHOULDER}],
	"next_weapon": [{"t": "key", "c": KEY_E}, {"t": "btn", "b": JOY_BUTTON_RIGHT_SHOULDER}],
	"interact": [{"t": "key", "c": KEY_F}, {"t": "btn", "b": JOY_BUTTON_A}],
	"locator": [{"t": "key", "c": KEY_TAB}, {"t": "btn", "b": JOY_BUTTON_Y}],
	"map": [{"t": "key", "c": KEY_M, "label": true}, {"t": "btn", "b": JOY_BUTTON_BACK}],
	"inventory": [{"t": "key", "c": KEY_I}, {"t": "btn", "b": JOY_BUTTON_RIGHT_STICK}],
	"heal": [{"t": "key", "c": KEY_H}, {"t": "axis", "a": JOY_AXIS_TRIGGER_LEFT, "v": 1.0}],
	"stasis": [{"t": "key", "c": KEY_G}, {"t": "btn", "b": JOY_BUTTON_B}],
	"cheer": [{"t": "key", "c": KEY_C}, {}],
	"sprint": [{"t": "key", "c": KEY_SHIFT}, {"t": "btn", "b": JOY_BUTTON_LEFT_STICK}],
	"tool_1": [{"t": "key", "c": KEY_1}, {"t": "btn", "b": JOY_BUTTON_DPAD_UP}],
	"tool_2": [{"t": "key", "c": KEY_2}, {"t": "btn", "b": JOY_BUTTON_DPAD_RIGHT}],
	"tool_3": [{"t": "key", "c": KEY_3}, {"t": "btn", "b": JOY_BUTTON_DPAD_DOWN}],
	"tool_4": [{"t": "key", "c": KEY_4}, {"t": "btn", "b": JOY_BUTTON_DPAD_LEFT}],
	"pause": [{"t": "key", "c": KEY_P}, {"t": "btn", "b": JOY_BUTTON_START}],
}

const PAD_BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}

var xp := 0
var level := 1
var kills := 0
var run_time := 0.0
var run_seed := 0
var character := "red"
var current_area := ""
var lobby_mode := "host"  ## title -> lobby: "host" or "join"
var _slice := 0  ## when this frame's share of prepare_area() began
var loading: Loading  ## the loading screen
var areas: Dictionary = {}  ## area id -> World (kept alive; out of the tree while you're elsewhere)
var terminals_online: Dictionary = {}  ## area id -> true
var player_state: Dictionary = {}  ## carried between areas: hp, ammo, weapon
var upgrades: Dictionary = {}  ## peer -> Array of picks (see SIDE_GRADES) (host-owned, synced)
var rage: Dictionary = {}  ## host: peer -> damage multiplier while a stim with Rage lasts
var picks: Dictionary = {}  ## peer -> upgrades still to choose (a spin just paid for)
var chips: Dictionary = {}  ## peer -> chips for the slot machine (host-owned, synced, like the next two)
var spins: Dictionary = {}  ## peer -> spins paid this run
var rerolls: Dictionary = {}  ## peer -> rerolls used this run
var upgrades_version := 0  ## bumped on every change (players rebuild their tool stats)
var relics: Dictionary = {}  ## area id -> true once its relic is taken (host-owned, synced)
var redraws: Dictionary = {}  ## peer -> areas whose merchant they asked for other deals (host-owned, synced)
var deals: Dictionary = {}  ## peer -> Array of {"id", "area", "on" (bonus time), "until" (run time when the malus ends), "n" (charges / count)} (host-owned, synced)
var medkits: Dictionary = {}  ## peer -> medkits carried (host-owned, synced)
var cells_of: Dictionary = {}  ## peer -> overcharge cells carried (host-owned, synced)
var shields: Dictionary = {}  ## peer -> dispenser shields carried (host-owned, synced)
var boxes: Dictionary = {}  ## peer -> units of ammo carried (host-owned, synced)
var special: Dictionary = {}  ## peer -> {kind: how many} of Gold's special medkits and ammo (see MIXES)
## what lies in the lockers (Stashes): area -> {its id: [kinds]}, and what has been looked into: area -> {id: true}
var loot: Dictionary = {}  ## (both host-owned, synced; an area is filled when it's first built)
var searched: Dictionary = {}
var drops: Dictionary = {}  ## id -> [area, kind, place, peer, how many]: items put down from the inventory (host-owned, synced)
var relics_version := 0  ## bumped on every change (players rebuild their max health / speed)
var mask_pieces := 0  ## pieces of the purple mask saved by won runs (this machine's progress)
var purple_unlocked := false  ## Purple beaten in the vault: playable (this machine's progress)
var rivals: Dictionary = {"green": 0, "white": 0}  ## key halves and victories (this machine's progress)
var halves_found: Dictionary = {}  ## rival -> true: its half was found in the facility this run (synced: everyone keeps it)
var rivals_beaten: Dictionary = {}  ## rival -> true: beaten this run (synced: everyone unlocks him)
## the team's cells, worked out by the host from everyone's progress (synced), each {rival: true}:
## "open": everyone has already beaten him, his cell stays open; "keys": someone holds the whole key;
## "halves": someone still lacks the half lying in the facility
var cells: Dictionary = {"open": {}, "keys": {}, "halves": {}}
var gold_unlocked := false  ## Gold met at the memorial: playable (this machine's progress)
var gold_given := 0  ## credits offered to the memorial so far (this machine's progress)
var gold_paid_in := 0  ## the run (its seed) in which the last one was offered: Gold comes in the next one
var gold_here := false  ## he stands at the memorial in this run: somebody has paid, and hasn't met him yet (synced)
var marks: Dictionary = {}  ## host: peer -> what they did this run that some achievements forbid ("hurt", "tools")
var gold_kills: Dictionary = {}  ## peer -> monsters that died in the room Gold was in: 1 credit each, shown at the end
var overcharged: Dictionary = {}  ## peers whose overcharge cell is running (Player.over_t; host)
var chained: Dictionary = {}  ## peer -> damage bonus from Gold's chain (0.2 = +20%)
var purple_won := false  ## Purple was beaten this run (synced: every player unlocks him)
var mask_this_run := false  ## the team took this run's rider's piece (kept only if the run is won)
var sides: Dictionary = {}  ## character -> Array of tool indices whose side-grade is owned (this machine's progress)
var perks: Array = []  ## PERKS owned (this machine's progress)
var credits := 0  ## money saved for the shop (this machine's progress)
var bosses_killed: Dictionary = {}  ## area id (or "vault") -> true, this run (host-owned, synced)
var credits_paid := false  ## this run's credits have been paid
var vault_open := false  ## the Dormitory vault door has been opened this run (host-owned, synced)
var keys := 0  ## keys in hand: each opens any one normal door (team-wide, host-owned, synced)
var keys_taken: Dictionary = {}  ## key_id -> true: picked up this run
var doors_open: Dictionary = {}  ## door_id -> true: unlocked this run
var safes_open: Dictionary = {}  ## area (or COMMANDER_SAFE) -> true: its safe has been cracked this run
var res_stone_used := false  ## the Crypt's resurrection stone has been used this run (synced)
var save_area := ""  ## host: where this run's save resumes ("" = not saved yet)
var mastery: Dictionary = {}  ## peer -> what Purple learned this run in his Visions: {"speed", "strength", "vitality"}, one more for each kill
var using_mouse := false
var auto_aim := false  ## options menu: weapons aim at the nearest monster by themselves
var tape := FIRST_TAPE  ## options menu: what the music tape plays (this machine)
var sprinting := false  ## his sprint is on (this machine, from one area to the next)
var tape_found := false  ## the run's music tape was picked up (host-owned, synced)
var tape_ready := false  ## it waits in the inventory: anyone in the team can play it
var tape_left := 0.0  ## seconds of it still to play: the whole team's bonuses last as long
var tape_credits := 0  ## credits its kills have brought, for each player

## settings
var bindings: Dictionary = {}  ## action -> [kb_dict, pad_dict]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_fixed_input()
	load_settings()
	load_progress()
	loading = Loading.new()
	add_child(loading)
	get_tree().root.gui_focus_changed.connect(TermStyle.selected)


func _process(delta: float) -> void:
	_tick_tape(delta)
	TermStyle.animate(get_tree())


func reset_run() -> void:
	xp = 0
	level = 1
	kills = 0
	run_time = 0.0
	run_seed = randi()
	upgrades = {}
	rage = {}
	picks = {}
	chips = {}
	spins = {}
	rerolls = {}
	upgrades_version += 1
	relics = {}
	deals = {}
	redraws = {}
	medkits = {}
	shields = {}
	cells_of = {}
	boxes = {}
	loot = {}
	searched = {}
	drops = {}
	relics_version += 1
	mask_this_run = false
	purple_won = false
	gold_kills = {}
	marks = {}
	special = {}
	chained = {}
	overcharged = {}
	halves_found = {}
	rivals_beaten = {}
	bosses_killed = {}
	credits_paid = false
	vault_open = false
	res_stone_used = false
	keys = 0
	keys_taken = {}
	doors_open = {}
	safes_open = {}
	save_area = ""
	mastery = {}
	sprinting = false
	tape_found = false
	tape_ready = false
	tape_left = 0.0
	tape_credits = 0
	death_suspended = false
	var far := AREA_ORDER.filter(func(a: String) -> bool: return a != "dormitory" and a != "cantina")
	death_area = far[randi() % far.size()]
	death_prev = ""
	death_t = 0.0


## ------------------------------------------------------------------ relics
## team multiplier for a stat from the relics taken so far (1.0 = no bonus)
func relic_mult(stat: String) -> float:
	var m := 1.0
	for id in relics:
		var r: Dictionary = RELICS.get(id, {})
		if str(r.get("stat", "")) == stat:
			m += float(r["bonus"])
	return m


# ------------------------------------------------------------------ the music tape
## where this run's tape lies (every machine draws the same)
func tape_area() -> String:
	return AREA_ORDER[tape_dice().randi() % AREA_ORDER.size()]


func tape_dice() -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("tape%d" % run_seed)
	return dice


## host: someone found it
func find_tape() -> void:
	tape_found = true
	tape_ready = true
	Net.mark_global_dirty()


## host: someone plays it, from the inventory
func start_tape() -> void:
	tape_ready = false
	tape_left = TAPE_TIME
	Net.mark_global_dirty()


func tape_owned(id: String) -> bool:
	return id == FIRST_TAPE or ("tape:" + id) in perks


func tapes_owned() -> Array:
	return TAPES.keys().filter(tape_owned)


func current_tape() -> String:
	return tape if tape_owned(tape) else FIRST_TAPE


func tape_boost() -> float:
	return TAPE_BOOST if tape_left > 0.0 else 1.0


## host: a monster died
func tape_kill() -> void:
	if tape_left > 0.0:
		tape_credits += TAPE_CREDITS
		if tape_credits >= 50 * TAPE_CREDITS:
			Net.award_all("pump_it")


## Every machine counts down and plays its own tape; the host's count is the one that matters (Net._h_global).
## It goes on during a ride, and waits while the game is paused.
func _tick_tape(delta: float) -> void:
	if tape_left <= 0.0:
		Sfx.stop_tape()
		return
	var w := areas.get(current_area) as World
	if w and w.is_inside_tree() and w.state != "play":  # the run is over
		Sfx.stop_tape()
		return
	if not get_tree().paused:  # the bonuses wait, the music doesn't
		tape_left = maxf(0.0, tape_left - delta)
	Sfx.play_tape(current_tape(), TAPE_TIME - tape_left)
	Awards.play_tape(current_tape())


## floppy disks the team holds (vault keys)
func disks_found() -> int:
	return VAULT_KEYS.filter(func(a: String) -> bool: return relics.has(a)).size()


## the rider waiting in this run's vault: the next one in order (the last one in the game once
## every rider so far has been beaten)
func vault_rider() -> int:
	return mini(mask_pieces, RIDERS.size() - 1)


## does beating this run's rider give a new mask piece? (Purple gives himself instead)
func rider_gives_piece() -> bool:
	return mask_pieces < MASK_PIECES


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) == OK:
		mask_pieces = clampi(int(cfg.get_value("mask", "pieces", 0)), 0, MASK_PIECES)
		purple_unlocked = bool(cfg.get_value("purple", "unlocked", false))
		gold_unlocked = bool(cfg.get_value("gold", "unlocked", false))
		gold_given = int(cfg.get_value("gold", "given", 0))
		gold_paid_in = int(cfg.get_value("gold", "paid_in", 0))
		credits = maxi(0, int(cfg.get_value("shop", "credits", 0)))
		for id in rivals:
			rivals[id] = int(cfg.get_value("rivals", id, 0))
		perks = cfg.get_value("perks", "owned", [])
		for c in SIDE_GRADES:
			sides[c] = cfg.get_value("sides", c, [])
		gift_day = int(cfg.get_value("gift", "day", 0))
		gift_streak = int(cfg.get_value("gift", "streak", 0))


## options menu: back to a fresh install, for tests. Progress and saved runs go; settings and the
## stats menu's values stay.
func erase_progress() -> void:
	for path in [PROGRESS_PATH, save_path(false), save_path(true)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	credits = 0
	sides = {}
	perks = []
	tape = FIRST_TAPE
	mask_pieces = 0
	purple_unlocked = false
	gold_unlocked = false
	gold_given = 0
	gift_day = 0
	gift_streak = 0
	for id in rivals:
		rivals[id] = 0
	character = "red"
	Awards.erase()


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	cfg.set_value("shop", "credits", credits)
	for id in rivals:
		cfg.set_value("rivals", id, rivals[id])
	for c in sides:
		cfg.set_value("sides", c, sides[c])
	cfg.set_value("perks", "owned", perks)
	cfg.set_value("gift", "day", gift_day)
	cfg.set_value("gift", "streak", gift_streak)
	for k: String in ["unlocked", "given", "paid_in"]:
		cfg.set_value("gold", k, get("gold_" + k))
	write(cfg, PROGRESS_PATH)
	Awards.check_progress()


## ------------------------------------------------------------------ shop
## everything the shop can sell on this machine, owned or not: "half:green", "side:red:0" (a tool's
## side-grade, only for the characters already unlocked)
func shop_items() -> Array[String]:
	var list: Array[String] = []
	for id in RIVALS:
		list.append("half:" + id)
	for id: String in PERKS:
		list.append(id)
	for c: String in SIDE_GRADES:
		if is_unlocked(c):
			for i in (SIDE_GRADES[c] as Array).size():
				list.append("side:%s:%d" % [c, i])
	return list


func item_owned(item: String) -> bool:
	var q := item.split(":")
	if PERKS.has(item):
		return item in perks
	if q[0] == "half":
		return rivals[q[1]] & HALF_SHOP != 0
	return int(q[2]) in (sides.get(q[1], []) as Array)


func item_name(item: String) -> String:
	if item == "credits":
		return "%d CREDITS" % GIFT_CREDITS
	var q := item.split(":")
	if PERKS.has(item):
		return PERKS[item]["name"]
	if q[0] == "half":
		return "%s CELL KEY, FIRST HALF" % q[1].to_upper()
	return str(SIDE_GRADES[q[1]][int(q[2])]["set"]["name"])


## in a sentence, what it does
func item_desc(item: String) -> String:
	var q := item.split(":")
	if item == "credits":
		return "You already have everything there is."
	if PERKS.has(item):
		return PERKS[item]["desc"]
	if q[0] == "half":
		return "The other half is hidden in the facility."
	return "%s, %s: %s" % [CHARACTERS[q[1]]["name"], str(tools_for(q[1])[int(q[2]) % SIDE]["name"]).to_lower(), SIDE_GRADES[q[1]][int(q[2])]["desc"]]


func item_price(item: String) -> int:
	return Balance.price(item.get_slice(":", 0))


func _give_item(item: String) -> void:
	var q := item.split(":")
	if PERKS.has(item):
		perks.append(item)
	elif q[0] == "half":
		rivals[q[1]] |= HALF_SHOP
	else:
		var list: Array = sides.get(q[1], [])
		list.append(int(q[2]))
		sides[q[1]] = list


## False if it's already owned or too expensive
func buy_item(item: String) -> bool:
	if item_owned(item) or credits < item_price(item):
		return false
	credits -= item_price(item)
	_give_item(item)
	_save_progress()
	return true


## the number of the current day on this machine's clock: it changes at GIFT_HOUR
func today() -> int:
	var local := Time.get_unix_time_from_system() + float(Time.get_time_zone_from_system()["bias"]) * 60.0
	return floori((local - GIFT_HOUR * 3600.0) / 86400.0)


func gift_waiting() -> bool:
	return gift_day != today()


## which day in a row the waiting gift is, 1 to GIFT_WEEK (then it starts over, as it does after a missed day)
func gift_number() -> int:
	return gift_streak % GIFT_WEEK + 1 if gift_day == today() - 1 else 1


## opens the safe of the day: what was in it (shop items, "credits" for each one there was nothing left for)
func open_gift() -> Array[String]:
	var got: Array[String] = []
	if not gift_waiting():
		return got
	gift_streak = gift_number()
	gift_day = today()
	if gift_streak == GIFT_WEEK:
		Awards.unlock("weekly")
	var pool := chest_pool()
	pool.shuffle()
	for i in GIFT_ITEMS if gift_streak == GIFT_WEEK else 1:
		if i < pool.size():
			_give_item(pool[i])
			got.append(pool[i])
		else:
			credits += GIFT_CREDITS
			got.append("credits")
	_save_progress()
	return got


## things from the shop you have, bought or won
func things_owned() -> int:
	return shop_items().filter(item_owned).size()


## what a chest or a safe can still give
func chest_pool() -> Array[String]:
	return shop_items().filter(func(i: String) -> bool: return not item_owned(i))


## the chest: CHEST_ITEMS different things you don't have, at random. Empty if it can't be bought.
func open_chest() -> Array[String]:
	var pool := chest_pool()
	if pool.size() < CHEST_ITEMS or credits < Balance.price("chest"):
		return []
	credits -= Balance.price("chest")
	pool.shuffle()
	pool.resize(CHEST_ITEMS)
	for i in pool:
		_give_item(i)
	_save_progress()
	return pool


## this machine keeps a key half or a victory for good
func _keep_rival(id: String, flag: int) -> void:
	if rivals[id] & flag == 0:
		rivals[id] |= flag
		_save_progress()


## every machine: what the host says was found and beaten this run is ours too
func sync_rivals(found: Dictionary, beaten: Dictionary) -> void:
	halves_found = found
	rivals_beaten = beaten
	for id in found:
		_keep_rival(id, HALF_SHIP)
	for id in beaten:
		_keep_rival(id, BEATEN)


## host: someone picked up the half lying in the facility
func find_half(id: String) -> void:
	halves_found[id] = true
	_team_gains(id, HALF_SHIP)
	cells["halves"].erase(id)
	if _team(id).any(func(f: int) -> bool: return f & FULL_KEY == FULL_KEY):
		cells["keys"][id] = true
	Net.mark_global_dirty()


## host: Green or White was beaten in this run
func beat_rival(id: String) -> void:
	rivals_beaten[id] = true
	_team_gains(id, BEATEN)
	Net.mark_global_dirty()


func _team_gains(id: String, flag: int) -> void:
	_keep_rival(id, flag)
	for peer in Net.players:
		var prog: Dictionary = Net.players[peer]["prog"]
		prog[id] = int(prog.get(id, 0)) | flag


## everyone's flags for one rival
func _team(id: String) -> Array:
	if not Net.online:
		return [rivals[id]]
	return Net.players.values().map(func(p: Dictionary) -> int: return int((p["prog"] as Dictionary).get(id, 0)))


## host, as a run starts (or resumes): which cells are open, which can be opened, which halves lie around
func _setup_cells() -> void:
	cells = {"open": {}, "keys": {}, "halves": {}}
	for id in RIVALS:
		var team := _team(id)
		if team.all(func(f: int) -> bool: return f & BEATEN != 0):
			cells["open"][id] = true
		if team.any(func(f: int) -> bool: return f & FULL_KEY == FULL_KEY):
			cells["keys"][id] = true
		if not halves_found.has(id) and team.any(func(f: int) -> bool: return f & HALF_SHIP == 0):
			cells["halves"][id] = true


## Purple was beaten: playable from now on, on this machine
func unlock_purple() -> void:
	if purple_unlocked:
		return
	purple_unlocked = true
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	cfg.set_value("purple", "unlocked", true)
	write(cfg, PROGRESS_PATH)
	Awards.check_progress()


## ------------------------------------------------------------------ Gold and the memorial
func memorial_left() -> int:
	return maxi(0, Balance.price("memorial") - gold_given)


## the player at this machine offers credits to the fallen. Once it's all there, Gold comes in the next run
func offer(n: int) -> void:
	n = mini(mini(n, credits), memorial_left())
	if n <= 0:
		return
	credits -= n
	gold_given += n
	gold_paid_in = run_seed
	_save_progress()


## he has paid, and hasn't met Gold yet (nor is it the run in which he paid)
func gold_waits() -> bool:
	return not gold_unlocked and gold_given > 0 and memorial_left() == 0 and gold_paid_in != run_seed


## the player at this machine talked to Gold. True if that unlocks him
func meet_gold() -> bool:
	if not gold_waits():
		return false
	gold_unlocked = true
	_save_progress()
	return true


## a won run keeps the mask piece taken during it
func bank_mask_piece() -> void:
	if not mask_this_run or mask_pieces >= MASK_PIECES:
		return
	mask_pieces += 1
	mask_this_run = false
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	cfg.set_value("mask", "pieces", mask_pieces)
	write(cfg, PROGRESS_PATH)


## host: a boss died in `area` (killed by the players, not by the evacuation)
func on_boss_killed(area: String, kind: String) -> void:
	var in_vault := RIDERS.any(func(r: Dictionary) -> bool: return r["kind"] == kind)
	var where := "vault" if in_vault else area
	for id in RIVALS:  # not this area's boss: its sealed doors stay shut
		if RIVALS[id]["kind"] == kind:
			where = id
	bosses_killed[where] = true
	Net.mark_global_dirty()


static func door_id(area: String, index: int) -> String:
	return "%s/%d" % [area, index]


static func key_id(area: String, room: String) -> String:
	return "%s/%s" % [area, room]


## every area boss killed this run (the vault's are optional)
func all_bosses_killed() -> bool:
	return AREA_ORDER.all(func(a: String) -> bool:
		return str(AREAS[a]["boss"]) == "" or bosses_killed.has(a))


## what this run is worth to the player at this machine: {"time", "bosses" (credits, bonus included), "all" (bonus
## applied), "safe", "deal" (Blood Money), "tape" and "gold" (their kills, always in full), "total"}. A lost run pays LOST_SHARE of it, its time bonus counted for the
## share of the computers that came online (or dying at once would pay best).
const LOST_SHARE := 0.5


func run_credits(won: bool) -> Dictionary:
	var for_time := CREDITS_SLOW
	for line in CREDITS_TIME:
		if run_time < float(line[0]):
			for_time = int(line[1])
			break
	if not won:
		for_time = for_time * online_count() / AREA_ORDER.size()
	var all := all_bosses_killed()
	var for_bosses := bosses_killed.size() * CREDITS_BOSS
	if all:
		for_bosses = roundi(for_bosses * CREDITS_ALL_BOSSES)
	var for_safe := 0
	for id: String in safes_open:
		for_safe += CREDITS_COMMANDER if id == COMMANDER_SAFE else CREDITS_SAFE
	var sum := for_time + for_bosses + for_safe
	var for_gold := int(gold_kills.get(Net.my_id, 0))
	var for_deal := roundi(sum * (deal_mult(Net.my_id, "credits") - 1.0)) if won else 0
	return {"time": for_time, "bosses": for_bosses, "all": all, "safe": for_safe, "deal": for_deal, "tape": tape_credits,
		"gold": for_gold, "total": (sum + for_deal if won else roundi(sum * LOST_SHARE)) + tape_credits + for_gold}


## end of the run: pay its credits, once. In multiplayer every player gets the full amount.
func pay_credits(won: bool) -> Dictionary:
	var pay := run_credits(won)
	if credits_paid:
		return pay
	credits_paid = true
	credits += int(pay["total"])
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	cfg.set_value("shop", "credits", credits)
	write(cfg, PROGRESS_PATH)
	return pay


## host: the relic of `area` was taken
func take_relic(area: String) -> void:
	if relics.has(area) or not RELICS.has(area):
		return
	relics[area] = true
	if relics.size() == RELICS.size():
		Net.award_all("collector")
	relics_version += 1
	Net.mark_global_dirty()


# ------------------------------------------------------------------ runs and areas
## Solo, host and client all go through here.
## - The displayed area is the current scene.
## - Host (and solo): areas that still hold players but aren't displayed keep running in
##   hidden SubViewports (own physics space, no rendering). Empty areas are detached.
## - Client: areas are "puppet" copies (same seed = same map), driven by the host (see Net).

var _bg_root: Node
var _bg_ports: Dictionary = {}  ## area id -> SubViewport


## New run (solo from the character select, or for everybody when the host starts).
## A new run, or (host, `save` from load_save()) a saved one resumed at `start_area`'s station.
## start_run() from a menu, solo: the loading screen gets two frames of its own first
func launch(seed_value: int = 0, start_area: String = "dormitory", save: Dictionary = {}) -> void:
	if loading.on:
		return
	loading.open()
	for i in 2:
		await get_tree().process_frame
	start_run(seed_value, start_area, save)


func start_run(seed_value: int = 0, start_area: String = "dormitory", save: Dictionary = {}) -> void:
	loading.open()
	get_tree().paused = false
	reset_run()
	if seed_value != 0:
		run_seed = seed_value
	terminals_online = {}
	player_state = {}
	if not save.is_empty():
		_apply_save(save)
	elif Net.is_host():
		clear_save()  # a new run replaces the old save
		if not Net.online and not is_unlocked(character):  # left over from a resumed run
			character = "red"
	if Net.is_host():
		_setup_cells()
		gold_here = gold_waits() if not Net.online else Net.players.values().any(func(p: Dictionary) -> bool:
			return bool(p["prog"].get("gold", false)) and int(p["prog"].get("gold_in", 0)) != run_seed)
	_drop_areas()
	Net.on_run_started(start_area)
	show_area(start_area)
	if Net.is_host():
		if save.is_empty():
			for peer in Net.player_ids():
				if "kit" in perks_of(peer):
					for kind: String in KIT:
						add_item(peer, kind, KIT[kind])
		var w := areas[start_area] as World
		for peer in Net.player_ids():
			var p := w.add_player(peer, Net.char_of(peer), _saved_player(save, peer).get("state", {}))
			if save.is_empty():
				p.position = w.start_point(p.position)
			if p.hp <= 0.0:
				p.hp = p.max_hp * 0.5  # down when the game was saved: back up at half health
		w.view_player(Net.my_id)
		refresh_hosting()
		Net.mark_global_dirty()
	else:
		Net.client_ready(start_area)


## Every file goes through here: written next to the old one, then put in its place. If the computer dies in the
## middle, the old one is still whole.
func write(cfg: ConfigFile, path: String) -> void:
	if cfg.save(path + ".tmp") == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))


# ------------------------------------------------------------------ autosave
## The host saves the run each time a computer comes online (one file for solo, one for online),
## so a crash costs at most one area. Resuming rebuilds every area from the run's seed: computers
## stay online and their bosses gone, relics stay taken, the vault stays open (its rider beaten if
## he was), and everyone starts at the station of the area whose computer was rebooted last, with
## their health, ammo, XP and upgrades. What was taken from the lockers
## stays taken. Monsters and White's builds start fresh.
## The save is deleted when the run ends (won or lost) or a new one starts.
func save_path(online: bool = Net.online) -> String:
	return "user://savegame_online.cfg" if online else "user://savegame_solo.cfg"


func has_save(online: bool) -> bool:
	return not load_save(online).is_empty()  # one that can't be read isn't offered


func clear_save() -> void:
	if FileAccess.file_exists(save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path()))


func load_save(online: bool) -> Dictionary:
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(save_path(online)) or cfg.load(save_path(online)) != OK:
		return {}
	var data: Variant = cfg.get_value("run", "data", {})
	return data if data is Dictionary and AREAS.has(str(data.get("area", ""))) and data.has("seed") else {}


## the key a player's saved data is filed under: their name online, "solo" offline
func _save_key(peer: int) -> String:
	return Net.name_of(peer) if Net.online else "solo"


## host: write the run as it stands; `area` is where it will resume
func save_run(area: String) -> void:
	var people := {}
	for peer in Net.player_ids():
		var w := areas.get(str(Net.players.get(peer, {}).get("area", current_area)) if Net.online
			else current_area) as World
		var p: Player = w.player_by_peer(peer) if w else null
		var st := {}
		if p:
			st = {"gadgets": p.gadgets.duplicate(true), "armor": p.armor, "over": p.over_t, "hp": p.own_hp(), "mhp": p.max_hp, "ammo": p.ammo.duplicate(), "stock": p.stock.duplicate(), "mixes": p.mixes.duplicate(true), "weapon": p.weapon}
		people[_save_key(peer)] = {"char": Net.char_of(peer), "state": st,
			"ups": upgrades.get(peer, []), "picks": picks.get(peer, 0),
			"chips": chips_of(peer), "spins": spins.get(peer, 0), "rerolls": rerolls.get(peer, 0), "mastery": mastery.get(peer, {}), "special": special.get(peer, {}), "gold": gold_kills.get(peer, 0), "marks": marks.get(peer, {}),
			"deals": deals.get(peer, []), "medkits": medkits_of(peer), "shields": item_count(peer, "shield"), "overcharges": item_count(peer, "overcharge"), "boxes": item_count(peer, "ammo"), "redraws": redraws.get(peer, [])}
	var data := {"seed": run_seed, "area": area, "xp": xp, "kills": kills, "time": run_time,
		"online": terminals_online.keys(), "relics": relics.keys(), "vault": vault_open,
		"mask": mask_this_run, "pw": purple_won, "hf": halves_found.keys(), "rb": rivals_beaten.keys(), "rs": res_stone_used,
		"keys": keys, "kt": keys_taken.keys(), "do": doors_open.keys(), "safes": safes_open.keys(), "drops": drops.values(), "loot": loot, "searched": searched,
		"tape": [tape_found, tape_left, tape_credits, tape_ready],
		"bosses": bosses_killed.keys(), "death": [death_area, death_prev, death_t], "people": people}
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", data)
	write(cfg, save_path())
	save_area = area


func _apply_save(s: Dictionary) -> void:
	save_area = str(s.get("area", ""))
	xp = int(s.get("xp", 0))  # quietly: no level-up announcements
	while level < MAX_LEVEL and xp >= XP_LEVELS[level]:
		level += 1
	kills = int(s.get("kills", 0))
	run_time = float(s.get("time", 0.0))
	for a in s.get("online", []):
		terminals_online[str(a)] = true
	for a in s.get("relics", []):
		relics[str(a)] = true
	relics_version += 1
	vault_open = bool(s.get("vault", false))
	mask_this_run = bool(s.get("mask", false))
	purple_won = bool(s.get("pw", false))
	res_stone_used = bool(s.get("rs", false))
	for a in s.get("hf", []):
		halves_found[str(a)] = true
	for a in s.get("rb", []):
		rivals_beaten[str(a)] = true
	var t: Array = s.get("tape", [false, 0.0, 0])
	tape_found = bool(t[0])
	tape_left = float(t[1])
	tape_credits = int(t[2])
	tape_ready = t.size() > 3 and bool(t[3])
	keys = int(s.get("keys", 0))
	for a in s.get("kt", []):
		keys_taken[str(a)] = true
	for a in s.get("do", []):
		doors_open[str(a)] = true
	for a in s.get("safes", []):
		safes_open[str(a)] = true
	for a in s.get("bosses", []):
		bosses_killed[str(a)] = true
	loot = (s.get("loot", {}) as Dictionary).duplicate(true)
	searched = (s.get("searched", {}) as Dictionary).duplicate(true)
	for q: Array in s.get("drops", []):
		drops[drops.size() + 1] = q.duplicate()
	var d: Array = s.get("death", [])
	if d.size() == 3:
		death_area = str(d[0])
		death_prev = str(d[1])
		death_t = float(d[2])
	for peer in Net.player_ids():
		var who := _saved_player(s, peer)
		if who.is_empty():
			continue  # someone new: starts without upgrades
		upgrades[peer] = (who.get("ups", []) as Array).duplicate()
		picks[peer] = int(who.get("picks", 0))
		chips[peer] = int(who.get("chips", 0))
		spins[peer] = int(who.get("spins", 0))
		rerolls[peer] = int(who.get("rerolls", 0))
		var known: Variant = who.get("mastery", {})  # an older save: attack speed only
		mastery[peer] = (known as Dictionary).duplicate() if known is Dictionary else {"speed": int(known)}
		special[peer] = (who.get("special", {}) as Dictionary).duplicate()
		gold_kills[peer] = int(who.get("gold", 0))
		marks[peer] = (who.get("marks", {}) as Dictionary).duplicate()
		medkits[peer] = int(who.get("medkits", 0))
		shields[peer] = int(who.get("shields", 0))
		cells_of[peer] = int(who.get("overcharges", 0))
		boxes[peer] = int(who.get("boxes", 0))
		redraws[peer] = (who.get("redraws", []) as Array).duplicate()
		if not (who.get("deals", []) as Array).is_empty():
			deals[peer] = (who["deals"] as Array).duplicate(true).filter(
				func(d: Dictionary) -> bool: return DEALS.has(d["id"]))  # a deal since removed from the game
			for deal: Dictionary in deals[peer]:
				deal["until"] = float(deal.get("until", run_time + MALUS_TIME))
	upgrades_version += 1


func _saved_player(s: Dictionary, peer: int) -> Dictionary:
	if s.is_empty():
		return {}
	return (s.get("people", {}) as Dictionary).get(_save_key(peer), {})


## the character a saved player had (solo: the save's; else "")
func saved_char(s: Dictionary, key: String) -> String:
	return str(((s.get("people", {}) as Dictionary).get(key, {}) as Dictionary).get("char", ""))


func quit_to_title() -> void:
	get_tree().paused = false
	tape_left = 0.0
	Sfx.ambient(false)
	Sfx.set_loop("chainsaw", false)
	Net.leave()
	_drop_areas()
	_swap_scene(load("res://scenes/title.tscn").instantiate())


func all_online() -> bool:
	return online_count() >= AREA_ORDER.size()


func online_count() -> int:
	return terminals_online.size()


## The local player wants to ride the subway to `dest`.
func request_travel(dest: String) -> void:
	get_tree().paused = false
	Net.request_ride(dest)


## Show the subway ride, which calls finish_ride() when it's over.
func ride(from_id: String, dest: String) -> void:
	var r: Node = load("res://scenes/subway.tscn").instantiate()
	r.set("from_area", from_id)
	r.set("to_area", dest)
	_swap_scene(r)
	refresh_hosting()


## During the ride: the pictures of the areas left behind are freed (up to 28 MB each), so that only one is loaded.
## They're built again on the way back, like the first time.
func _drop_views(to: String) -> void:
	for id: String in areas:
		var w := areas[id] as World
		if id != to and is_instance_valid(w) and w.view and w.view.get_parent() == null:
			w.view.free()
			w.view = null


## During the ride: builds the area it leads to (the first time), a bit at each frame.
func prepare_area(id: String) -> void:
	var w := host_area(id)
	refresh_hosting()  # nobody's there yet
	_drop_views(id)
	if w.view == null:
		w.view = View3D.new()
		w.view.world = w
	while is_instance_valid(w) and is_instance_valid(w.view) and not w.view.build_step():
		if Time.get_ticks_usec() - _slice > 6000:
			await get_tree().process_frame
			_slice = Time.get_ticks_usec()


func finish_ride(dest: String) -> void:
	if Net.is_host():
		Net.host_arrived(dest)
	else:
		show_area(dest)
		Net.client_ready(dest)


## The area (built on first use: it gets added somewhere in the tree, so its _ready runs).
func get_area(id: String) -> World:
	var w := areas.get(id) as World
	if w == null:
		w = (load(str(AREAS[id]["scene"])) as PackedScene).instantiate() as World
		w.puppet = Net.online and not Net.is_host()
		areas[id] = w
	return w


## Make `id` the displayed area.
func show_area(id: String) -> void:
	var w := get_area(id)
	current_area = id
	if w.is_inside_tree() and w != get_tree().current_scene:
		w.get_parent().remove_child(w)  # leaving a background viewport
	_swap_scene(w)
	refresh_hosting()
	w.on_shown()


## Host: keep every area that holds a player running (displayed one in the root,
## the others in hidden viewports); detach the empty ones.
func refresh_hosting() -> void:
	for id in areas:
		var w := areas[id] as World
		if not is_instance_valid(w) or w == get_tree().current_scene:
			continue
		var need := Net.is_host() and Net.area_needed(id)
		if need and not w.is_inside_tree():
			_bg_port(id).add_child(w)
		elif not need and w.is_inside_tree():
			w.get_parent().remove_child(w)


func _bg_port(id: String) -> SubViewport:
	if _bg_root == null:
		_bg_root = Node.new()
		_bg_root.name = "BackgroundAreas"
		add_child(_bg_root)
	var port := _bg_ports.get(id) as SubViewport
	if port == null:
		port = SubViewport.new()
		port.world_2d = World2D.new()  # separate physics space per area
		port.size = Vector2i(64, 64)
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.audio_listener_enable_2d = false
		_bg_root.add_child(port)
		_bg_ports[id] = port
	return port


## Ensure an area exists and is in the tree (host: used when a remote player goes there).
func host_area(id: String) -> World:
	var w := get_area(id)
	if not w.is_inside_tree():
		_bg_port(id).add_child(w)
	return w


## Replace the running scene. Area worlds are just removed (kept), anything else is freed.
func _swap_scene(node: Node) -> void:
	var tree := get_tree()
	var old := tree.current_scene
	if old == node:
		return
	if old:
		if old is World:
			(old as World).on_hidden()
		tree.root.remove_child(old)
		if not areas.values().has(old):
			old.queue_free()
	tree.root.add_child(node)
	tree.current_scene = node


func _drop_areas() -> void:
	var tree := get_tree()
	for w in areas.values():
		if is_instance_valid(w):
			if w == tree.current_scene:
				continue  # freed by the next _swap_scene
			if w.is_inside_tree():
				w.get_parent().remove_child(w)
			w.queue_free()
	areas.clear()


func char_data_for(char_id: String) -> Dictionary:
	return CHARACTERS.get(char_id, CHARACTERS["red"])


## The local character's 4 tools (weapons / melee moves / summons), unlocked by level.
func tools() -> Array[Dictionary]:
	return tools_for(character)


## ------------------------------------------------------------------ skill upgrades
## the picks a player has taken for a tool, its upgrade first
func picks_on(peer: int, tool_i: int) -> Array:
	var on := (upgrades.get(peer, []) as Array).filter(func(k: int) -> bool: return k % SIDE == tool_i)
	on.sort()
	return on


## upgraded, one way or another
func has_upgrade(peer: int, tool_i: int) -> bool:
	return not picks_on(peer, tool_i).is_empty()


## {"desc", "set"} of a pick
func pick_info(char_id: String, pick: int) -> Dictionary:
	return UPGRADES[char_id][pick] if pick < SIDE else SIDE_GRADES[char_id][pick - SIDE]


## a tool's stats with everything picked for it
func upgraded_tool(peer: int, char_id: String, tool_i: int) -> Dictionary:
	var t: Dictionary = tools_for(char_id)[tool_i].duplicate()
	var on := picks_on(peer, tool_i)
	var names: Array[String] = []
	for pick: int in on:
		var info: Dictionary = pick_info(char_id, pick)["set"]
		t.merge(info, true)
		names.append(str(info["name"]).trim_suffix("+") if on.size() > 1 else str(info["name"]))
	if not names.is_empty():
		t["name"] = _joined(names)
	return t


## "VORTEX GRENADE" and "NAPALM GRENADE" make a "VORTEX + NAPALM GRENADE"
static func _joined(names: Array[String]) -> String:
	if names.size() < 2:
		return names[0]
	var last := " " + names[1].get_slice(" ", names[1].get_slice_count(" ") - 1)
	if names[0].ends_with(last):
		names[0] = names[0].trim_suffix(last)
	if names[0].begins_with("MASTER OF "):
		names[1] = names[1].trim_prefix("MASTER OF ")
	return " + ".join(names)


## could this pick be added to what the player already has?
func can_take(peer: int, char_id: String, pick: int) -> bool:
	if pick < 0 or pick >= SIDE + (SIDE_GRADES.get(char_id, []) as Array).size():
		return false
	var on := picks_on(peer, pick % SIDE)
	if pick in on or on.size() >= TOOL_PICKS:
		return false
	return not (CLASHES.get(char_id, []) as Array).any(func(c: Array) -> bool:
		return pick in c and on.any(func(k: int) -> bool: return k in c))


func picks_left(peer: int) -> int:
	return int(picks.get(peer, 0))


## ------------------------------------------------------------------ the slot machine
## It stands in the Cantina's hall (SlotMachine) and is only played there.
## Each computer brought online gives every player a chip. The machine takes chips and gives a pick among
## UPGRADE_CHOICES random upgrades: 1 chip for the first spin of the run, 2 for the second, and so on.
const UPGRADE_CHOICES := 3


## what the next spin costs; `discount` = this player owns the Loaded machine (shop)
func spin_price(peer: int, discount: bool) -> int:
	return maxi(0, int(spins.get(peer, 0)) + (0 if discount else 1))


func medkits_of(peer: int) -> int:
	return int(medkits.get(peer, 0))


## Gold's special medkits and ammo are items of their own: "medkit:pc", "ammo:s"... Each letter is something it does
## on top, one or two of them (whatever he picked for the tool that made it).
const MIXES: Dictionary = {
	"p": {"flag": "protective", "name": "PROTECTIVE", "color": Color(0.4, 0.75, 1.0), "does": "10 HP shield"},
	"c": {"flag": "creatine", "name": "CREATINE", "color": Color(1.0, 0.55, 0.35), "does": "+8 damage for 10 s"},
	"e": {"flag": "energizing", "name": "ENERGIZING", "color": Color(1.0, 0.9, 0.35), "does": "+20% speed for 10 s"},
	"x": {"flag": "explosive", "name": "EXPLOSIVE", "color": Color(1.0, 0.55, 0.2), "does": "blast of 4 damage"},
	"s": {"flag": "crippling", "name": "CRIPPLING", "color": Color(0.45, 0.85, 1.0), "does": "-20% speed"},
	"t": {"flag": "poisonous", "name": "POISONOUS", "color": Color(0.6, 1.0, 0.35), "does": "poison, +2 damage/s"},
}


## "medkit:pc" is a "medkit"...
static func base_kind(kind: String) -> String:
	return kind.get_slice(":", 0)


## ...that does "pc"
static func mix_of(kind: String) -> String:
	return kind.get_slice(":", 1) if ":" in kind else ""


static func kind_name(kind: String) -> String:
	if kind == "overcharge":
		return "OVERCHARGE CELL"
	var names: Array[String] = []
	for k in mix_of(kind):
		names.append(MIXES[k]["name"])
	return ("%s %s" % [" + ".join(names), base_kind(kind).to_upper()]).strip_edges()


## what a special one does, in words
static func mix_text(mix: String) -> String:
	var does: Array[String] = []
	for k in mix:
		does.append(MIXES[k]["does"])
	return ", ".join(does)


## is it a kind of item that can exist? (kinds come from other machines)
static func valid_kind(kind: String) -> bool:
	if not DroppedItem.COLORS.has(base_kind(kind)):
		return false
	for k in mix_of(kind):
		if not (k in "pce" if base_kind(kind) == "medkit" else base_kind(kind) == "ammo" and k in "xst"):
			return false
	return true


## the special medkits ("medkit") or ammo ("ammo") a player carries
func specials(peer: int, base: String) -> Array:
	var mine: Array = (special.get(peer, {}) as Dictionary).keys().filter(func(k: String) -> bool: return base_kind(k) == base)
	mine.sort()
	return mine


## how many of an item ("medkit", "ammo", "shield", "overcharge", "chip" or "key") a player carries; the keys are the team's
func item_count(peer: int, kind: String) -> int:
	if ":" in kind:
		return int((special.get(peer, {}) as Dictionary).get(kind, 0))
	match kind:
		"medkit":
			return medkits_of(peer)
		"shield":
			return int(shields.get(peer, 0))
		"overcharge":
			return int(cells_of.get(peer, 0))
		"ammo":
			return int(boxes.get(peer, 0))
		"chip":
			return chips_of(peer)
		"key":
			return keys
	return 0


## how many a dispenser gives at once, and for how much
static func sold_count(kind: String) -> int:
	return AMMO_FOUND if kind == "ammo" else 1


static func sold_price(kind: String) -> int:
	return Balance.price(SOLD_AS[kind])


func room_for(peer: int, kind: String) -> bool:
	return item_count(peer, kind) < MAX_STACK


## host
func add_item(peer: int, kind: String, n: int) -> void:
	var now := clampi(item_count(peer, kind) + n, 0, MAX_STACK)
	if ":" in kind:
		if not special.has(peer):
			special[peer] = {}
		special[peer][kind] = now
		if now <= 0:
			(special[peer] as Dictionary).erase(kind)
	match kind:
		"medkit":
			medkits[peer] = now
		"shield":
			shields[peer] = now
		"overcharge":
			cells_of[peer] = now
		"ammo":
			boxes[peer] = now
		"chip":
			chips[peer] = now
		"key":
			keys = now
	Net.mark_global_dirty()


## host: `peer` puts one (ammo: AMMO_FOUND) down at `at` (DroppedItem)
func drop_item(peer: int, kind: String, area: String, at: Vector2) -> void:
	if item_count(peer, kind) <= 0:
		return
	var n := mini(AMMO_FOUND, item_count(peer, kind)) if base_kind(kind) == "ammo" else 1
	add_item(peer, kind, -n)
	put_down(kind, n, area, at, peer)


## host: something lies on the ground there. `by`: who has to step away before he can pick it up
func put_down(kind: String, n: int, area: String, at: Vector2, by: int = 0) -> void:
	var id := 1
	while drops.has(id):
		id += 1
	drops[id] = [area, kind, at, by, n]
	Net.mark_global_dirty()


func pick_drop(id: int) -> void:
	drops.erase(id)
	Net.mark_global_dirty()


## the credits of the player at this machine
func spend_credits(n: int) -> void:
	credits = maxi(0, credits - n)
	_save_progress()


func chips_of(peer: int) -> int:
	return int(chips.get(peer, 0))


## rerolls left this run for the player at this machine
func rerolls_left(peer: int) -> int:
	return perks.filter(func(k: String) -> bool: return k.begins_with("reroll")).size() - int(rerolls.get(peer, 0))


## The upgrades drawn for the player at this machine, among everything they could add: upgrades and the
## side-grades they own. It depends on the run, on how many they have and on the rerolls used: quitting and
## coming back doesn't change it. A reroll never gives the same set again (when there's more to draw from).
func upgrade_offers(peer: int, char_id: String) -> Array[int]:
	var all := upgrade_pool(peer, char_id)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d upgrade %d %s" % [run_seed, (upgrades.get(peer, []) as Array).size(), _save_key(peer)])
	var out := _draw_offers(all, r)
	for k in int(rerolls.get(peer, 0)):
		var before := out.duplicate()
		before.sort()
		for attempt in 30:
			out = _draw_offers(all, r)
			var now := out.duplicate()
			now.sort()
			if now != before:
				break
	return out


## every upgrade and owned side-grade the player at this machine could still add
func upgrade_pool(peer: int, char_id: String) -> Array[int]:
	var all: Array[int] = []
	for pick in SIDE + (SIDE_GRADES.get(char_id, []) as Array).size():
		if (pick < SIDE or pick - SIDE in (sides.get(char_id, []) as Array)) and can_take(peer, char_id, pick):
			all.append(pick)
	return all


func _draw_offers(all: Array[int], r: RandomNumberGenerator) -> Array[int]:
	var pool := all.duplicate()
	var out: Array[int] = []
	while out.size() < UPGRADE_CHOICES and not pool.is_empty():
		out.append(pool.pop_at(r.randi() % pool.size()))
	return out


## host: a computer came online, a chip for everyone
func grant_chips() -> void:
	for peer in Net.player_ids():
		chips[peer] = chips_of(peer) + 1
	Net.mark_global_dirty()


## host: `peer` pays for a spin
func spin(peer: int, discount: bool) -> void:
	var price := spin_price(peer, discount)
	if chips_of(peer) < price or picks_left(peer) > 0:
		return
	chips[peer] = chips_of(peer) - price
	spins[peer] = int(spins.get(peer, 0)) + 1
	picks[peer] = 1
	_slot_changed()


## host: `peer` draws again
func reroll(peer: int) -> void:
	if picks_left(peer) > 0:
		rerolls[peer] = int(rerolls.get(peer, 0)) + 1
		_slot_changed()


func _slot_changed() -> void:
	Net.mark_global_dirty()
	if save_area != "":
		save_run(save_area)


## kills Purple learned from in his Visions. `what`: "speed" (+1% saber attack speed each), "strength" (+1 saber
## damage) or "vitality" (+1 max health); no limit
func learned(peer: int, what: String) -> int:
	return int((mastery.get(peer, {}) as Dictionary).get(what, 0))


## host
func learn(peer: int, what: String) -> void:
	if not mastery.has(peer):
		mastery[peer] = {}
	mastery[peer][what] = learned(peer, what) + 1
	if what == "vitality":
		relics_version += 1  # everyone's max health is worked out again
	Net.mark_global_dirty()


## host: apply a player's choice
func choose_upgrade(peer: int, pick: int) -> void:
	if picks_left(peer) <= 0 or not can_take(peer, Net.char_of(peer), pick):
		return
	var list: Array = upgrades.get(peer, [])
	list.append(pick)
	upgrades[peer] = list
	if list.size() >= 4 and Net.is_host():
		Net.award(peer, "jackpot")
	picks[peer] = picks_left(peer) - 1
	upgrades_version += 1
	Net.mark_global_dirty()
	for id in areas:
		var w := areas[id] as World
		var p := w.player_by_peer(peer)
		if p:
			p.on_upgrade(pick % SIDE)
	if Net.is_host() and save_area != "":
		save_run(save_area)  # the pick is kept too, not just the computers


func tools_for(char_id: String) -> Array[Dictionary]:
	match char_id:
		"green":
			return GREEN_TOOLS
		"white":
			return WHITE_TOOLS
		"purple":
			return PURPLE_TOOLS
		"gold":
			return GOLD_TOOLS
	return WEAPONS


func add_xp(amount: int) -> void:
	if not Net.is_host():
		return  # the host owns XP and shares it
	set_xp(xp + amount)
	Net.mark_global_dirty()


## shared team XP (also applied on clients when the host broadcasts it)
func set_xp(value: int) -> void:
	xp = value
	while level < MAX_LEVEL and xp >= XP_LEVELS[level]:
		level += 1
		leveled_up.emit(level)
	xp_changed.emit()


func xp_progress() -> float:
	if level >= MAX_LEVEL:
		return 1.0
	var lo := XP_LEVELS[level - 1]
	var hi := XP_LEVELS[level]
	return clampf(float(xp - lo) / float(hi - lo), 0.0, 1.0)


func say(text: String, color: Color = Color(0.55, 0.95, 1.0)) -> void:
	message.emit(text, color)


func has_joypad() -> bool:
	return Input.get_connected_joypads().size() > 0 and not using_mouse


## Label for fixed menu buttons, depending on the active device.
func btn(pad: String, key: String) -> String:
	return "(" + pad + ")" if has_joypad() else "[" + key + "]"


## Label of the current binding of an action, for the active device.
func btn_for(action: String) -> String:
	var b: Array = bindings.get(action, [{}, {}])
	var pad := has_joypad()
	var d: Dictionary = b[1] if pad else b[0]
	if d.is_empty():
		d = b[0] if pad else b[1]
	var n := binding_name(d)
	return "(" + n + ")" if pad else "[" + n + "]"


func _input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	var jm := event as InputEventJoypadMotion
	if mm != null and mm.relative.length() > 2.0:
		using_mouse = true
	elif event is InputEventMouseButton or event is InputEventKey:
		using_mouse = true
	elif event is InputEventJoypadButton:
		using_mouse = false
	elif jm != null and absf(jm.axis_value) > 0.4:
		using_mouse = false


# ------------------------------------------------------------------ bindings
static func binding_to_event(d: Dictionary) -> InputEvent:
	match str(d.get("t", "")):
		"key":
			var k := InputEventKey.new()
			if d.get("label", false):
				k.keycode = int(d["c"]) as Key
			else:
				k.physical_keycode = int(d["c"]) as Key
			k.device = -1
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(d["b"]) as MouseButton
			m.device = -1
			return m
		"btn":
			var b := InputEventJoypadButton.new()
			b.button_index = int(d["b"]) as JoyButton
			b.device = -1
			return b
		"axis":
			var a := InputEventJoypadMotion.new()
			a.axis = int(d["a"]) as JoyAxis
			a.axis_value = float(d["v"])
			a.device = -1
			return a
	return null


## Turns a captured event into a binding dict ({} if it can't be bound).
## pad = true accepts controller input only, false accepts keyboard/mouse only.
static func event_to_binding(event: InputEvent, pad: bool) -> Dictionary:
	var k := event as InputEventKey
	var m := event as InputEventMouseButton
	var b := event as InputEventJoypadButton
	var a := event as InputEventJoypadMotion
	if not pad:
		if k != null and k.pressed and not k.echo:
			var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			return {"t": "key", "c": int(code)}
		if m != null and m.pressed:
			return {"t": "mouse", "b": int(m.button_index)}
	else:
		if b != null and b.pressed:
			return {"t": "btn", "b": int(b.button_index)}
		if a != null and absf(a.axis_value) > 0.6:
			return {"t": "axis", "a": int(a.axis), "v": signf(a.axis_value)}
	return {}


static func binding_name(d: Dictionary) -> String:
	match str(d.get("t", "")):
		"key":
			if d.get("label", false):
				return OS.get_keycode_string(int(d["c"]) as Key)
			# show the label printed on the user's keyboard (AZERTY, QWERTZ...)
			return OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(int(d["c"]) as Key))
		"mouse":
			var names := {MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click",
				MOUSE_BUTTON_MIDDLE: "Middle click", MOUSE_BUTTON_WHEEL_UP: "Wheel up",
				MOUSE_BUTTON_WHEEL_DOWN: "Wheel down"}
			return names.get(int(d["b"]), "Mouse %d" % int(d["b"]))
		"btn":
			return PAD_BUTTON_NAMES.get(int(d["b"]), "Button %d" % int(d["b"]))
		"axis":
			var ax := int(d["a"])
			var neg := float(d["v"]) < 0.0
			match ax:
				JOY_AXIS_LEFT_X:
					return "L stick left" if neg else "L stick right"
				JOY_AXIS_LEFT_Y:
					return "L stick up" if neg else "L stick down"
				JOY_AXIS_RIGHT_X:
					return "R stick left" if neg else "R stick right"
				JOY_AXIS_RIGHT_Y:
					return "R stick up" if neg else "R stick down"
				JOY_AXIS_TRIGGER_LEFT:
					return "LT"
				JOY_AXIS_TRIGGER_RIGHT:
					return "RT"
			return "Axis %d%s" % [ax, "-" if neg else "+"]
	return "—"


## slot 0 = keyboard/mouse, 1 = controller. An input used by another action in
## the same slot is removed from it, so one input never triggers two actions.
func set_binding(action: String, slot: int, d: Dictionary) -> void:
	if not d.is_empty():
		for other in bindings:
			if other != action and bindings[other][slot] == d:
				bindings[other][slot] = {}
	bindings[action][slot] = d
	apply_bindings()
	save_settings()


func reset_bindings() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	apply_bindings()
	save_settings()


func apply_bindings() -> void:
	for spec in ACTIONS:
		var action: String = spec[0]
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, spec[2])
		for d in bindings[action]:
			var e := binding_to_event(d)
			if e != null:
				InputMap.action_add_event(action, e)
	# fixed extras that can't be rebound
	_add_event("prev_weapon", _mouse(MOUSE_BUTTON_WHEEL_UP))
	_add_event("next_weapon", _mouse(MOUSE_BUTTON_WHEEL_DOWN))
	_add_event("pause", _key(KEY_ESCAPE))


func load_settings() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		auto_aim = bool(cfg.get_value("game", "auto_aim", false))
		tape = str(cfg.get_value("game", "tape", FIRST_TAPE))
		Graphics.read(cfg)
		for spec in ACTIONS:
			var saved: Variant = cfg.get_value("bindings", spec[0], [])
			if saved is Array and saved.size() == 2 and saved[0] is Dictionary and saved[1] is Dictionary:
				bindings[spec[0]] = saved
	# older saves bound the map to the *position* of M (the comma key on AZERTY): use the letter
	var old_map := {"t": "key", "c": KEY_M}
	if bindings["map"].size() > 0 and bindings["map"][0] == old_map:
		bindings["map"][0] = DEFAULT_BINDINGS["map"][0].duplicate()
	apply_bindings()
	Graphics.apply(get_tree().root)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for action in bindings:
		cfg.set_value("bindings", action, bindings[action])
	cfg.set_value("game", "auto_aim", auto_aim)
	cfg.set_value("game", "tape", tape)
	Graphics.write(cfg)
	write(cfg, SETTINGS_PATH)


# ------------------------------------------------------------------ fixed input (menus)
func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.device = -1
	return e


func _jb(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	return e


func _ja(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	e.device = -1
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.device = -1
	return e


func _add_event(action: String, e: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)
	if not InputMap.action_has_event(action, e):
		InputMap.action_add_event(action, e)


func _setup_fixed_input() -> void:
	for a in ["confirm", "back"]:
		if InputMap.has_action(a):
			InputMap.erase_action(a)
	for e in [_jb(JOY_BUTTON_A), _jb(JOY_BUTTON_START), _key(KEY_ENTER), _key(KEY_SPACE)]:
		_add_event("confirm", e)
	for e in [_jb(JOY_BUTTON_B), _jb(JOY_BUTTON_BACK), _key(KEY_BACKSPACE), _key(KEY_ESCAPE)]:
		_add_event("back", e)
	# menu navigation with the left stick and B, on top of Godot's arrows / d-pad / A
	_add_event("ui_up", _ja(JOY_AXIS_LEFT_Y, -1.0))
	_add_event("ui_down", _ja(JOY_AXIS_LEFT_Y, 1.0))
	_add_event("ui_left", _ja(JOY_AXIS_LEFT_X, -1.0))
	_add_event("ui_right", _ja(JOY_AXIS_LEFT_X, 1.0))
	_add_event("ui_accept", _jb(JOY_BUTTON_A))
	_add_event("ui_cancel", _jb(JOY_BUTTON_B))


# ------------------------------------------------------------------ UI theme
var _theme: Theme


## Shared look for menus: dark panels, cyan focus outline.
func ui_theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 11
	TermStyle.dress(_theme)
	_theme.set_color("font_outline_color", "Label", Color.BLACK)
	_theme.set_constant("outline_size", "Label", 4)
	return _theme
