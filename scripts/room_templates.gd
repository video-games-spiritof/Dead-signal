class_name RoomTemplates
extends RefCounted
## Hand-designed layouts stamped into the rooms of ShipMaps (MapGen.stamps, World._apply_stamps):
## - ARENAS: the boss room's layout (21 x 16), centred in it.
## - SET_PIECES: one landmark per area (10 x 8).
## - RELIC_ROOMS: where each area's hidden relic stands (10 x 8).
## - MERCHANT_ROOM: the devil deal merchant's room (11 x 8).
## Legend:  . floor   # pillar / wall (solid, casts shadows)   o p  themed props (solid cover, see
##          "props")   ~ hazard floor (see "hazard")   C clear spot in the middle of the north wall
##          B boss start (arena, vault)   R relic (relic room)   D vault door (floor until it opens)
##          M merchant (his money table stands on the next row)
## "round": true makes each block of props one round column (round collision and shadow).
## Rules every layout follows (tools/check_templates.py): the outer ring stays clear (corridors can
## enter anywhere) and every floor cell is reachable; MapGen also undoes a stamp that would cut
## the map. Keep gaps of 3+ cells around arena pillars so the big bosses fit through. Prop runs: a run of the same symbol is one solid block, with
## sprites spread along it.

const ARENAS: Dictionary = {
	"dormitory": {"name": "The Barracks", "props": {"o": "pillar"}, "round": true, "rows": [
		".........C...........",
		".....................",
		".....................",
		".....................",
		".....................",
		"...oo..........oo....",
		"...oo..........oo....",
		".....................",
		".........B...........",
		".....................",
		".....................",
		"...oo..........oo....",
		"...oo..........oo....",
		".....................",
		".....................",
		".....................",
	]},
	"laboratory": {"name": "Specimen Hall", "props": {}, "rows": [
		".........C...........",
		".....................",
		".....................",
		"...##..........##....",
		"...##..........##....",
		".....................",
		".....................",
		".....................",
		".........B...........",
		".....................",
		".....................",
		"...##..........##....",
		"...##..........##....",
		".....................",
		".....................",
		".....................",
	]},
	"prison": {"name": "The Yard", "props": {}, "rows": [
		".........C...........",
		".....................",
		".....................",
		"...###........###....",
		"...###........###....",
		".....................",
		".....................",
		".....................",
		".........B...........",
		".....................",
		".....................",
		"...###........###....",
		"...###........###....",
		".....................",
		".....................",
		".....................",
	]},
	"junkyard": {"name": "The Crusher Yard", "props": {"o": "car_stack"}, "rows": [
		".........C...........",
		".....................",
		".....................",
		"..oo.............oo..",
		".....................",
		".....................",
		"......#.......#......",
		".....................",
		".........B...........",
		"......#.......#......",
		".....................",
		".....................",
		"..oo.............oo..",
		".....................",
		".....................",
		".....................",
	]},
	"bridge": {"name": "The Hatchery", "props": {}, "hazard": "acid", "rows": [
		".........C...........",
		".....................",
		".....................",
		"....#..........#.....",
		"...~#~........~#~....",
		".....................",
		".....................",
		".....................",
		".........B...........",
		".....................",
		".....................",
		"...~#~........~#~....",
		"....#..........#.....",
		".....................",
		".....................",
		".....................",
	]},
	"asylum": {"name": "Operating Theatre", "props": {"o": "optable"}, "rows": [
		".........C...........",
		".....................",
		".....................",
		".....#........#......",
		".....................",
		".....................",
		"..#......oo.......#..",
		".....................",
		".....................",
		"..#......B........#..",
		".....................",
		".....................",
		".....#........#......",
		".....................",
		".....................",
		".....................",
	]},
	"crypt": {"name": "The Tomb", "props": {"o": "sarcophagus"}, "rows": [
		".........C...........",
		".....................",
		".....................",
		"...oo..........oo....",
		".....................",
		".....................",
		"..o......##.......o..",
		"..o......##.......o..",
		".....................",
		".....................",
		".....................",
		".........B...........",
		"...oo..........oo....",
		".....................",
		".....................",
		".....................",
	]},
}

const SET_PIECES: Dictionary = {
	"dormitory": {"name": "Shower Block", "props": {}, "rows": [
		"..........",
		".#.#.#.#..",
		".#.#.#.#..",
		"..........",
		"..........",
		".#.#.#.#..",
		".#.#.#.#..",
		"..........",
	]},
	"laboratory": {"name": "Cryo Vault", "props": {"o": "cryo_pod"}, "rows": [
		"..........",
		".oo..oo...",
		"..........",
		"..........",
		".oo..oo...",
		"..........",
		"..........",
		"..........",
	]},
	"prison": {"name": "Solitary Wing", "props": {}, "rows": [
		"..........",
		".#.#.#.#..",
		".#.#.#.#..",
		"..........",
		".#.#.#.#..",
		".#.#.#.#..",
		"..........",
		"..........",
	]},
	"cantina": {"name": "The Kitchen", "props": {"o": "counter"}, "rows": [
		"..........",
		".oooooo...",
		"..........",
		"..........",
		"...oooooo.",
		"..........",
		"..........",
		"..........",
	]},
	"junkyard": {"name": "Oil Pits", "props": {"o": "tires"}, "hazard": "oil", "rows": [
		"..........",
		".o..~~..o.",
		"....~~....",
		"....~~....",
		"....~~....",
		".o..~~..o.",
		"..........",
		"..........",
	]},
	"bridge": {"name": "Command Room", "props": {"o": "console", "p": "chair"}, "rows": [
		"..........",
		"..oooooo..",
		".o......o.",
		".o..p...o.",
		".o......o.",
		"..........",
		"..........",
		"..........",
	]},
	"asylum": {"name": "Padded Cells", "props": {}, "rows": [
		"..........",
		".##..##...",
		".#....#...",
		"..........",
		"..........",
		".#....#...",
		".##..##...",
		"..........",
	]},
	"crypt": {"name": "The Ossuary", "props": {}, "decor": "bones", "rows": [
		"..........",
		".#.#.#.#..",
		"..........",
		"..........",
		".#.#.#.#..",
		"..........",
		"..........",
		"..........",
	]},
}

const RELIC_ROOMS: Dictionary = {
	"laboratory": {"name": "Serum Store", "props": {"o": "shelf", "p": "optable"}, "rows": [
		"..........",
		".o..R...o.",
		".o......o.",
		"..........",
		"..pp..pp..",
		"..........",
		".o......o.",
		"..........",
	]},
	"prison": {"name": "Warden's Office", "props": {"o": "locker", "p": "table"}, "rows": [
		"..........",
		".o..R...o.",
		"..........",
		"...pppp...",
		"..........",
		".#......#.",
		".#......#.",
		"..........",
	]},
	"cantina": {"name": "Staff Room", "props": {"p": "table"}, "rows": [
		"..........",
		"....R.....",
		"..........",
		".pp....pp.",
		"..........",
		".pp....pp.",
		"..........",
		"..........",
	]},
	"junkyard": {"name": "Scrapper's Shack", "props": {"o": "workbench", "p": "rust_drum"}, "rows": [
		"..........",
		".oo.R..oo.",
		"..........",
		".p......p.",
		"..........",
		".oo....oo.",
		"..........",
		"..........",
	]},
	"bridge": {"name": "Commander's Quarters", "props": {"o": "console", "p": "bunk"}, "rows": [
		"..........",
		".o..R...o.",
		"..........",
		".pp.......",
		"..........",
		"......oo..",
		"..........",
		"..........",
	]},
	"asylum": {"name": "Pharmacy", "props": {"o": "shelf", "p": "wheelchair"}, "rows": [
		"..........",
		".oo..R.oo.",
		"..........",
		".o......o.",
		".o......o.",
		"..........",
		"...p..p...",
		"..........",
	]},
	"crypt": {"name": "Chapel", "props": {"o": "pew", "p": "candles"}, "rows": [
		"..........",
		"..p.R.p...",
		"..........",
		".ooo..ooo.",
		"..........",
		".ooo..ooo.",
		"..........",
		"..........",
	]},
}


## a layout by its stamp id: arena | set | relic | vault | merchant
static func layout(id: String, area: String) -> Dictionary:
	match id:
		"arena":
			return ARENAS[area]
		"set":
			return SET_PIECES[area]
		"relic":
			return RELIC_ROOMS[area]
		"vault":
			return VAULTS[area]
	return MERCHANT_ROOM["any"]


static func size_of(t: Dictionary) -> Vector2i:
	var rows: Array = t["rows"]
	return Vector2i(str(rows[0]).length(), rows.size())


## cells holding `symbol` in a template, as offsets from its top-left corner
static func cells(t: Dictionary, symbol: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rows: Array = t["rows"]
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			if row[x] == symbol:
				out.append(Vector2i(x, y))
	return out


## The Dormitory vault (22 x 16): a sealed hall inside its room (a ring of wall) with one door (D)
## that opens with the three floppy disks (Game.VAULT_KEYS). The rider of the apocalypse waits at B.
const VAULTS: Dictionary = {
	"dormitory": {"name": "The Vault", "props": {"o": "pillar"}, "round": true, "rows": [
		"......................",
		".####################.",
		".#..................#.",
		".#..................#.",
		".#..oo..........oo..#.",
		".#..oo..........oo..#.",
		".#..................#.",
		".#.........B........#.",
		".#..................#.",
		".#..................#.",
		".#..oo..........oo..#.",
		".#..oo..........oo..#.",
		".#..................#.",
		".#..................#.",
		".#########DDD########.",
		"......................",
	]},
}


## The devil deal merchant's room, the same in every area ("any"). Nothing spawns in it.
const MERCHANT_ROOM: Dictionary = {
	"any": {"name": "The Merchant", "props": {"p": "candles"}, "rows": [
		"...........",
		".p.......p.",
		".....M.....",
		"...........",
		"...........",
		".p.......p.",
		"...........",
		"...........",
	]},
}
