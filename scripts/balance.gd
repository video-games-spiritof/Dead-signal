extends Node
## Balance overrides from the STATS menu (title screen), for testing the game's balance.
## Saved to user://balance.cfg as soon as they change, so they survive a restart.
## Only changed values are stored: a value set back to its default is removed.
##
## Shop: what each kind of thing costs (0 = free, to try everything).
## Characters: HP and speed (absolute), damage and attack speed (% of normal).
## Monsters and bosses: HP and XP (absolute), speed and damage (% of normal).
## Monster damage covers everything a monster deals: hits, shots, globs, the pools and trails it
## leaves, drains (World.hostile_mult). Online, the host's values rule the monsters.

const PATH := "user://balance.cfg"

## stat id -> [label, step, min, max, decimals, unit]
const CHAR_STATS := {
	"hp": ["HP", 1.0, 1.0, 999.0, 0, ""],
	"speed": ["SPEED", 2.0, 10.0, 400.0, 1, " px/s"],
	"dmg": ["DAMAGE", 5.0, 0.0, 1000.0, 0, " %"],
	"atk": ["ATTACK SPEED", 5.0, 10.0, 1000.0, 0, " %"],
}
const MONSTER_STATS := {
	"hp": ["HP", 1.0, 1.0, 99999.0, 1, ""],
	"speed": ["SPEED", 5.0, 0.0, 1000.0, 0, " %"],
	"dmg": ["DAMAGE", 5.0, 0.0, 1000.0, 0, " %"],
	"xp": ["XP", 1.0, 0.0, 999.0, 0, ""],
}

const SHOP_STATS := {
	"side": ["SIDE-GRADE", 100.0, 0.0, 999999.0, 0, " credits"],
	"half": ["KEY HALF", 100.0, 0.0, 999999.0, 0, " credits"],
	"chest": ["CHEST", 100.0, 0.0, 999999.0, 0, " credits"],
	"reroll": ["SLOT REROLL", 100.0, 0.0, 999999.0, 0, " credits"],
	"discount": ["SLOT DISCOUNT", 100.0, 0.0, 999999.0, 0, " credits"],
	"loyal": ["LOYAL CUSTOMER", 100.0, 0.0, 999999.0, 0, " credits"],
	"reoffer": ["SECOND OFFER", 100.0, 0.0, 999999.0, 0, " credits"],
	"card4": ["FOURTH CARD", 100.0, 0.0, 999999.0, 0, " credits"],
	"tape": ["MUSIC TAPE", 100.0, 0.0, 999999.0, 0, " credits"],
	"kit": ["SOLDIER KIT", 100.0, 0.0, 999999.0, 0, " credits"],
	"deal": ["DEAL CONTRACT", 100.0, 0.0, 999999.0, 0, " credits"],
	"drug_medkit": ["DISPENSER MEDKIT", 10.0, 0.0, 999999.0, 0, " credits"],
	"drug_shield": ["DISPENSER SHIELD", 10.0, 0.0, 999999.0, 0, " credits"],
	"ammo_pack": ["DISPENSER AMMO X10", 10.0, 0.0, 999999.0, 0, " credits"],
	"overcharge": ["DISPENSER OVERCHARGE", 10.0, 0.0, 999999.0, 0, " credits"],
	"memorial": ["MEMORIAL OFFERING", 1000.0, 0.0, 999999.0, 0, " credits"],
}

## [kind, name] in menu order (kinds are World.create_enemy's)
const MONSTERS: Array = [
	["zombie", "Shambler"], ["dog", "Hell dog"], ["mutant", "Mutated hound"], ["baby", "Undead baby"],
	["fury_baby", "Fury baby"], ["robot", "Sentry robot"], ["drone", "Turret drone"], ["spitter", "Spitter"],
	["mimic", "Mimic"], ["patient", "Straitjacket patient"], ["screamer", "Screamer"],
	["skeleton", "Skeleton archer"], ["wraith", "Wraith"], ["skeleton_mage", "Skeleton mage"],
	["cocoon", "Brood Queen's cocoon"], ["mech_spider", "Mechanical spider"], ["purple_clone", "Purple's clone"], ["death", "The Death"],
	["rogue_wolf", "White's wolf"], ["rogue_turret", "White's turret"], ["rogue_mine", "White's mine"],
]
const BOSSES: Array = [
	["boss", "Meat-bag guardian"], ["banshee_boss", "The Banshee"], ["prisoner_boss", "The Prisoner"],
	["ravener", "The Ravener"], ["foreman", "The Foreman"], ["queen", "The Brood Queen"], ["doctor", "The Head Doctor"],
	["lich", "The Lich"], ["conquest", "Conquest"], ["war", "War"], ["famine", "Famine"],
	["pale_rider", "Death (pale rider)"], ["purple_boss", "Purple"],
	["green_boss", "Green (his cell)"], ["white_boss", "White (his cell)"],
]

var overrides: Dictionary = {}  ## entry id ("red", "zombie"...) -> {stat: value}
var _defaults: Dictionary = {}  ## entry id -> {stat: value} (monsters read once from a fresh instance)


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for id in cfg.get_sections():
		var d := {}
		for key in cfg.get_section_keys(id):
			d[key] = float(cfg.get_value(id, key))
		overrides[id] = d


func save() -> void:
	var cfg := ConfigFile.new()
	for id in overrides:
		for key in overrides[id]:
			cfg.set_value(id, key, overrides[id][key])
	Game.write(cfg, PATH)


func is_character(id: String) -> bool:
	return Game.CHARACTERS.has(id)


func stats_of(id: String) -> Dictionary:
	if id == "shop":
		return SHOP_STATS
	return CHAR_STATS if is_character(id) else MONSTER_STATS


## the game's own value of a stat
func default_value(id: String, stat: String) -> float:
	if not _defaults.has(id):
		_defaults[id] = _read_defaults(id)
	return float(_defaults[id].get(stat, 0.0))


## a price in the shop (a SHOP_STATS key)
func price(what: String) -> int:
	return int(value("shop", what))


func _read_defaults(id: String) -> Dictionary:
	if id == "shop":
		return Game.PRICES
	if is_character(id):
		var c: Dictionary = Game.CHARACTERS[id]
		return {"hp": float(c["hp"]), "speed": float(c["speed"]), "dmg": 100.0, "atk": 100.0}
	var e := World.create_enemy(id)
	var d := {"hp": e.max_hp, "speed": 100.0, "dmg": 100.0, "xp": float(e.xp_value)}
	e.free()
	return d


func value(id: String, stat: String) -> float:
	var o: Dictionary = overrides.get(id, {})
	return float(o[stat]) if o.has(stat) else default_value(id, stat)


func is_modified(id: String, stat: String = "") -> bool:
	if stat == "":
		return overrides.has(id)
	return (overrides.get(id, {}) as Dictionary).has(stat)


func set_value(id: String, stat: String, v: float) -> void:
	var spec: Array = stats_of(id)[stat]
	v = clampf(snappedf(v, pow(10.0, -int(spec[4]))), float(spec[2]), float(spec[3]))
	var o: Dictionary = overrides.get(id, {})
	if is_equal_approx(v, default_value(id, stat)):
		o.erase(stat)
	else:
		o[stat] = v
	if o.is_empty():
		overrides.erase(id)
	else:
		overrides[id] = o
	save()


func reset(id: String) -> void:
	overrides.erase(id)
	save()


func reset_all() -> void:
	overrides.clear()
	save()


## a character's stat as the game uses it (hp, speed; dmg and atk in %)
func char_stat(char_id: String, stat: String) -> float:
	if not is_character(char_id):
		char_id = "red"
	return value(char_id, stat)


## World.add_enemy: a monster's overrides, on top of what its script set
func apply_monster(e: Enemy) -> void:
	var o: Dictionary = overrides.get(e.kind, {})
	if o.is_empty():
		return
	if o.has("hp"):
		e.max_hp = float(o["hp"])
		e.hp = e.max_hp
	if o.has("speed"):
		e.speed_mult = float(o["speed"]) / 100.0
	if o.has("dmg"):
		e.dmg_mult = float(o["dmg"]) / 100.0
	if o.has("xp"):
		e.xp_value = int(o["xp"])
