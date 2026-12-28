class_name RoomLayouts
extends RefCounted
## The rooms whose furniture is placed by hand, always the same: area -> room (its name in ShipMaps) -> what's in it.
## An area listed here gets nothing at random any more: no furniture, bodies, debris or floor grates but what's written.
##
## Places read like a chessboard: a letter for the column (A = against the west wall), a number for the row
## (1 = against the north wall, 0 = in the corridor beyond it); after Z comes AA. "S10-S11" is the middle of the two. Each entry is [what, where, side it faces]:
## "south" (the default), "east", "north" or "west". A bed's side is where its foot is, a chair's where its back is.
## - "vent": a grate in the floor, one a room at most.
## - "neon": a tube on the north wall that keeps failing. - "lamp": a warm one, above. - "meat_rail": from one place to the other, under the ceiling. - "poster": Gold's, on the north wall.
## - "chairs_round": the poker room's, how many, and how far from there, in tiles.
## - "target_down": an angle, and how many lie under it.
## - "corpse": the side is where the head points; blood under it, none around.
## Rules: drawers go next to a bed, lockers together (Stashes.MOST_IN_ALL an area). Dormitory: beds only in the rooms called
## one ("... room"), every locker in the storage but the sergeant's and the trainees'.

const FACING := {"south": 0.0, "east": 90.0, "north": 180.0, "west": 270.0}
## solid part of each, px, and whether everything but feet passes over it; no entry: not solid
const SOLID := {
	"bunk": [Vector2(14, 24), true], "locker": [Vector2(12, 8), false], "drawers": [Vector2(16, 8), false],
	"desk": [Vector2(26, 9), false], "chair": [Vector2(10, 10), true], "bench": [Vector2(22, 7), true], "candles": [Vector2(7, 7), true],
	"shelf": [Vector2(44, 9), false], "crates": [Vector2(40, 11), false], "bookshelf": [Vector2(16, 8), false],
	"sofa": [Vector2(37, 11), true], "low_table": [Vector2(20, 10), true], "tv": [Vector2(24, 9), true],
	"inventory": [Vector2(50, 21), true], "sand_spill": [Vector2(15, 9), true],
	"computer_desk": [Vector2(26, 9), false], "long_bench": [Vector2(44, 7), true], "hall_table": [Vector2(32, 17), true], "mess_chair": [Vector2(8, 8), true],
	"coffee_table": [Vector2(54, 16), true], "mess_table": [Vector2(58, 24), true], "table": [Vector2(22, 8), false],
	"chair_pile": [Vector2(28, 11), false], "meat": [Vector2(14, 11), false], "smoke_table": [Vector2(58, 24), true], "round_table": [Vector2(28, 24), true], "poker_table": [Vector2(34, 28), true], "poker_chair": [Vector2(10, 10), true], "paper_table": [Vector2(62, 28), true], "meat_table": [Vector2(40, 13), true],
}
## how far from the wall behind it something stands, px off the middle of its cell
const BACK := 2.0
## what is left of the stains and the rust on the walls, floors and furniture of these areas (1 = as everywhere else)
const GRIME := {"dormitory": 0.1, "cantina": 0.1}

## the floor of the rooms that don't have their area's: a View3D.FLOORS tile
const FLOORS := {"cantina": {"kitchen": 30, "metro": 0}}

## rooms whose walls aren't their area's: [colour, trim, look] (as in View3D.WALLS)
const WALLS := {"cantina": {"kitchen": [Color(.44, .48, .50), Color(.30, .33, .35), "panels"]}}

const ROOMS := {
	"dormitory": {
		"start": [
			["bunk", "A12-A13", "north"], ["drawers", "B13", "north"], ["bunk", "D12-D13", "north"], ["drawers", "E13", "north"],
			["bunk", "G12-G13", "north"], ["drawers", "H13", "north"], ["bunk", "J12-J13", "north"], ["drawers", "K13", "north"],
			["bunk", "M12-M13", "north"], ["drawers", "N13", "north"], ["bunk", "P12-P13", "north"], ["drawers", "Q13", "north"],
			["bookshelf", "B1"], ["bookshelf", "C1"], ["bookshelf", "D1"], ["bookshelf", "E1"], ["locker", "P1"], ["locker", "Q1"],
		],
		"hub": [
			["corpse", "S10-S11", "north"], ["vent", "T10"], ["coffee_table", "B3-E3"],
			["hall_table", "I5", "south", 1], ["mess_chair", "H4-I4", "north"], ["mess_chair", "I4-J4", "north"], ["mess_chair", "H6-I6"], ["mess_chair", "I6-J6"],
			["hall_table", "P5", "south", 2], ["mess_chair", "O4-P4", "north"], ["mess_chair", "P4-Q4", "north"], ["mess_chair", "O6-P6"], ["mess_chair", "P6-Q6"],
			["hall_table", "I11", "south", 3], ["mess_chair", "H10-I10", "north"], ["mess_chair", "I10-J10", "north"], ["mess_chair", "H12-I12"], ["mess_chair", "I12-J12"],
			["hall_table", "P11", "south", 4], ["mess_chair", "O10-P10", "north"], ["mess_chair", "P10-Q10", "north"], ["mess_chair", "O12-P12"], ["mess_chair", "P12-Q12"],
		],
		"bunks": [
			["locker", "O1"], ["locker", "P1"], ["locker", "Q1"], ["locker", "R1"], ["locker", "S1"], ["locker", "T1"], ["locker", "U1"], ["locker", "V1"],
			["shelf", "A1-C1"], ["shelf", "D1-F1"], ["shelf", "G1-I1"],
			["crates", "S9-U9"], ["crates", "S10-U10"], ["vent", "R6"], ["neon", "K1-L1"],
			["inventory", "K5-L6"], ["chair", "J4", "north"], ["chair", "K4-L4", "north"], ["chair", "M4", "north"], ["chair", "J7"], ["chair", "K7-L7"], ["chair", "M7"],
		],
		"merchant": [["candles", "A1"], ["candles", "M1"]],
		"metro": [["long_bench", "C10-D10", "north"], ["long_bench", "M10-N10", "north"], ["vent", "O5"]],
		"boss": [
			["target_down", "T2", 14, 0], ["target_down", "V2", -24, 1], ["target_down", "U3", 98, 2], ["target_down", "T4", -38, 0], ["target_down", "W4", 6, 0],
			["sand_spill", "R3"], ["crates", "U19-W19", "north"], ["vent", "L10"],
		],
		"guard": [["desk", "A1-B1"], ["chair", "B2"], ["corpse", "C4-C5", "north"], ["papers", "C4-C5", "south"]],
		"computer": [["desk", "A1-B1"], ["chair", "B2"], ["tv", "H1-J1"], ["low_table", "H3-J3"], ["sofa", "H5-J5", "north"]],
		"key": [
			["bunk", "A6-A7", "north"], ["drawers", "B7", "north"], ["locker", "C1"], ["corpse", "G5", "east"],
			["computer_desk", "A1-B1"], ["chair", "A2-B2"], ["poster", "G1-H1"],
		],
	},
	"cantina": {
		# the kitchen in its corner is World._set_up_kitchen's
		"hall": [
			["mess_table", "E15"], ["mess_table", "L15"], ["mess_table", "S15"], ["mess_table", "Z15"],
			["mess_table", "E20"], ["mess_table", "L20"], ["mess_table", "S20"], ["mess_table", "Z20"],
			["lamp", "H17-I18"], ["lamp", "V17-W18"], ["round_table", "C5"], ["welcome", "J0"],  # row 0: in the corridor
			 ["locker", "B1"], ["locker", "C1"], ["locker", "D1"], ["chair_pile", "G1-H1"],
		],
		# the cool room
		"kitchen": [
			["shelf", "A1-C1"], ["meat_table", "E1-G1"], ["cooler", "I1-J1"], ["neon", "L1-M1"], ["shelf", "O1-Q1"], ["shelf", "R1-T1"],
			["meat_rail", "D4-P4"], ["meat", "D4", "south", 0], ["meat", "H4", "south", 1], ["meat", "L4", "south", 2], ["meat", "P4", "south", 0],
			["meat_rail", "F8-N8"], ["meat", "F8", "south", 2], ["meat", "J8", "south", 0], ["meat", "N8", "south", 1],
			["crates", "R11-T11", "north"], ["vent", "I6"],
		],
		"pantry": [  # the smokers room
			["coffee_table", "A1-D1"], ["smoke_table", "A5-D5"], ["smoke_table", "A8-D8"], ["smoke_table", "H2-K2"], ["smoke_table", "H8-K8"], ["vent", "I5"],
		],
		"store": [
			["table", "F5"], ["table", "K5"], ["corpse", "J3", "west"], ["vent", "L8"], ["neon", "J1-K1"],
			["locker", "C1"], ["locker", "D1"], ["locker", "E1"], ["locker", "F1"], ["locker", "G1"],
		],
		"relic": [["vent", "L10"]],
		"safe": [["paper_table", "G6-H6"], ["vent", "D9"]],
		"key": [["locker", "J1"], ["poker_table", "F5"], ["chairs_round", "F5", 6, 1.78]],  # the poker room
		"metro": [["long_bench", "C10-D10", "north"], ["long_bench", "M10-N10", "north"], ["vent", "F6"]],
	},
}


## what's in a room of an area
static func of(area: String, room: String) -> Array:
	return (ROOMS.get(area, {}) as Dictionary).get(room, [])


## "C4" or "S10-S11" in the room `r`, in tiles
static func spot(r: Rect2i, at: String) -> Vector2:
	var sum := Vector2.ZERO
	var ends := at.split("-")
	for q in ends:
		var wide := q.unicode_at(1) >= 65  # past Z: AA, AB...
		sum += Vector2(r.position) + Vector2(q.unicode_at(1) - 39 if wide else q.unicode_at(0) - 65, int(q.substr(2 if wide else 1)) - 1) + Vector2(.5, .5)
	return sum / ends.size()
