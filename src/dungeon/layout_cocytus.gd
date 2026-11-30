class_name LayoutCocytus
extends RefCounted
## THE THIRD SHORE, COCYTUS: the frozen river of wailing, Dante's ninth circle, where the
## traitors are locked in black ice. Its keeper guards another piece of the gunslinger's torn
## contract. Built from the owner's room sketch (docs/concept/layout_sketch_forge.jpg,
## 2026-11-29; first planned as a forge, re-themed to Cocytus), floor-first: the map holds
## only the floor, read off the sketch's grid by tools/rooms/sketch_floor.py (one sketch
## square = one 2 m cell, sketch x = map i, sketch y = map j; doorways 1-2, 2-3 and 4-5 are the
## sketch's thin door lines). ENCLOSE walls every open floor edge, so the sketch's walls are
## where collision is; the paintings bring the walls' look, and anything solid they paint on
## the floor (statues, pillars, braziers) becomes a column or prop cell. Paint guides show
## only the floor (--floor-guide): docs/paint_guides/cocytus_*.
## Solid blocks between rooms that the floor encloses are walls (`P`), not soul-fire pits.
## `O` cells stand under things painted on the floor (Caina's broken altar, Judecca's ice
## throne and its braziers), so they block.
## Rooms keep the sketch's numbers as the order of play: 1 -> 2 -> 3 (doors) -> the central
## crossing -> 4 -> 5 (through a door) -> 6 (north of the crossing) -> 7 -> 8 -> 9 (a dead
## end, optional) -> 10, Judecca, the finale with the exit portal. Rooms 6-8 and 10 are named
## after the four rounds of Cocytus.

const ENCLOSE := true
## Room paintings (guides: docs/paint_guides/cocytus_*), each clipped to the cells its room
## owns by tools/rooms/room_clip.py (spec: tools/rooms/cocytus_own.json). Listed back to
## front (by the guide centre's i + j), so a room's painted back wall draws over the floor
## of the room behind it.
const PAINTS := [
	"res://assets/rooms/cocytus_10_judecca", "res://assets/rooms/cocytus_06_caina",
	"res://assets/rooms/cocytus_07_antenora", "res://assets/rooms/cocytus_01_rime",
	"res://assets/rooms/cocytus_09_hoard", "res://assets/rooms/cocytus_06b_crossing",
	"res://assets/rooms/cocytus_02_wailing", "res://assets/rooms/cocytus_08_ptolomea",
	"res://assets/rooms/cocytus_03_crypt", "res://assets/rooms/cocytus_04_traitors",
	"res://assets/rooms/cocytus_05_lake",
]

const MAP := [
	"",
	"",
	"                                     ::::::::",
	"                                    :::::::::",
	"                                    :::::::::",
	"                                    :::::::::::::",
	"         :                          :::::::S:::::",
	"       O::::                        :::::::::::::",
	"      OO::::::                      :::::::::::::",
	"     ::::::::::::        ::OO:::::: :::::::::::::",
	"   :O:::::::::::::      ::::::::::: :::::::::::::",
	"  ::::::::::::::::      ::::::::::: :::::::::::::",
	"  ::::::::::::::::      ::::::::::: PPPPP::",
	"  :::::::X::::::::      ::::::::::: PPPPP::",
	"  ::::::::::::::::      ::::::::::: P:::::::::::",
	"  ::::::::::::::::      ::::::::::: ::::::::::::",
	"  ::::::::::::::::      ::::::::::: ::::::::::::",
	"  ::::::::::::::::      ::::::::::: ::::::::::::",
	"  ::::::::::::::::      ::::::::::: ::::::::::::",
	"  ::::::::::::::::      PP ::::PPPP ::::::::::::",
	"   ::::::::::::::       P  ::::PPPP ::::::::::::",
	"   ::::::::::::            ::::  PP PPP  :::",
	"       :::::::::::::::: PPP:::: PPP PPP ::::",
	"        ::::::::::::::: PPP:::: PPP PPP ::::",
	"          : ::::::::::: PP::::::::P PP:::::::::",
	"            ::::::::::: P:::::::::P P::::::::::",
	"            ::::::::::: P:::::::::P P::::::::::",
	"            :::::::::::::::::::::::::::::::::::",
	"            :::::::::::::::::::::::::::::::::::",
	"            :::::::::::::::::::::: PP::::::::::",
	"            :::::::::::  ::::::::: PP::::::::::",
	"            :::::::::::  :::::::::PPP::::::::::",
	"            :::::::::::  :::::::::PPP::::::::::",
	"            :::::::::::   PP:::",
	"            :::::::::::   PP:::",
	"               ::::PP     P::::::PPP::::::::::::",
	"               ::::PP     :::::::PP:::::::::::::",
	"               ::::PP     :::::::P :::::::::::::",
	"               ::::PP     :::::::P :::::::::::::",
	"               ::::PP     ::::::::::::::::::::::",
	"               :::::P     ::::::::::::::::::::::",
	"               :::::P     ::::::::::::::::::::::",
	"    ::::::  PPP::::::     ::::::::::::::::::::::",
	"   :::::::    :::::::     :::::::  :::::::::::::",
	"   ::::::::::::::::::     :::::::  :::::::::::::",
	"   ::::::::::::::::::      :::::   :::::::::::::",
	"   ::::::::::::::::::      :::::   :::::::::::::",
	"   :::::::    :::::::",
	"   :::::::    :::::::",
	"               :::::",
	"               :::::",
	"",
	"",
]

const ROOMS := [
	{
		# 1: where the ferry leaves you, under the ice gate; a quiet first fight
		"id": "rime", "name": "THE RIME GATE", "rect": [37, 2, 49, 11], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 1.5, "spawn": [["cinder", 3], ["mite", 2]], "far": true},
			{"trigger": {"remaining": 1}, "spawn": [["hoplite", 1], ["votary", 1], ["cinder", 2]], "far": true},
		],
	},
	{
		# 2: the wailing hall, frozen mourners in the walls: witches over a press of hounds
		"id": "wailing", "name": "THE WAILING HALL", "rect": [37, 13, 48, 20], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 4], ["spitter", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["amphora", 2], ["bloater", 2]], "far": true},
		],
	},
	{
		# 3: a crypt of ice coffins: shields and fire
		"id": "crypt", "name": "THE ICE CRYPT", "rect": [38, 22, 48, 32], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["hoplite", 2], ["votary", 2], ["cinder", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["brute", 1], ["amphora", 1], ["cinder", 3]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 4: south of the crossing: traitors chained in the ice
		"id": "traitors", "name": "THE CHAINED TRAITORS", "rect": [27, 35, 33, 46], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["warden", 1], ["cinder", 4], ["spitter", 1]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["hoplite", 2], ["bloater", 2]], "far": true},
		],
	},
	{
		# 5: the frozen lake, through a door off room 4: the big fight of the first half
		"id": "lake", "name": "THE FROZEN LAKE", "rect": [36, 35, 48, 46], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["talos", 1], ["cinder", 4], ["votary", 1]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["molten"]}], ["amphora", 2], ["bloater", 2]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 6: north of the crossing: Caina, the round of those who betrayed their kin
		"id": "caina", "name": "CAINA", "rect": [24, 9, 34, 22], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["hoplite", 2], ["spitter", 2], ["cinder", 3]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["talos", 1], ["votary", 2]], "far": true},
		],
	},
	{
		# 7: west of the crossing: Antenora, the traitors to their city
		"id": "antenora", "name": "ANTENORA", "rect": [13, 22, 23, 34], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["brute", 2], ["cinder", 4]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["shielded"]}], ["amphora", 2], ["spitter", 2]], "far": true},
		],
	},
	{
		# 8: down the hall from 7: Ptolomea, the traitors to their guests
		"id": "ptolomea", "name": "PTOLOMEA", "rect": [15, 35, 21, 50], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 5], ["votary", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["hoplite", 2], ["bloater", 3]], "far": true},
		],
	},
	{
		# 9: a dead end off 8: a frenzied elite guards the best chest on the shore
		"id": "hoard", "optional": true, "name": "THE SILVER HOARD", "rect": [3, 41, 10, 48], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 0.8, "spawn": [["talos", 1, {"elite": ["frenzied"]}], ["cinder", 3]], "far": true},
		],
		"reward": "legendary",
	},
	{
		# 10: Judecca, the ice throne: the finale (the shore's keeper will rise here); holds
		# the exit portal back to the hub
		"id": "judecca", "name": "JUDECCA, THE ICE THRONE", "rect": [2, 6, 18, 21], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 1.0, "spawn": [["talos", 1, {"elite": ["volatile"]}], ["hoplite", 2], ["votary", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["molten", "shielded"]}], ["amphora", 2], ["cinder", 4]], "far": true},
		],
		"reward": "legendary",
		"exit": true,
	},
]

## Cocytus hazards (World._build_frost), by map cell, kept out of MAP so the paintings own it.
## Black ice: [i0, j0, i1, j1] rectangles, inclusive (only floor cells freeze; BlackIce rags
## the edges). Laid against walls and room corners, where a body skating off a blow slams
## (Frost.wall_impact), never on the cell a doorway opens onto.
const BLACK_ICE := [
	[38, 2, 41, 5],      # 1 quench: a first, quiet sheet in the back corner
	[39, 15, 45, 18],    # 2 bellows: the middle of the hall
	[43, 24, 46, 26],    # 3 foundry: the north-east corner
	[38, 30, 41, 32],    # 3 foundry: by the west wall
	[28, 40, 32, 44],    # 4 chains: the south end of the hall
	[40, 37, 46, 43],    # 5 crucible: a wide pan in the middle
	[25, 10, 30, 14],    # 6 armory: the back corner
	[14, 29, 19, 33],    # 7 gearworks: the south-west corner
	[16, 43, 20, 47],    # 8 slag: the hall's end
	[4, 44, 9, 46],      # 9 reliquary
	[3, 15, 8, 19],      # 10 furnace: the south-west bay
	[11, 9, 16, 12],     # 10 furnace: the north-east bay
]
## Wailing vents (FrostVent): "at" a floor cell, "offset" in cycles on the shared clock (so
## the vents of one room take turns). Off the entry paths, beside the ice so a burst sends
## the frozen sliding.
const FROST_VENTS := [
	{"at": [47, 9], "offset": 0.0},      # 1 quench
	{"at": [45, 17], "offset": 0.0},     # 2 bellows
	{"at": [38, 16], "offset": 0.5},
	{"at": [45, 29], "offset": 0.3},     # 3 foundry
	{"at": [30, 42], "offset": 0.0},     # 4 chains: in the ice
	{"at": [39, 44], "offset": 0.0},     # 5 crucible
	{"at": [47, 37], "offset": 0.5},
	{"at": [32, 16], "offset": 0.2},     # 6 armory
	{"at": [21, 25], "offset": 0.0},     # 7 gearworks
	{"at": [17, 31], "offset": 0.5},
	{"at": [19, 45], "offset": 0.0},     # 8 slag: in the ice
	{"at": [9, 47], "offset": 0.0},      # 9 reliquary
	{"at": [5, 17], "offset": 0.0},      # 10 furnace
	{"at": [6, 10], "offset": 0.33},
	{"at": [15, 16], "offset": 0.66},
]
