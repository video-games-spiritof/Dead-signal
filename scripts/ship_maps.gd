class_name ShipMaps
extends RefCounted
## The facility's 8 maps and the city around it, the same every run. All in tiles; x, y, w, h. Check them after any change:
##     python3 tools/check_maps.py
## rooms: "r" the rectangle, plus any of
##   "tag"    metro (subway station) | start (where a run begins) | boss | vault (the rider's)
##            | cell (Green's or White's: the room's name; "has" = what he's fighting when it opens,
##            "heal" = only on later runs, once he's been beaten)
##            | cemetery (graves; the zombies in it all rush out when its door opens)
##            | pod (the extraction pod's square) | park. The last two are outdoors, like the halls 5 tiles wide or more: streets
##   "item"   computer | key | relic | merchant | safe | half (of a cell key)
##   "inmate" the cell somebody was left in, a zombie by now, still handcuffed
##   "has"    monsters: {kind: count}. 3 "dog" make a pack; "mutant" is the red hound
##   "heal"   medkits, in its lockers (Stashes), like the key and the half    "stone"  the resurrection stone stands here too
##   "rounds" finds of ammo that always lie in its lockers
##   "ambush" where a hell dog waits (RoomLayouts): it jumps at whoever opens the door
##   "console" where its computer stands, when not in the middle of the north wall
##   "at"     where its relic stands (RoomLayouts), when no layout says so
##   "slot"   where the slot machine stands (RoomLayouts)          "drugs"  the drug dispenser is on its wall
##   "ammo"   (a metro) the ammo dispenser is on its platform
##   "stamps" layouts from RoomTemplates: "set" / "relic", or ["set", dx, dy] (default: centred).
##            Boss rooms, the vault and merchants get theirs by themselves
## halls: corridors ("r", "has"). Each one touches exactly the two or more places it joins.
## doors: "r" the tiles it fills (in a corridor), "key": free (just shut: no key) | normal (any key opens any of them) | green |
##        white | boss (opens by itself once this area's boss is dead) | city (the wall: comes down once every
##        computer is online). Monsters behind a shut door only
##        spawn once it opens.
## vents: a hound bursts out "delay" s after a player steps in "r"; "n" hounds; "after" = only once the
##        key of that room was taken; "fake" = it only rattles. Once per run each. Which of an area's vents
##        are the fake ones is drawn again every run (World._draw_fakes), but never those with "after".
## No computer and no key may be behind a normal, green or white door (nobody can get stuck).

## What the rooms are called: on the HUD while someone is in one, and on the plans of dev_doc.md. An area's own names
## come before those in "" (every area)
const NAMES := {
	"": {
		"start": "Start", "hub": "Hub", "metro": "Metro", "boss": "Boss room", "computer": "Computer room", "key": "Key room",
		"merchant": "Merchant", "hall": "Hall", "kitchen": "Kitchen", "pantry": "Pantry", "store": "Storeroom", "relic": "Staff room",
		"safe": "Safe room", "disk": "Warden's office", "green": "Green's cell", "wing": "Solitary wing", "infirmary": "Infirmary",
		"yard": "Yard", "serum": "Serum store", "white": "White's cell", "crates": "Crate store", "deck": "Command room",
		"junction": "Junction", "cabin": "Commander's quarters", "nest": "Drone nest", "maze": "Scrap maze", "shack": "Scrapper's shack",
		"half": "Sealed room", "reception": "Reception", "cell_1": "Cell 1", "cell_2": "Cell 2", "cell_3": "Cell 3",
		"pharmacy": "Pharmacy", "day": "Day room", "nave": "Nave", "ossuary": "Ossuary", "catacomb": "Catacomb", "chapel": "Chapel",
		"reliquary": "Reliquary", "cemetery": "Cemetery", "market": "Supermarket", "police": "Police station", "park": "Park",
		"diner": "Diner", "hospital": "Hospital", "pod": "Landing pad", "memorial": "Memorial",
	},
	"laboratory": {"key": "Operation room", "serum": "Innovation room", "boss": "Kindergarten"},
	"junkyard": {"computer": "Guardian's cabin", "maze": "Pollution zone", "half": "Workshop"},
	"asylum": {"boss": "Operatory block"},
	"crypt": {"boss": "Throne room", "half": "Treasury"},
	"bridge": {"key": "Research room", "boss": "Portal room"},
	"prison": {"key": "Interrogation room", "yard": "Rest room", "boss": "Isolation room"},
	"cantina": {"kitchen": "Cool room", "pantry": "Smokers room", "key": "Poker room"},
	"dormitory": {
		"start": "Trainees' room", "key": "Sergeant's room", "bunks": "Storage", "computer": "Lounge A", "merchant": "Lounge B",
		"vault": "Vault", "hub": "Main hall", "boss": "Training range", "metro": "Metro", "guard": "Guard room",
	},
}

const MAPS: Dictionary = {
	"dormitory": {
		"rooms": {
			"start": {"r": [46, 44, 17, 13], "tag": "start"},
			"hub": {"r": [43, 16, 24, 15], "has": {"zombie": 8}},
			"metro": {"r": [69, 5, 16, 10], "tag": "metro"},
			"boss": {"r": [87, 14, 23, 19], "tag": "boss"},
			"guard": {"r": [76, 36, 9, 6], "has": {"zombie": 2}},
			"computer": {"r": [93, 36, 10, 6], "item": "computer"},
			"key": {"r": [93, 54, 8, 7], "item": "key", "rounds": 1},
			"bunks": {"r": [19, 7, 22, 10], "has": {"zombie": 6}, "heal": 1},
			"merchant": {"r": [6, 20, 13, 10], "item": "merchant"},
			"vault": {"r": [1, 44, 24, 18], "tag": "vault"},
		},
		"halls": [
			{"r": [53, 31, 4, 13]},
			{"r": [67, 22, 20, 4], "has": {"dog": 3}},
			{"r": [75, 15, 3, 7]},
			{"r": [79, 26, 3, 10]},
			{"r": [85, 39, 8, 3]},
			{"r": [96, 42, 3, 12]},
			{"r": [19, 23, 24, 4], "has": {"zombie": 4}},
			{"r": [22, 17, 3, 6]},
			{"r": [32, 17, 3, 6]},
			{"r": [21, 27, 3, 17]},
		],
		"doors": [{"r": [19, 23, 1, 4], "key": "normal"}],
		"vents": [
			{"r": [37, 23, 2, 4], "delay": 2.0},
			{"r": [96, 47, 3, 3], "delay": 0.0, "after": "key"},
			{"r": [53, 37, 4, 2], "delay": 1.0, "fake": true},
			{"r": [79, 30, 3, 2], "delay": 1.0, "fake": true},
		],
	},
	"cantina": {
		"rooms": {
			"metro": {"r": [3, 2, 18, 10], "tag": "metro"},
			"hall": {"r": [2, 18, 30, 22], "item": "computer", "slot": "R1", "has": {"zombie": 20, "mutant": 4}},
			"kitchen": {"r": [45, 6, 20, 11], "has": {"zombie": 3, "mutant": 2}},
			"key": {"r": [55, 24, 11, 9], "item": "key"},
			"pantry": {"r": [74, 24, 11, 9], "has": {"zombie": 3}},
			"store": {"r": [92, 24, 14, 9], "has": {"mutant": 2}, "heal": 1},
			"relic": {"r": [73, 4, 14, 11], "item": "relic", "stamps": ["relic"]},
			"safe": {"r": [93, 38, 14, 11], "item": "safe"},
		},
		"halls": [
			{"r": [10, 12, 3, 6]},
			{"r": [32, 28, 13, 3]},
			{"r": [45, 17, 3, 25], "has": {"zombie": 2}},
			{"r": [59, 17, 3, 7]},
			{"r": [59, 33, 3, 9]},
			{"r": [45, 42, 48, 3], "has": {"zombie": 3}},
			{"r": [78, 33, 3, 9]},
			{"r": [78, 15, 3, 9]},
			{"r": [85, 27, 7, 3]},
		],
		"doors": [{"r": [78, 15, 3, 1], "key": "normal"}, {"r": [92, 42, 1, 3], "key": "normal"},
			{"r": [45, 17, 3, 1], "key": "free"}, {"r": [59, 17, 3, 1], "key": "free"}],
		"vents": [
			{"r": [36, 28, 2, 3], "delay": 2.0},
			{"r": [53, 42, 2, 3], "delay": 2.0},
			{"r": [45, 33, 3, 2], "delay": 1.0, "fake": true},
			{"r": [78, 36, 3, 2], "delay": 1.0, "fake": true},
		],
	},
	"prison": {
		"rooms": {
			"metro": {"r": [22, 3, 18, 10], "tag": "metro"},
			"hub": {"r": [24, 21, 13, 13], "has": {"zombie": 4}},
			"disk": {"r": [3, 21, 13, 12], "item": "relic", "at": "C1", "has": {"zombie": 4}},
			"merchant": {"r": [3, 43, 13, 11], "item": "merchant"},
			"green": {"r": [45, 13, 13, 12], "tag": "cell", "has": {"zombie": 4}, "heal": 1},
			"wing": {"r": [50, 29, 12, 12], "has": {"dog": 3, "zombie": 2}, "stamps": ["set"]},
			"boss": {"r": [59, 2, 21, 18], "tag": "boss"},
			"infirmary": {"r": [80, 22, 12, 11], "has": {"zombie": 3}, "heal": 2},
			"key": {"r": [80, 38, 12, 12], "item": "key", "has": {"mutant": 3}},
			"yard": {"r": [96, 22, 14, 27], "item": "computer", "has": {"zombie": 6}},
		},
		"halls": [
			{"r": [29, 13, 3, 8]},
			{"r": [16, 25, 8, 3]},
			{"r": [8, 33, 3, 10]},
			{"r": [37, 22, 8, 3]},
			{"r": [37, 29, 13, 3]},
			{"r": [62, 30, 18, 3]},
			{"r": [69, 20, 3, 10]},
			{"r": [62, 38, 18, 3]},
			{"r": [92, 27, 4, 3]},
			{"r": [92, 42, 4, 3]},
		],
		"doors": [{"r": [8, 42, 3, 1], "key": "normal"}, {"r": [37, 22, 1, 3], "key": "green"}],
		"vents": [
			{"r": [41, 29, 2, 3], "delay": 1.0, "fake": true},
			{"r": [72, 30, 2, 3], "delay": 1.0, "fake": true},
		],
	},
	"laboratory": {
		"rooms": {
			"metro": {"r": [44, 2, 18, 10], "tag": "metro"},
			"hall": {"r": [30, 18, 47, 15], "has": {"baby": 8, "zombie": 4}},
			"computer": {"r": [48, 46, 11, 8], "item": "computer", "has": {"baby": 4}},
			"key": {"r": [66, 46, 11, 8], "item": "key", "has": {"mutant": 2}, "heal": 1},
			"serum": {"r": [35, 58, 25, 12], "item": "relic", "at": "A1", "has": {"baby": 6, "mutant": 2}},
			"boss": {"r": [68, 58, 23, 18], "tag": "boss"},
			"white": {"r": [5, 50, 14, 11], "tag": "cell", "has": {"zombie": 2, "baby": 3}, "heal": 1},
		},
		"halls": [
			{"r": [51, 12, 3, 6]},
			{"r": [38, 33, 3, 25]},
			{"r": [52, 33, 3, 13]},
			{"r": [70, 33, 3, 13]},
			{"r": [53, 54, 3, 4]},
			{"r": [30, 50, 8, 3]},
			{"r": [27, 50, 3, 8]},
			{"r": [19, 55, 8, 3]},
			{"r": [60, 62, 8, 3]},
		],
		"doors": [{"r": [19, 55, 1, 3], "key": "white"},
			{"r": [38, 33, 3, 1], "key": "free"}, {"r": [52, 33, 3, 1], "key": "free"}, {"r": [70, 33, 3, 1], "key": "free"}],
		"vents": [
			{"r": [38, 38, 3, 2], "delay": 2.0},
			{"r": [38, 54, 3, 2], "delay": 0.0, "n": 3},
			{"r": [52, 38, 3, 2], "delay": 1.0, "fake": true},
			{"r": [70, 38, 3, 2], "delay": 1.0, "fake": true},
		],
	},
	"bridge": {
		"rooms": {
			"metro": {"r": [2, 30, 14, 9], "tag": "metro"},
			"hub": {"r": [22, 28, 14, 12], "has": {"spitter": 2, "zombie": 2, "mimic": 1}},
			"crates": {"r": [22, 4, 16, 12], "has": {"mimic": 3}, "heal": 1},
			"deck": {"r": [48, 3, 18, 14], "item": "computer", "console": "B1"},
			"junction": {"r": [52, 28, 12, 11], "has": {"zombie": 3, "mimic": 1}},
			"boss": {"r": [72, 25, 21, 17], "tag": "boss"},
			"key": {"r": [50, 48, 14, 10], "item": "key", "has": {"spitter": 3, "mimic": 1}},
			"cabin": {"r": [22, 50, 14, 11], "item": "relic", "at": "H6", "has": {"zombie": 2}},
			"safe": {"r": [75, 50, 14, 10], "item": "safe", "heal": 1, "has": {"mimic": 1}},
		},
		"halls": [
			{"r": [16, 33, 6, 3]},
			{"r": [28, 16, 3, 12]},
			{"r": [38, 8, 10, 3]},
			{"r": [36, 32, 16, 3]},
			{"r": [56, 17, 3, 11]},
			{"r": [64, 32, 8, 3]},
			{"r": [56, 39, 3, 9]},
			{"r": [28, 40, 3, 10]},
			{"r": [81, 42, 3, 8]},
		],
		"doors": [{"r": [28, 49, 3, 1], "key": "normal"}, {"r": [81, 49, 3, 1], "key": "boss"}],
		"vents": [
			{"r": [43, 32, 2, 3], "delay": 2.0},
			{"r": [56, 24, 3, 2], "delay": 2.0},
			{"r": [28, 20, 3, 2], "delay": 1.0, "fake": true},
			{"r": [41, 8, 2, 3], "delay": 1.0, "fake": true},
		],
	},
	"junkyard": {
		"rooms": {
			"metro": {"r": [38, 2, 14, 9], "tag": "metro"},
			"yard": {"r": [26, 16, 38, 20], "has": {"robot": 6, "drone": 4}},
			"computer": {"r": [5, 17, 9, 8], "item": "computer", "ambush": "G5"},
			"nest": {"r": [72, 17, 14, 13], "has": {"drone": 4}, "heal": 1},
			"boss": {"r": [66, 42, 23, 17], "tag": "boss"},
			"maze": {"r": [28, 46, 18, 12], "item": "key", "has": {"zombie": 4, "robot": 2}},
			"shack": {"r": [2, 46, 14, 12], "item": "relic", "stamps": ["relic"]},
			"half": {"r": [70, 65, 15, 10], "item": "half", "heal": 1},
		},
		"halls": [
			{"r": [43, 11, 3, 5]},
			{"r": [14, 20, 12, 3], "has": {"robot": 2}},
			{"r": [64, 22, 8, 3]},
			{"r": [77, 30, 3, 12]},
			{"r": [36, 36, 3, 10]},
			{"r": [46, 51, 20, 3]},
			{"r": [16, 51, 12, 3]},
			{"r": [76, 59, 3, 6]},
		],
		"doors": [{"r": [16, 51, 1, 3], "key": "normal"}, {"r": [76, 64, 3, 1], "key": "boss"},
			{"r": [14, 20, 1, 3], "key": "free"}],
		"vents": [
			{"r": [77, 33, 3, 2], "delay": 2.0, "n": 2},
			{"r": [55, 51, 2, 3], "delay": 2.0},
			{"r": [36, 39, 3, 2], "delay": 1.0, "fake": true},
			{"r": [19, 20, 2, 3], "delay": 1.0, "fake": true},
		],
	},
	"asylum": {
		"rooms": {
			"metro": {"r": [2, 4, 14, 9], "tag": "metro"},
			"reception": {"r": [2, 19, 16, 12], "has": {"patient": 3}},
			"cell_1": {"r": [22, 10, 9, 9], "has": {"screamer": 1}},
			"cell_2": {"r": [35, 10, 9, 9], "item": "key", "has": {"patient": 2}},
			"cell_3": {"r": [48, 10, 9, 9], "item": "relic", "at": "E1"},
			"pharmacy": {"r": [24, 37, 16, 11], "drugs": true, "has": {"screamer": 2}, "heal": 2},
			"day": {"r": [62, 18, 16, 14], "item": "computer", "has": {"patient": 6}},
			"boss": {"r": [58, 42, 23, 17], "tag": "boss"},
			"merchant": {"r": [26, 56, 13, 11], "item": "merchant"},
		},
		"halls": [
			{"r": [7, 13, 3, 6]},
			{"r": [18, 23, 44, 4], "has": {"patient": 3, "screamer": 1}},
			{"r": [25, 19, 3, 4]},
			{"r": [38, 19, 3, 4]},
			{"r": [51, 19, 3, 4]},
			{"r": [30, 27, 3, 10]},
			{"r": [68, 32, 3, 10]},
			{"r": [40, 43, 18, 3]},
			{"r": [31, 48, 3, 8]},
		],
		"doors": [{"r": [31, 55, 3, 1], "key": "normal"}],
		"vents": [
			{"r": [38, 20, 3, 3], "delay": 0.0, "after": "cell_2"},
			{"r": [68, 35, 3, 2], "delay": 2.0},
			{"r": [30, 30, 3, 2], "delay": 1.0, "fake": true},
			{"r": [47, 43, 2, 3], "delay": 1.0, "fake": true},
		],
	},
	"crypt": {
		"rooms": {
			"metro": {"r": [40, 2, 14, 9], "tag": "metro"},
			"nave": {"r": [36, 16, 22, 16], "has": {"skeleton": 5, "wraith": 2}},
			"ossuary": {"r": [8, 17, 16, 13], "item": "key", "has": {"skeleton": 4}},
			"catacomb": {"r": [6, 42, 18, 12], "item": "computer", "has": {"wraith": 3, "skeleton": 3}},
			"chapel": {"r": [68, 17, 16, 13], "stone": true, "has": {"wraith": 2}, "heal": 1},
			"reliquary": {"r": [69, 40, 14, 11], "item": "relic", "at": "H7"},
			"boss": {"r": [36, 42, 22, 17], "tag": "boss"},
			"half": {"r": [39, 65, 15, 10], "item": "half", "heal": 1},
			"cemetery": {"r": [90, 13, 21, 21], "tag": "cemetery", "has": {"zombie": 24}, "heal": 2},
		},
		"halls": [
			{"r": [45, 11, 3, 5]},
			{"r": [24, 22, 12, 3]},
			{"r": [14, 30, 3, 12]},
			{"r": [58, 22, 10, 3]},
			{"r": [75, 30, 3, 10]},
			{"r": [45, 32, 3, 10]},
			{"r": [24, 47, 12, 3]},
			{"r": [45, 59, 3, 6]},
			{"r": [84, 22, 6, 3]},
		],
		"doors": [{"r": [45, 64, 3, 1], "key": "boss"}, {"r": [86, 22, 1, 3], "key": "normal"}],
		"vents": [
			{"r": [45, 35, 3, 2], "delay": 2.0, "n": 2},
			{"r": [14, 34, 3, 2], "delay": 2.0},
			{"r": [62, 22, 2, 3], "delay": 1.0, "fake": true},
			{"r": [75, 34, 3, 2], "delay": 1.0, "fake": true},
		],
	},
	"city": {
		"rooms": {
			"metro": {"r": [4, 3, 18, 10], "tag": "metro", "ammo": true},
			"market": {"r": [38, 17, 20, 11], "has": {"zombie": 6}},
			"police": {"r": [78, 17, 14, 10], "inmate": "K1-N3", "has": {"zombie": 3}},
			"park": {"r": [3, 22, 20, 18], "tag": "park", "has": {"zombie": 5, "dog": 3}},
			"diner": {"r": [6, 50, 16, 11], "has": {"zombie": 4}},
			"hospital": {"r": [38, 48, 20, 12], "has": {"zombie": 6}},
			"pod": {"r": [76, 47, 30, 26], "tag": "pod"},
			"memorial": {"r": [5, 65, 17, 12], "tag": "memorial"},
		},
		"halls": [
			{"r": [22, 5, 5, 7]},
			{"r": [27, 5, 83, 7], "has": {"zombie": 10, "dog": 3}},
			{"r": [27, 12, 7, 60], "has": {"zombie": 7, "dog": 3}},
			{"r": [66, 12, 7, 67], "has": {"zombie": 7}},
			{"r": [103, 12, 7, 31], "has": {"zombie": 4}},
			{"r": [34, 36, 32, 7], "has": {"zombie": 5}},
			{"r": [73, 36, 30, 7], "has": {"zombie": 4}},
			{"r": [34, 65, 32, 7], "has": {"zombie": 4, "dog": 3}},
			{"r": [73, 75, 20, 5]},
			{"r": [84, 73, 6, 2]},
			{"r": [86, 43, 7, 4]},
			{"r": [73, 56, 3, 7]},
			{"r": [46, 12, 3, 5]},
			{"r": [46, 28, 3, 8]},
			{"r": [84, 12, 3, 5]},
			{"r": [92, 21, 11, 3]},
			{"r": [23, 28, 4, 5]},
			{"r": [22, 69, 5, 3]},
			{"r": [22, 54, 5, 3]},
			{"r": [47, 43, 3, 5]},
			{"r": [58, 53, 8, 3]},
		],
		"doors": [{"r": [23, 5, 2, 7], "key": "city"}],
		"vents": [],
	},
}


static func room_name(area: String, room: String) -> String:
	return str((NAMES.get(area, {}) as Dictionary).get(room, (NAMES[""] as Dictionary).get(room, room)))
