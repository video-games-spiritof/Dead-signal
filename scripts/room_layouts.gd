class_name RoomLayouts
extends RefCounted
## The rooms whose furniture is placed by hand, always the same: area -> room (its name in ShipMaps) -> what's in it.
## An area listed here gets nothing at random any more: no furniture, bodies, debris or floor grates but what's written.
##
## Places read like a chessboard: a letter for the column (A = against the west wall), a number for the row
## (1 = against the north wall, 0 = in the corridor beyond it); after Z comes AA. "S10-S11" is the middle of the two. Each entry is [what, where, side it faces]:
## "south" (the default), "east", "north" or "west". A bed's side is where its foot is, a chair's where its back is.
## - "vent": a grate in the floor, one a room at most.
## - "neon": a tube on the north wall that keeps failing. - "lamp": a warm one, above. - "wall_screen": 0 = the rocket, 1 = its engines. - "sparks": a violet one that keeps failing. - "loot_safe": searched like a locker, with what's in it.
## - "glow": a green one ("blue": under the screens), for the tanks ("tank", 1 = shattered). - "meat_rail": from one place to the other, under the ceiling. - "poster": Gold's, on the north wall.
## - "bars": along the north wall (row 0), from one place to the other.
## - "holding_cell": bars around it, against the north wall (who's in there: ShipMaps, "inmate"). - "body_bag": 1 = open and empty, 2 = a hand out of it.
## - "queue": a rope from one place to the other. - "op_lamp": over the table, with its light. - "number_board": what it shows.
## - "drawing": which of the children's, on the wall. - "black_blood": how big, 0 to 2.
## - "chairs_round": the poker room's, how many, and how far from there, in tiles.
## - "target_down": an angle, and how many lie under it.
## - "corpse": the side is where the head points; blood under it, none around.
## Rules: drawers go next to a bed, lockers together (nine an area, 15 in the city). Dormitory: beds only in the rooms called
## one ("... room"), every locker in the storage but the sergeant's and the trainees'.

const FACING := {"south": 0.0, "east": 90.0, "north": 180.0, "west": 270.0}
## solid part of each, px, and whether everything but feet passes over it; no entry: not solid
const SOLID := {
	"cocoon": [Vector2(24, 18), false],
	"checkout": [Vector2(46, 12), true], "pub_counter": [Vector2(142, 13), true], "car": [Vector2(38, 14), false],
	"cart": [Vector2(18, 11), true], "cart_down": [Vector2(18, 14), true], "slide": [Vector2(12, 34), true], "roundabout": [Vector2(26, 26), true], "spring_horse": [Vector2(12, 8), true], "swing": [Vector2(50, 8), true],
	"jukebox": [Vector2(18, 10), false], "ward_screen": [Vector2(30, 5), false], "army_truck": [Vector2(88, 27), false], "sandbags": [Vector2(38, 11), true],
	"bunk": [Vector2(14, 24), true], "locker": [Vector2(12, 8), false], "drawers": [Vector2(16, 8), false],
	"desk": [Vector2(26, 9), false], "chair": [Vector2(10, 10), true], "bench": [Vector2(22, 7), true], "candles": [Vector2(7, 7), true],
	"shelf": [Vector2(44, 9), false], "crates": [Vector2(40, 11), false], "bookshelf": [Vector2(16, 8), false],
	"sofa": [Vector2(37, 11), true], "low_table": [Vector2(20, 10), true], "tv": [Vector2(24, 9), true],
	"inventory": [Vector2(50, 21), true], "sand_spill": [Vector2(15, 9), true],
	"computer_desk": [Vector2(26, 9), false], "long_bench": [Vector2(44, 7), true], "hall_table": [Vector2(32, 17), true], "mess_chair": [Vector2(8, 8), true],
	"coffee_table": [Vector2(54, 16), true], "mess_table": [Vector2(58, 24), true], "table": [Vector2(22, 8), false],
	"chair_pile": [Vector2(28, 11), false], "meat": [Vector2(14, 11), false], "smoke_table": [Vector2(58, 24), true], "round_table": [Vector2(28, 24), true], "tank": [Vector2(14, 8), false], "optable": [Vector2(24, 8), false], "tray": [Vector2(8, 8), true], "wait_seats": [Vector2(54, 9), true], "console": [Vector2(20, 7), false], "crate": [Vector2(18, 8), false], "truck": [Vector2(204, 32), false], "trash_pile": [Vector2(44, 58), true], "wood_stove": [Vector2(11, 10), false],
	"guard_table": [Vector2(24, 13), true], "wood_chair": [Vector2(8, 8), true], "wood_chair_pile": [Vector2(28, 12), false], "pc_pile": [Vector2(36, 18), true], "tire_mound": [Vector2(48, 34), false],
	"spilled_drum": [Vector2(14, 10), true], "tool_chest": [Vector2(14, 9), true], "garage_car": [Vector2(56, 22), false], "engine_hoist": [Vector2(18, 14), true], "loose_wheel": [Vector2(9, 8), true],
	"tool_tray": [Vector2(12, 8), true],
	"rust_drum": [Vector2(9, 5), false], "workbench": [Vector2(22, 8), false], "long_table": [Vector2(64, 10), false], "card_table": [Vector2(32, 17), true], "interrogated": [Vector2(11, 11), true], "torture_table": [Vector2(46, 11), true],
	 "counter_desk": [Vector2(64, 13), true], "ticket": [Vector2(8, 7), true], "plant": [Vector2(9, 9), true],
	"paper_desk": [Vector2(28, 11), true], "med_cabinet": [Vector2(24, 7), false], "heart_monitor": [Vector2(8, 8), true], "med_cart": [Vector2(12, 10), true],
	"iv_stand": [Vector2(6, 6), true], "hbed": [Vector2(28, 12), true], "cradle": [Vector2(13, 20), true],
	"research_computer": [Vector2(84, 33), false], "lab_table": [Vector2(32, 15), true], "launch_row": [Vector2(88, 9), false], "launch_desk": [Vector2(31, 10), true],
	"officer_bed": [Vector2(17, 28), true], "coffee_bar": [Vector2(30, 9), true], "loot_safe": [Vector2(22, 10), false], "officer_table": [Vector2(30, 18), true], "portal": [Vector2(48, 40), false],
	"wheelchair": [Vector2(12, 12), true], "sarcophagus": [Vector2(24, 13), false], "pew": [Vector2(48, 9), true], "counter": [Vector2(18, 10), false], "palm": [Vector2(9, 9), true], "dead_tree": [Vector2(9, 9), true], "barrier": [Vector2(28, 7), true], "dumpster": [Vector2(24, 12), false], "stone_angel": [Vector2(12, 11), false], "candelabra": [Vector2(6, 6), true], "tall_clock": [Vector2(13, 8), false], "throne": [Vector2(26, 24), false], "treasure": [Vector2(16, 11), true], "restraint_chair": [Vector2(13, 14), false], "bathtub": [Vector2(29, 13), true], "specimen_shelf": [Vector2(44, 8), false], "ward_table": [Vector2(32, 17), true], "gramophone": [Vector2(11, 11), true],
	 "poker_table": [Vector2(34, 28), true], "poker_chair": [Vector2(10, 10), true], "paper_table": [Vector2(62, 28), true], "meat_table": [Vector2(40, 13), true],
}
## how far from the wall behind it something stands, px off the middle of its cell
const BACK := 2.0
## what is left of the stains and the rust on the walls, floors and furniture of these areas (1 = as everywhere else)
const GRIME := {"dormitory": 0.1, "cantina": 0.1, "laboratory": 0.1, "prison": 0.1, "junkyard": 0.1, "bridge": 0.1, "asylum": 0.1, "crypt": 0.1, "city": 0.25}

## the floor of the rooms that don't have their area's: a View3D.FLOORS tile
const FLOORS := {"cantina": {"kitchen": 30, "metro": 0}, "junkyard": {"computer": 31, "half": 12}}

## rooms whose walls aren't their area's: [colour, trim, look] (as in View3D.WALLS)
const WALLS := {"junkyard": {"computer": [Color(.23, .14, .075), Color(.15, .09, .05), "logs"]}, "cantina": {"kitchen": [Color(.44, .48, .50), Color(.30, .33, .35), "panels"]}}

## what runs across the floor from a room to the next, outside of ROOMS: [what, its points in tiles]
const TRAILS := {
	# pairs of lockers in the streets, against the fronts of the buildings: their cells
	"city": [["lockers", [Vector2i(74, 7), Vector2i(75, 7), Vector2i(55, 38), Vector2i(56, 38), Vector2i(48, 67), Vector2i(49, 67)]],
		# the army's checkpoint across the north street: what, where in tiles, side it faces
		["street", [["army_truck", Vector2(58.2, 8.9)], ["barrier", Vector2(54.0, 12.6), "east"], ["barrier", Vector2(62.4, 12.6), "east"], ["barrier", Vector2(63.2, 8.8), "east"], ["sandbags", Vector2(57.4, 13.2)], ["sandbags", Vector2(60.0, 13.2)],
			["corpse", Vector2(59.0, 11.7), "west"], ["corpse", Vector2(64.6, 10.4), "east"], ["beacon", Vector2(63.2, 8.8)]]],
		# south street: somebody lost control of his car, coming from the east
		["skid_marks", [Vector2(67.4, 71.9), Vector2(65.6, 71.8), Vector2(64.0, 71.2), Vector2(62.6, 70.6), Vector2(61.2, 70.5)]],
		["street", [["car", Vector2(61.0, 70.5), 74.0, 0]]]],
	# out of cell 2 and along the corridor, to whoever it was
	"asylum": [["blood_trail", [Vector2(40.4, 18.6), Vector2(41.3, 20.4), Vector2(41.3, 22.6), Vector2(41.9, 24.8), Vector2(43.6, 26.4), Vector2(46.2, 27.2), Vector2(49.0, 26.5), Vector2(51.4, 26.4), Vector2(54.4, 27.0)]]],
}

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
	"laboratory": {
		"metro": [["long_bench", "C10-D10", "north"], ["long_bench", "M10-N10", "north"], ["vent", "F6"]],
		# the hall of an administration: two squares of seats, four counters and the ropes to wait in line
		"hall": [
			["locker", "B1"], ["locker", "C1"], ["locker", "D1"], ["locker", "E1"], ["number_board", "G1-H1", 42], ["number_board", "P1-Q1", 43],
			["wait_seats", "D4-E4"], ["wait_seats", "H4"], ["wait_seats", "D6-E6"], ["wait_seats", "H6"],
			["wait_seats", "D8-E8"], ["wait_seats", "H8"], ["wait_seats", "D10-E10"], ["wait_seats", "H10"],
			["wait_seats", "N4-O4"], ["wait_seats", "R4"], ["wait_seats", "N6-O6"], ["wait_seats", "R6"],
			["wait_seats", "N8-O8"], ["wait_seats", "R8"], ["wait_seats", "N10-O10"], ["wait_seats", "R10"],
			["counter_desk", "AB4-AC4", "south", 1], ["counter_desk", "AF4-AG4", "south", 2], ["counter_desk", "AJ4-AK4", "south", 3], ["counter_desk", "AN4-AO4", "south", 4],
			["chair", "AB3-AC3", "north"], ["chair", "AF3-AG3", "north"], ["chair", "AJ3-AK3", "north"], ["chair", "AN3-AO3", "north"],
			["bookshelf", "AC1"], ["bookshelf", "AD1"], ["bookshelf", "AH1"], ["bookshelf", "AI1"], ["bookshelf", "AM1"], ["bookshelf", "AN1"],
			["queue", "AE7-AL7"], ["queue", "AG9-AN9"], ["queue", "AE11-AL11"], ["ticket", "Z6"],
			["plant", "T1"], ["plant", "Z1"], ["plant", "AU1"], ["plant", "A15"], ["plant", "AU15"], ["vent", "X12"],
		],
		"computer": [["paper_desk", "I1-J1"], ["chair", "I2-J2"], ["vent", "I6"]],
		# the operation room
		"key": [
			["med_cabinet", "A1-B1"], ["med_cabinet", "C1-D1"], ["xray", "H1"], ["locker", "I1"], ["locker", "J1"], ["locker", "K1"],
			["optable", "F5"], ["op_lamp", "F5"], ["heart_monitor", "D4"], ["med_cart", "D5"], ["iv_stand", "H4"], ["tray", "F6-G7"], ["tray", "E6-E7"],
			["hbed", "B7-B8"], ["vent", "J7"],
		],
		# the innovation room: ranges of green barrels
		"serum": [
			["tank", "H1"], ["tank", "J1"], ["neon", "L1-M1"], ["tank", "O1"], ["tank", "Q1"],
			["tank", "H5"], ["tank", "J5"], ["tank", "L5"], ["tank", "N5"], ["tank", "P5"], ["tank", "R5"],
			["tank", "H10"], ["tank", "J10"], ["tank", "L10"], ["tank", "N10"], ["tank", "P10"], ["tank", "R10"],
			["glow", "I2"], ["glow", "P2"], ["glow", "I6"], ["glow", "Q6"], ["glow", "I11"], ["glow", "M11"], ["glow", "Q11"], ["vent", "W10"],
		],
		# the Kindergarten
		"boss": [
			["cradle", "I3-J3", "south", 0], ["cradle", "K3", "south", 1], ["cradle", "L3-M3", "south", 2], ["cradle", "N3", "south", 3],
			["cradle", "I5-J5", "south", 4], ["cradle", "K5", "south", 2], ["cradle", "L5-M5", "south", 5], ["cradle", "N5", "south", 0],
			["cradle", "I15-J15", "south", 3], ["cradle", "K15", "south", 5], ["cradle", "L15-M15", "south", 1], ["cradle", "N15", "south", 4],
			["cradle", "I17-J17", "south", 2], ["cradle", "K17", "south", 0], ["cradle", "L17-M17", "south", 3], ["cradle", "N17", "south", 1],
			["cradle", "U9", "south", 5], ["cradle", "V9-W9", "south", 1], ["cradle", "U11", "south", 2], ["cradle", "V11-W11", "south", 4],
			["drawing", "B1", 0], ["drawing", "D1", 1], ["drawing", "F1-G1", 4], ["drawing", "I1", 2], ["drawing", "L1", 7], ["drawing", "O1", 5], ["drawing", "Q1-R1", 3],
			["drawing", "T1", 6], ["drawing", "V1", 1],
			["black_blood", "L9", 1], ["black_blood", "S10", 0], ["black_blood", "H16", 0], ["black_blood", "D5", 0], ["vent", "C12"],
		],
		"white": [
			["locker", "A1"], ["locker", "B1"], ["desk", "D1-E1"], ["chair", "E2"], ["bunk", "A10-A11", "north"], ["drawers", "B11", "north"],
			["optable", "H5"], ["tray", "I5-J5"], ["vent", "K9"],
		],
	},
	"prison": {
		"metro": [["long_bench", "C10-D10", "north"], ["long_bench", "M10-N10", "north"], ["vent", "F6"]],
		"hub": [["bars", "A0-I0"], ["bars", "L0-M0"], ["neon", "J1-K1"], ["desk", "B1-C1"], ["chair", "C2"], ["long_bench", "B13-C13", "north"], ["long_bench", "J13-K13", "north"], ["vent", "G7"]],
		"disk": [
			["bookshelf", "A1"], ["bookshelf", "B1"], ["bookshelf", "L1"], ["bookshelf", "M1"], ["vent", "L11"],
			["long_table", "F6-G6"], ["mess_chair", "E5-F5", "north"], ["mess_chair", "G5-H5", "north"], ["mess_chair", "E7-F7"], ["mess_chair", "G7-H7"],
		],
		"merchant": [["candles", "A1"], ["candles", "M1"]],
		"green": [["bars", "A0-M0"], ["locker", "A1"], ["locker", "B1"], ["bunk", "M11-M12", "north"], ["drawers", "L12", "north"], ["table", "G6"], ["shackles", "J3"], ["vent", "D7"]],
		# the walls between the cells are RoomTemplates' ("Solitary Wing")
		"wing": [["bars", "A0-L0"], ["shackles", "D6"], ["shackles", "H9"], ["corpse", "J12", "west"], ["vent", "C12"]],
		"boss": [["bars", "A0-U0"], ["neon", "K1"], ["vent", "K14"]],  # the isolation room
		"infirmary": [
			["med_cabinet", "A1-B1"], ["med_cabinet", "C1-D1"], ["locker", "J1"], ["locker", "K1"], ["locker", "L1"],
			["hbed", "B4-C4"], ["iv_stand", "D4-E4"], ["hbed", "B6-C6"], ["hbed", "G4-H4"], ["iv_stand", "I4-J4"], ["hbed", "G6-H6"], ["vent", "G10"],
		],
		# the interrogation room
		"key": [
			["locker", "H1"], ["locker", "I1"], ["desk", "K1-L1"], ["chair", "K2-L2"], ["interrogated", "F6-G6"], ["lamp", "F6-G7"],
			["crates", "A12-C12", "north"], ["torture_table", "E12-G12"], ["vent", "I10"],
		],
		# the rest room
		"yard": [
			["bars", "A0-N0"], ["locker", "B1"], ["locker", "C1"], ["coffee_table", "E1-F1", "south", 1], ["tv", "J1-K1"], ["phones", "M1-N1"],
			["sofa", "J4-K4", "north"],
			["card_table", "D10-E10", "south", 0], ["mess_chair", "D9", "north"], ["mess_chair", "E9", "north"], ["mess_chair", "D11"], ["mess_chair", "E11"],
			["card_table", "J10-K10", "south", 1], ["mess_chair", "J9", "north"], ["mess_chair", "K9", "north"], ["mess_chair", "J11"], ["mess_chair", "K11"],
			["card_table", "D14-E14", "south", 2], ["mess_chair", "D13", "north"], ["mess_chair", "E13", "north"], ["mess_chair", "D15"], ["mess_chair", "E15"],
			["card_table", "J14-K14", "south", 3], ["mess_chair", "J13", "north"], ["mess_chair", "K13", "north"], ["mess_chair", "J15"], ["mess_chair", "K15"],
			["card_table", "D18-E18", "south", 4], ["mess_chair", "D17", "north"], ["mess_chair", "E17", "north"], ["mess_chair", "D19"], ["mess_chair", "E19"],
			["card_table", "J18-K18", "south", 5], ["mess_chair", "J17", "north"], ["mess_chair", "K17", "north"], ["mess_chair", "J19"], ["mess_chair", "K19"],
			["lamp", "G12-H12"], ["long_bench", "C27-D27", "north"], ["long_bench", "K27-L27", "north"], ["vent", "G23"],
		],
	},
	"junkyard": {  # no grate in its floors
		"metro": [["long_bench", "B9-C9", "north"], ["long_bench", "K9-L9", "north"]],
		"yard": [["locker", "A1"], ["locker", "B1"], ["locker", "C1"], ["truck", "S10-T11"], ["trash_pile", "B18-B19"],
			["lamp", "AB10-AB11"], ["lamp", "N13-O14"], ["lamp", "U13-V14"], ["lamp", "R6-S7"], ["lamp", "E17"]],
		# the guardian's cabin: its dog is ShipMaps' "ambush"
		"computer": [
			["window", "B1-C1"], ["window", "G1-H1"], ["wood_stove", "I1"], ["bookshelf", "A1"], ["guard_table", "C4-D4"], ["wood_chair", "C5-D5"], ["lamp", "C5-D5"],
			["bunk", "A7-A8", "north"], ["drawers", "B8", "north"], ["dog_bed", "H8"],
		],
		"nest": [["locker", "A1"], ["locker", "B1"], ["workbench", "J1-K1"], ["pc_pile", "C11-D11"]],
		"boss": [["tire_mound", "H6"], ["tire_mound", "P6"], ["tire_mound", "L12"]],
		# the pollution zone
		"maze": [
			["locker", "A1"], ["locker", "B1"], ["glow", "E4"], ["glow", "O4"], ["glow", "E10"], ["glow", "N10"],
			["spilled_drum", "D3"], ["spilled_drum", "F4"], ["spilled_drum", "E5"], ["spilled_drum", "G2"], ["spilled_drum", "M3"], ["spilled_drum", "O4"], ["spilled_drum", "Q3"], ["spilled_drum", "P5"],
			["spilled_drum", "C10"], ["spilled_drum", "E9"], ["spilled_drum", "F11"], ["spilled_drum", "H10"], ["spilled_drum", "L10"], ["spilled_drum", "N9"], ["spilled_drum", "O11"], ["spilled_drum", "Q10"],
			["rust_drum", "R12"], ["rust_drum", "Q12"],
		],
		# the workbenches are RoomTemplates' ("Scrapper's Shack")
		"shack": [["wood_chair_pile", "A1-B1"]],
		# the workshop
		"half": [
			["locker", "A1"], ["locker", "B1"], ["workbench", "D1-E1"], ["tool_wall", "D1-E1"], ["tool_chest", "K1"], ["shelf", "M1-O1"],
			["garage_car", "H6"], ["engine_hoist", "D6"], ["loose_wheel", "K7"], ["tool_tray", "J8"], ["lamp", "H7"], ["lamp", "D3"],
		],
	},
	# its streets are World's (_city_dressing), the lockers there in TRAILS
	"city": {
		"metro": [["long_bench", "C10-D10", "north"], ["long_bench", "H10-I10", "north"], ["long_bench", "M10-N10", "north"]],
		"market": [
			["locker", "A1"], ["locker", "B1"], ["locker", "C1"], ["neon", "F1-G1"], ["crates", "M1-O1"], ["crates", "P1-R1"],
			["shelf", "B4-D4"], ["shelf", "F4-H4"], ["shelf", "L4-N4"], ["shelf", "P4-R4"], ["shelf", "B7-D7"], ["shelf", "F7-H7"], ["shelf", "L7-N7"], ["shelf", "P7-R7"],
			["counter", "D10"], ["counter", "M10"], ["counter", "P10"],
			# what's left of their barricade at the north door
			["cart", "I2-I3", "north"], ["cart_down", "L2-L3"], ["checkout", "F10-H10"],
		],
		"police": [
			["locker", "A1"], ["locker", "B1"], ["bookshelf", "D1"], ["bookshelf", "E1"], ["holding_cell", "K1-N3"], ["long_bench", "K1-M1"],
			["counter_desk", "F4-I4", "south", 2], ["desk", "B4-C4"], ["chair", "B5-C5"], ["desk", "B7-C7"], ["chair", "B8-C8"], ["desk", "F8-G8"], ["chair", "F9-G9"],
		],
		"park": [
			["palm", "D3"], ["palm", "Q3"], ["palm", "Q16"], ["dead_tree", "G6"], ["dead_tree", "N6"], ["dead_tree", "B9"],
			["swing", "C13-D13"], ["slide", "G13-G15"], ["roundabout", "D16-E16"], ["spring_horse", "B15"], ["dead_tree", "N13"], ["dead_tree", "S14"], ["bench", "L17", "north"], ["bench", "N17", "north"], ["bench", "P17", "north"],
		],
		"diner": [
			["locker", "A1"], ["jukebox", "N1"], ["pub_counter", "C2-K2"], ["poster", "L1-M1"], ["mess_chair", "G3"], ["mess_chair", "C3"], ["mess_chair", "D3"], ["mess_chair", "E3"], ["mess_chair", "F3"], ["mess_chair", "H3"], ["mess_chair", "I3"], ["mess_chair", "J3"], ["mess_chair", "K3"],
			["hall_table", "C5-D5", "south", 1], ["mess_chair", "C4", "north"], ["mess_chair", "D4", "north"], ["mess_chair", "C6"], ["mess_chair", "D6"], ["hall_table", "C9-D9", "south", 2], ["mess_chair", "C8", "north"], ["mess_chair", "D8", "north"], ["mess_chair", "C10"], ["mess_chair", "D10"],
			["hall_table", "G5-H5", "south", 3], ["mess_chair", "G4", "north"], ["mess_chair", "H4", "north"], ["mess_chair", "G6"], ["mess_chair", "H6"], ["hall_table", "G9-H9", "south", 4], ["mess_chair", "G8", "north"], ["mess_chair", "H8", "north"], ["mess_chair", "G10"], ["mess_chair", "H10"],
			["hall_table", "K5-L5", "south", 1], ["mess_chair", "K4", "north"], ["mess_chair", "L4", "north"], ["mess_chair", "K6"], ["mess_chair", "L6"], ["hall_table", "K9-L9", "south", 2], ["mess_chair", "K8", "north"], ["mess_chair", "L8", "north"], ["mess_chair", "K10"], ["mess_chair", "L10"],
		],
		"hospital": [
			["locker", "F1"], ["locker", "G1"], ["locker", "H1"], ["med_cabinet", "N1-O1"], ["med_cabinet", "P1-Q1"], ["xray", "S1"],
			["hbed", "C3"], ["hbed", "C6"], ["hbed", "C9"], ["drawers", "A3"], ["drawers", "A6"], ["drawers", "A9"], ["iv_stand", "E3"], ["iv_stand", "E6"], ["iv_stand", "E9"], ["hbed", "P4"], ["hbed", "P10"], ["drawers", "R4"], ["drawers", "R10"], ["heart_monitor", "N4"], ["heart_monitor", "N10"], ["med_cart", "J5"], ["wheelchair", "H8"], ["wheelchair", "M11"], ["wait_seats", "I11-J11"],
			["body_bag", "A11-A12", "south", 0], ["body_bag", "B11-B12", "south", 0], ["body_bag", "C11-C12", "south", 2], ["body_bag", "D11-D12", "south", 0], ["body_bag", "E11-E12", "south", 0], ["body_bag", "F11-F12", "south", 1], ["ward_screen", "G11-G12", "east"],
		],
		"pod": [["barrier", "C7"], ["barrier", "AB7"], ["barrier", "C20"], ["barrier", "AB20"], ["barrier", "I2"], ["barrier", "S2"], ["dumpster", "F1"], ["dumpster", "Y1"]],
	},
	# a cathedral under the city, and what stands in it: StoneAngel
	"crypt": {
		"metro": [["long_bench", "B9-C9", "north"], ["long_bench", "K9-L9", "north"], ["stone_angel", "E9"], ["stone_angel", "I9"], ["vent", "J6"]],
		"nave": [
			["carpet", "J1-L16"], ["locker", "A1"], ["locker", "B1"], ["stained_glass", "E1", 1], ["stained_glass", "Q1", 1], ["stained_glass", "H1", 0], ["stained_glass", "N1", 0], ["banner", "F1-G1"], ["banner", "O1-P1"], ["tall_clock", "T1"],
			["pew", "D3-F3", "north"], ["pew", "D5-F5", "north"], ["pew", "D11-F11", "north"], ["pew", "D13-F13", "north"], ["pew", "D15-F15", "north"], ["pew", "Q3-S3", "north"], ["pew", "Q5-S5", "north"], ["pew", "Q11-S11", "north"], ["pew", "Q13-S13", "north"], ["pew", "Q15-S15", "north"],
			["candelabra", "I4"], ["candelabra", "M4"], ["candelabra", "I13"], ["candelabra", "M13"], ["lamp", "I4"], ["lamp", "M4"], ["lamp", "I13"], ["lamp", "M13"], ["stone_angel", "I6"], ["stone_angel", "M6"], ["stone_angel", "I10"], ["stone_angel", "M10"], ["vent", "F8"],
		],
		"ossuary": [
			["locker", "A1"], ["sarcophagus", "D4"], ["sarcophagus", "H4"], ["sarcophagus", "L4"], ["sarcophagus", "D11"], ["sarcophagus", "L11"], ["bones", "C2"], ["bones", "G2"], ["bones", "K2"], ["bones", "O3"], ["bones", "B7"], ["bones", "F7"], ["bones", "J10"], ["bones", "N11"], ["bones", "B12"], ["candelabra", "F4"], ["candelabra", "J4"], ["lamp", "F4"], ["lamp", "J4"], ["burial_niche", "C1-D1"], ["burial_niche", "F1-G1"], ["burial_niche", "I1-J1"], ["burial_niche", "L1-M1"], ["stone_angel", "N13"], ["stone_angel", "B9"], ["vent", "H8"],
		],
		# his guard, in two lines, and the others in the walls
		"catacomb": [
			["sarcophagus", "C4"], ["sarcophagus", "G4"], ["sarcophagus", "M4"], ["sarcophagus", "Q4"], ["sarcophagus", "C10"], ["sarcophagus", "G10"], ["sarcophagus", "K10"], ["sarcophagus", "O10"], ["candelabra", "E4"], ["candelabra", "O4"], ["candelabra", "E10"], ["candelabra", "M10"], ["lamp", "E4"], ["lamp", "O4"], ["lamp", "M10"], ["burial_niche", "B1-C1"], ["burial_niche", "D1-E1"], ["burial_niche", "L1-M1"], ["burial_niche", "N1-O1"], ["burial_niche", "P1-Q1"], ["stone_angel", "A7"], ["stone_angel", "I11"], ["vent", "K7"],
		],
		"chapel": [
			["carpet", "H3-J13"], ["locker", "A1"], ["locker", "B1"], ["stained_glass", "E1", 1], ["stained_glass", "M1", 1], ["stained_glass", "I1", 0], ["candelabra", "F2"], ["candelabra", "L2"], ["stone_angel", "G2"], ["stone_angel", "K2"], ["banner", "F1-G1"], ["banner", "K1-L1"], ["sarcophagus", "D3"], ["sarcophagus", "M3"], ["lamp", "F2"], ["lamp", "L2"], ["pew", "D10-F10", "north"], ["pew", "D12-F12", "north"], ["pew", "L10-N10", "north"], ["pew", "L12-N12", "north"], ["vent", "D7"],
		],
		# four of them around the disk
		"reliquary": [
			["candelabra", "F5"], ["candelabra", "J5"], ["candelabra", "F9"], ["candelabra", "J9"], ["lamp", "H7"], ["stone_angel", "H4"], ["stone_angel", "E7"], ["stone_angel", "K7"], ["stone_angel", "H10"], ["stained_glass", "D1", 1], ["stained_glass", "K1", 1], ["sarcophagus", "C2"], ["sarcophagus", "L2"], ["candles", "A1"], ["candles", "N1"], ["vent", "C8"],
		],
		# the throne faces the west door
		"boss": [
			["carpet", "A6-S8"], ["throne", "U7", "west"], ["candelabra", "T4"], ["candelabra", "T10"], ["sarcophagus", "C1"], ["sarcophagus", "F1"], ["sarcophagus", "Q1"], ["sarcophagus", "T1"], ["sarcophagus", "C16"], ["sarcophagus", "G16"], ["sarcophagus", "P16"], ["sarcophagus", "T16"], ["lamp", "T4"], ["lamp", "T10"], ["candles", "A1"], ["candles", "V1"], ["candles", "A17"], ["candles", "V17"], ["stained_glass", "C1", 0], ["stained_glass", "F1", 0], ["stained_glass", "Q1", 0], ["stained_glass", "T1", 0], ["banner", "D1-E1"], ["banner", "R1-S1"], ["stone_angel", "H1"], ["stone_angel", "N1"], ["stone_angel", "H17"], ["stone_angel", "N17"], ["vent", "K14"],
		],
		"half": [["locker", "A1"], ["locker", "B1"], ["treasure", "K1-L1"], ["treasure", "N1"], ["treasure", "M3"], ["sarcophagus", "D6"], ["sarcophagus", "L6"], ["candles", "D8"], ["candles", "L8"], ["lamp", "L2"], ["lamp", "H6"], ["stone_angel", "H9"], ["banner", "D1-E1"], ["vent", "F8"]],
		# its graves are World's (_cemetery_dressing)
		"cemetery": [["locker", "T1"], ["locker", "U1"], ["stone_angel", "C4"], ["stone_angel", "I6"], ["stone_angel", "M8"], ["stone_angel", "J14"], ["stone_angel", "C17"], ["stone_angel", "P20"]],
	},
	"asylum": {
		"metro": [["long_bench", "B9-C9", "north"], ["long_bench", "K9-L9", "north"], ["vent", "I6"]],
		"reception": [
			["locker", "A1"], ["locker", "B1"], ["locker", "C1"], ["ward_window", "E1"], ["counter_desk", "K3-L3", "south", 1], ["wood_chair", "K2-L2", "north"], ["ward_window", "J1"], ["ward_window", "L1"], ["med_cabinet", "N1-O1"],
			["long_bench", "C8-D8"], ["long_bench", "C10-D10"], ["long_bench", "H10-I10"], ["plant", "A12"], ["plant", "P12"], ["wheelchair", "M11"], ["lamp", "K3-L3"], ["vent", "K7"],
		],
		# strapped in, under the only light
		"cell_1": [["ward_window", "C1"], ["ward_window", "G1"], ["hbed", "C3"], ["drawers", "A3"], ["restraint_chair", "F5"], ["lamp", "F5"], ["wall_wire", "D1-F1"], ["vent", "G7"]],
		# whoever crawled out of there (TRAILS) wrote it first
		"cell_2": [["locker", "A1"], ["blood_writing", "E1"], ["ward_window", "H1"], ["hbed", "G3"], ["drawers", "I3"], ["wheelchair", "C5"], ["vent", "C7"]],
		"cell_3": [["ward_window", "B1"], ["ward_window", "H1"], ["hbed", "C4"], ["drawers", "A4"], ["bathtub", "G5-H5"], ["vent", "H8"]],
		"pharmacy": [
			["med_cabinet", "E1-F1"], ["med_cabinet", "J1-K1"], ["neon", "L1-M1"], ["locker", "N1"], ["locker", "O1"], ["locker", "P1"],
			["shelf", "B4-D4"], ["specimen_shelf", "B7-D7"], ["shelf", "L4-N4"], ["med_cart", "F6"], ["wheelchair", "E10"], ["vent", "M9"],
		],
		"day": [
			["locker", "A1"], ["locker", "B1"], ["bookshelf", "D1"], ["bookshelf", "E1"], ["ward_window", "G1"], ["ward_window", "K1"], ["tv", "M1-O1"], ["low_table", "M3-O3"], ["sofa", "M5-O5", "north"],
			["ward_table", "D4-E4", "south", 1], ["wood_chair", "D3", "north"], ["wood_chair", "E3", "north"], ["wood_chair", "D5"], ["wood_chair", "E5"],
			["ward_table", "D12-E12", "south", 2], ["wood_chair", "D11", "north"], ["wood_chair", "E11", "north"], ["wood_chair", "D13"], ["wood_chair", "E13"],
			["ward_table", "M11-N11", "south", 3], ["wood_chair", "M10", "north"], ["wood_chair", "N10", "north"], ["wood_chair", "M12"], ["wood_chair", "N12"],
			["gramophone", "P8"], ["lamp", "N4"], ["lamp", "D4-E4"], ["plant", "P1"], ["wheelchair", "J6"], ["vent", "H10"],
		],
		"merchant": [["candles", "A1"], ["candles", "M1"]],
		"boss": [
			["op_lamp", "L7"], ["tray", "N7"], ["heart_monitor", "J6"], ["med_cabinet", "C1-D1"], ["med_cabinet", "S1-T1"], ["specimen_shelf", "U1-W1"],
			["ward_window", "F1"], ["ward_window", "I1"], ["ward_window", "O1"], ["ward_window", "R1"], ["wall_wire", "G1-H1"], ["wall_wire", "P1-Q1"], ["vent", "L14"],
		],
	},
	"bridge": {
		"metro": [["long_bench", "B9-C9", "north"], ["long_bench", "K9-L9", "north"], ["vent", "H6"]],
		"hub": [
			["research_computer", "G6-H7"], ["chair", "F8"], ["chair", "G8-H8"], ["chair", "I8"],
			["console", "B1"], ["chair", "B2"], ["console", "D1"], ["chair", "D2"], ["console", "L1"], ["chair", "L2"], ["crate", "A12"], ["crate", "C12"], ["crate", "M12-N12"], ["vent", "D10"],
		],
		# some of what stands there moves (mimics)
		"crates": [
			["locker", "A1"], ["locker", "B1"], ["crate", "C4"], ["crate", "E4"], ["crate", "C6"], ["crate", "K3"], ["crate", "M3"], ["crate", "M1"], ["crate", "O1"],
			["crate", "B9"], ["crate", "D9"], ["crate", "B11"], ["crate", "L9"], ["crate", "N9"], ["crate", "L11"], ["crate", "P11"], ["vent", "H6"],
		],
		# three lines of posts, all facing the big screen
		"deck": [
			["big_screen", "H1-K1"], ["wall_screen", "D1", "south", 0], ["wall_screen", "O1", "south", 1], ["glow", "I2-J2", "blue"], ["glow", "D2", "blue"], ["glow", "O2", "blue"],
			["launch_desk", "I4-J4"], ["chair", "I5-J5", "south", 1],
			["launch_row", "E4"], ["launch_row", "N4"], ["chair", "C5", "south", 1], ["chair", "E5", "south", 1], ["chair", "G5", "south", 1], ["chair", "L5", "south", 1], ["chair", "N5", "south", 1], ["chair", "P5", "south", 1],
			["launch_row", "E7"], ["launch_row", "N7"], ["chair", "C8", "south", 1], ["chair", "E8", "south", 1], ["chair", "G8", "south", 1], ["chair", "L8", "south", 1], ["chair", "N8", "south", 1], ["chair", "P8", "south", 1],
			["launch_row", "E10"], ["launch_row", "N10"], ["chair", "C11", "south", 1], ["chair", "E11", "south", 1], ["chair", "G11", "south", 1], ["chair", "L11", "south", 1], ["chair", "N11", "south", 1], ["chair", "P11", "south", 1],
			["locker", "Q1"], ["locker", "R1"], ["vent", "I12"],
		],
		"junction": [["console", "B1"], ["chair", "B2"], ["console", "K1"], ["chair", "K2"], ["crate", "A11"], ["crate", "L11"], ["vent", "I9"]],
		"boss": [["portal", "K2"], ["glass_shards", "K7"], ["sparks", "K4"], ["vent", "K14"],
			["cocoon", "D1-D2"], ["cocoon", "R1-R2"], ["cocoon", "T9-U9"], ["cocoon", "A14-B14"], ["cocoon", "Q16-Q17"]],
		"key": [
			["locker", "A1"], ["locker", "B1"], ["lab_table", "C4-D4", "south", 0], ["chair", "C5"], ["chair", "D5"], ["lab_table", "C8-D8", "south", 1], ["chair", "C9"], ["chair", "D9"],
			["console", "K1"], ["chair", "K2"], ["console", "M1"], ["chair", "M2"], ["crate", "M10"], ["crate", "A10"], ["vent", "H6"],
		],
		"cabin": [
			["officer_bed", "B9-B10"], ["drawers", "C9"], ["bookshelf", "A1"], ["bookshelf", "B1"], ["coffee_bar", "C1-D1"],
			["locker", "J1"], ["poster", "K1-L1"], ["loot_safe", "M1-N1", "south", ["medkit", "medkit", "ammo", "ammo", "ammo", "credits"]],
			["officer_table", "D4-E5"], ["poker_chair", "F4-F5", "east"], ["lamp", "D4-E5"], ["vent", "K8"],
		],
		"safe": [["locker", "A1"], ["locker", "B1"], ["crate", "M10"], ["crate", "M8"], ["crate", "A10"], ["vent", "J7"]],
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
