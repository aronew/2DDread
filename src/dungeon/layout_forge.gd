class_name LayoutForge
extends RefCounted
## THE THIRD SHORE (working title THE BRAZEN FORGE): built from the owner's room sketch
## (docs/concept/layout_sketch_forge.jpg, 2026-11-29), floor-first: the map holds only the
## floor, read off the sketch's grid by tools/rooms/sketch_floor.py (one sketch square = one
## 2 m cell, sketch x = map i, sketch y = map j; doorways 1-2, 2-3 and 4-5 are the sketch's
## thin door lines). ENCLOSE walls every open floor edge, so the sketch's walls are where
## collision is; the paintings bring the walls' look, and anything solid they paint inside a
## room (pillars, furnaces, anvils) becomes a column or prop cell afterwards. Paint guides
## show only the floor (--floor-guide). The theme is the forge of mockup 02
## (docs/concept/mockup_02_forge_lava.webp) until the owner says otherwise.
## Solid blocks between rooms that the floor encloses are walls (`P`), not soul-fire pits.
## Rooms keep the sketch's numbers as the order of play: 1 -> 2 -> 3 (doors) -> the central
## crossing -> 4 -> 5 (through a door) -> 6 (north of the crossing) -> 7 -> 8 -> 9 (a dead
## end, optional) -> 10, the finale with the exit portal.

const ENCLOSE := true
## Room paintings (none yet: guides are docs/paint_guides/forge_*).
const PAINTS := []

const MAP := [
	"",
	"",
	"                                     ::::::::",
	"                                    :::::::::",
	"                                    :::::::::",
	"                                    :::::::::::::",
	"         :                          :::::::S:::::",
	"       :::::                        :::::::::::::",
	"      ::::::::                      :::::::::::::",
	"     ::::::::::::        :::::::::: :::::::::::::",
	"   :::::::::::::::      ::::::::::: :::::::::::::",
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
	"      ::::::::::::::::: PPP:::: PPP PPP ::::",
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
		# 1: where the ferry leaves you; a quiet first fight
		"id": "quench", "name": "THE QUENCHING HALL", "rect": [37, 2, 49, 11], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 1.5, "spawn": [["cinder", 3], ["mite", 2]], "far": true},
			{"trigger": {"remaining": 1}, "spawn": [["hoplite", 1], ["votary", 1], ["cinder", 2]], "far": true},
		],
	},
	{
		# 2: the bellows: witches over a press of hounds
		"id": "bellows", "name": "THE BELLOWS", "rect": [37, 13, 48, 20], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 4], ["spitter", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["amphora", 2], ["bloater", 2]], "far": true},
		],
	},
	{
		# 3: the foundry: shields and fire
		"id": "foundry", "name": "THE FOUNDRY", "rect": [38, 22, 48, 32], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["hoplite", 2], ["votary", 2], ["cinder", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["brute", 1], ["amphora", 1], ["cinder", 3]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 4: south of the crossing
		"id": "chains", "name": "THE HALL OF CHAINS", "rect": [27, 35, 33, 46], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["warden", 1], ["cinder", 4], ["spitter", 1]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["hoplite", 2], ["bloater", 2]], "far": true},
		],
	},
	{
		# 5: the crucible, through a door off room 4: the big fight of the first half
		"id": "crucible", "name": "THE CRUCIBLE", "rect": [36, 35, 48, 46], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["talos", 1], ["cinder", 4], ["votary", 1]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["molten"]}], ["amphora", 2], ["bloater", 2]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 6: north of the crossing: the armory
		"id": "armory", "name": "THE CYCLOPS ARMORY", "rect": [24, 9, 34, 22], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["hoplite", 2], ["spitter", 2], ["cinder", 3]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["talos", 1], ["votary", 2]], "far": true},
		],
	},
	{
		# 7: the gearworks, west of the crossing
		"id": "gearworks", "name": "THE GEARWORKS", "rect": [13, 22, 23, 34], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["brute", 2], ["cinder", 4]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["shielded"]}], ["amphora", 2], ["spitter", 2]], "far": true},
		],
	},
	{
		# 8: down the hall from 7
		"id": "slag", "name": "THE SLAG PITS", "rect": [15, 35, 21, 50], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 5], ["votary", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["hoplite", 2], ["bloater", 3]], "far": true},
		],
	},
	{
		# 9: a dead end off 8: a frenzied elite guards the best chest on the shore
		"id": "reliquary", "optional": true, "name": "THE EMBER RELIQUARY", "rect": [3, 41, 10, 48], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 0.8, "spawn": [["talos", 1, {"elite": ["frenzied"]}], ["cinder", 3]], "far": true},
		],
		"reward": "legendary",
	},
	{
		# 10: the great furnace: the finale (the shore's keeper will rise here); holds the
		# exit portal back to the hub
		"id": "furnace", "name": "THE GREAT FURNACE", "rect": [2, 6, 18, 21], "lock": false,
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
