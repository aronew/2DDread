class_name LayoutPhlegethon
extends RefCounted
## THE SECOND SHORE: the Phlegethon, the underworld's river of fire. After the owner's lava
## mockup (docs/concept/mockup_03_phlegethon_lava.webp: ashen-purple rock islands with
## laurel plates, a giant half-buried skull, bone heaps, ruined arches, braziers of coals,
## all floating in a sea of molten lava) and their room-layout sketch
## (docs/concept/layout_sketch_phlegethon.webp), kept to its numbering and branches:
## 1 the landing -> 2 the ossuary -> 3 a crossroads of three wings (a side branch) and
## 4 a top room with a long hall south -> 5 a dead-end vault (side branch) -> 6 -> 7 the finale.
## Sketch x is map i and sketch y is map j, so on screen room 1 is far right and room 7 far
## left. Rooms are islands with ragged edges (generated once, then fixed here), joined by
## stone causeways over the lava (plain floor: LavaShore gives them cliffs on both sides); a lone space inside a room is a sinkhole showing the
## lava below. No walls enclose it and there are no soul-fire pits: every void is the lava
## sea (World draws it, lava_sea.gdshader) and Dungeon.fly_margin keeps flyers near shore.
## Same legend as LayoutTemple. The fights use the shore's own enemies (the owner's Ashen
## Underworld roster, docs/concept/enemies_ashen_underworld.webp): Cinder Hounds, Ash
## Hoplites, Pyre Votaries, Amphora Spitters, Ribbound Wardens and Talos Remnants, with the
## temple's Flaming Skulls and bone nests.

const LAVA := true

const MAP := [
	"",
	"",
	"                                                          ::",
	"                                                       ::::::::*:",
	"                                                       k*:::::k::",
	"                                                      :::::S::::::",
	"                                                      ::::::::::::",
	"                                                      :::::::::::",
	"                                                      :::::::w:::",
	"                                                       :*:::::k*:",
	"                                                       k:::::::::",
	"                                                       ::::::::::",
	"                                                        ::*:::",
	"                                                          :::",
	"                                                          :::",
	"                                                          ::: ::::",
	"                                ::                       ::::::  :",
	"                               k ::::::::::          QQOQ::::::::::",
	"                               ::*:::::::*:         ::::::::::,:::k:",
	"                               :::::::::::::        ::::::::::::::e:",
	"                               :::::::::::::::  :::::::::::::::::::",
	"                               ::::: ::::::::::   :::::: : ::: :::::",
	"                                :::::::::::::::::::::::::::::::k::::",
	"                              ::*:::::::::::        ::::::::::::::::",
	"                              :::::::::::::         :e:::::::::::::",
	"                                ::::::::::*          ::::::::::::::",
	"                                 ::::::: :           :::w::::::::::",
	"                                  ::::::             ::::::::::::k:",
	"                                   :::::             ::::::::::::::",
	"         ::                       ::::::              ::::::::::",
	"     *   :::                     :O O::::                 :::",
	"   :::::::::::                   ::::::::                 :::",
	"   ::::::::O:::                  ::::::::                 :::",
	"   :O::::::: ::       :::        ::::::::                 ::",
	"   ::::::::::::    O::::::*::     ::: ::                ::::::",
	"   ::::::::::::   ::::::k::::    :::::::               :::::::        ::::::::::",
	"   k:::::::::::::: ::::::::::: :::O:::::      ::::    :::::::Q       ::::::::::::",
	"   :::::X::::::  ::::: :::::::::::::::::   :::::::::  ::::::::k     ::::::::::::::",
	"    :: :::::k:::::::k::::::::::::::::::::  :::::*::::::::::::::     ::::::::::::::",
	"   ::::::::::::   :::::::Q:::    ::::::::   e:::::::::::::: :::     :::::::::::::",
	"   O:::::::::::   ::::::::::     ::::::::   ::::k::::::::::::::     :::kO::::::::",
	"    :::::::O:::    :::::::::     ::::O:::   ::::::::  :::::::::  ::::::::::::::::",
	"   ::::::::: :        :::::       :::::::    :::: :   ::::::::* :::: :::::::::e::",
	"   :::::::::::                  :::::::::               ::::::::::   ::::::::::::",
	"    ::::::::::                  :::::::::                 ::::: :      :: :: ::::",
	"        :::::                     : :::::                   :::",
	"                                  ::::::",
	"                                  ::::::",
	"                                   ::::",
	"                                   ::",
	"                                   ::",
	"                                   :::",
	"                                  O::::",
	"                                 :::::::k",
	"                               :: :::::*::",
	"                               :::*:::::::",
	"                               :::::::::::",
	"                               *::: :::::::",
	"                              :::::::::::::",
	"                              *::::::::::::",
	"                                ::::::::::",
	"                                k:::::::k:",
	"                                 :::::::::",
	"                                  :::::::",
	"",
	"",
	"",
	"",
]

## The owner's paintings (2026-11-28, Archive_42), one per guide (docs/paint_guides/phl_*),
## each clipped to the islands it owns with tools/rooms/rect_clip.py. The owner painted their
## own props (giant skulls, rib cages, a three-skeleton monument, skull pillars, braziers of
## coals): the map's prop letters, columns and sinkholes were moved to match them, so this
## map no longer comes from tools/rooms/gen_phlegethon.py.
const PAINTS := [
	"res://assets/rooms/phl_ashfall", "res://assets/rooms/phl_ossuary",
	"res://assets/rooms/phl_crossroads_west", "res://assets/rooms/phl_crossroads_east",
	"res://assets/rooms/phl_gauntlet_court", "res://assets/rooms/phl_gauntlet_hall",
	"res://assets/rooms/phl_vault", "res://assets/rooms/phl_forgegate", "res://assets/rooms/phl_throne",
	# the owner's gap fixes (2026-11-29), each cut to the cells it fixes (tools/rooms/patch_cells.py)
	"res://assets/rooms/phl_fix_a", "res://assets/rooms/phl_fix_b", "res://assets/rooms/phl_fix_c",
	"res://assets/rooms/phl_fix_d", "res://assets/rooms/phl_fix_e", "res://assets/rooms/phl_fix_f"]

## Walkable cells the paintings show as lava or leave unpainted: LavaShore lays black lava rock
## over them so every path visibly connects (tools/rooms/rock_patches.py writes this list).
const ROCK := []

const ROOMS := [
	{
		# 1: Charon's boat leaves you on a bare island; hounds come up out of the ash
		"id": "ashfall", "name": "THE ASHFALL LANDING", "rect": [54, 2, 65, 12], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 1.0, "spawn": [["cinder", 4], ["votary", 1]], "far": true},
			{"trigger": {"remaining": 1}, "spawn": [["cinder", 3], ["hoplite", 1], ["bloater", 1]], "far": true},
		],
	},
	{
		# 2: the giant's skull lies at the back; bone nests breed hounds, witches circle
		"id": "ossuary", "name": "THE GIANT'S OSSUARY", "rect": [52, 16, 67, 29], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 4], ["votary", 2]], "far": true, "nests": true},
			{"trigger": {"remaining": 2}, "spawn": [["hoplite", 2], ["amphora", 1], ["bloater", 2]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 3: a crossroads of three islands; each wing wakes in turn
		"id": "crossroads", "optional": true, "name": "THE BURNING CROSSROADS", "rect": [44, 34, 81, 44], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 4, {"area": [54, 34, 64, 44]}], ["hoplite", 1, {"area": [54, 34, 64, 44]}]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["votary", 2, {"area": [68, 35, 81, 44]}], ["cinder", 3, {"area": [68, 35, 81, 44]}], ["amphora", 1, {"area": [68, 35, 81, 44]}]], "far": true, "nests": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["molten"], "area": [44, 36, 51, 43]}], ["bloater", 2], ["cinder", 3, {"area": [44, 36, 51, 43]}]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 4: a square court, then a long colonnade south: Legionnaires hold the hall while
		# witches and skulls come over the lava at its sides
		"id": "gauntlet", "name": "THE CINDER GAUNTLET", "rect": [30, 16, 43, 48], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["cinder", 5, {"area": [30, 16, 43, 26]}], ["votary", 2, {"area": [30, 16, 43, 26]}]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["hoplite", 2, {"area": [33, 34, 40, 46]}], ["amphora", 2, {"area": [33, 34, 40, 46]}], ["bloater", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["shielded"], "area": [33, 30, 40, 40]}], ["cinder", 4], ["votary", 2]], "far": true},
		],
	},
	{
		# 5: a dead end: the molten vault, guarded by a frenzied elite; the best chest on the shore
		"id": "vault", "optional": true, "name": "THE MOLTEN VAULT", "rect": [31, 52, 42, 63], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 0.8, "spawn": [["talos", 1, {"elite": ["frenzied"]}], ["cinder", 4], ["amphora", 1]], "far": true},
		],
		"reward": "legendary",
	},
	{
		# 6: the gate to the throne: broken columns, fire urns, witches crossing the lava
		"id": "forgegate", "name": "THE FORGE GATE", "rect": [18, 33, 28, 42], "lock": false,
		"beats": [
			{"trigger": "enter", "spawn": [["votary", 2], ["hoplite", 2], ["cinder", 3]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1], ["amphora", 2], ["bloater", 2]], "far": true},
		],
		"reward": "chest",
	},
	{
		# 7: the finale (the shore's keeper will rise here; for now a volatile elite and the
		# last of the shore's host); holds the exit portal back to the hub
		"id": "throne", "name": "THE THRONE OF CINDERS", "rect": [2, 30, 14, 45], "lock": false,
		"beats": [
			{"trigger": "enter_delay", "delay": 1.0, "spawn": [["talos", 1, {"elite": ["volatile"]}], ["hoplite", 2], ["votary", 2]], "far": true},
			{"trigger": {"remaining": 2}, "spawn": [["warden", 1, {"elite": ["molten", "shielded"]}], ["amphora", 2], ["cinder", 4]], "far": true},
		],
		"reward": "legendary",
		"exit": true,
	},
]
