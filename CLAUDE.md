# CLAUDE.md — DREAD (working title)

Read this first. It explains what we are making, the look we are chasing, how the art is
produced, how the code is organised and how to test changes. Deeper docs:
[`docs/PLAN.md`](docs/PLAN.md) covers architecture decisions and status,
[`docs/ASSETS.md`](docs/ASSETS.md) covers the sprite/audio contract, and
[`README.md`](README.md) covers controls and dev flags.

## 0. Where we are and how a room gets made (read this first)

**Work on branch `claude/practical-clarke-pigy57`**; it reaches `main` through pull
requests (main and the branch were level on 2026-11-27, at PR #2). Before starting, fetch
and fast-forward it to `origin/main` in case main moved.

**The owner's goal:** a whole dungeon that looks like mockup 01 (Hades-style soul-fire
temple), built room by room. The rooms so far, all in `src/dungeon/layout_temple.gd`
(**the game's default level**; the original test level is `--level=test`):

| # | Room (`ROOMS` id) | Map columns | State |
|---|---|---|---|
| 1 | THE SOUL-FIRE TEMPLE (`temple`) | 0-23 | painted (`assets/rooms/temple_01`, the inked v3, plus `temple_east_01` for the right half, painted with its new enclosing walls) |
| 2 | THE HOODED SANCTUM (`sanctum`) | 26-37 | painted (`assets/rooms/sanctum_01`); its props were moved to match the painting |
| 3 | THE BONE ALTAR (`altar`) | 42-54 | painted (`assets/rooms/altar_01`); no pit: a ritual hall with a central altar, three bone nests that spawn hounds until broken, fire urns, then a shielded elite Legionnaire; drops a chest and opens the exit portal. Props follow the painting (its banners became plain frieze, braziers and candles became painted shrubs) |
| 4 | THE GREAT STAIR (`gallery`) + THE UNDERCROFT (`undercroft`) | 59-79, rows 0-19 | painted in two halves (`assets/rooms/stair_01` = the gallery, `undercroft_01` = everything below the terrace's top edge; each was masked to its half with `clip_paint.py` so they meet along that edge). SOL painted the gallery only to column 76; the painted right end was shifted out one cell to cover column 77 (see the paint guide README). L-shaped and on **two levels**: a long upper gallery (hounds and witches, then a Legionnaire and skulls), a grand stair cut into its front terrace, and a sunken hall 3.3 m below (Legionnaires in the hall while Hex Witches shoot down from the gallery, then a molten elite); drops a chest and opens the exit portal |
| 5 | THE HALL OF SHADES (`shades`) | 84-99, rows 4-16 | painted (`assets/rooms/shades_01`, one painting for the whole hall, guide `--look=90.55,9.05 --zoom=0.525`; the Undercroft corner of the frame was clipped out). A big square hall after the Undercroft (bridge from its right edge at row 14, entering through a doorway in the left wall), modelled on a Hades chamber the owner shared: four hooded shrine blocks around an open central field between gold bands, emblem plates, niche-and-mural walls; three waves ending with a frenzied elite; drops a chest and holds the exit portal |
| 6 | THE ISLES OF LETHE (`lethe`) | 100-122, rows 3-15 | painted (`assets/rooms/lethe_jade`, guide `lethe_01`, `--look=112.75,8.25 --zoom=0.49`: the whole room plus the corridor from room 5 in one frame). Clipped to columns 102+ with `band_clip.py`, plus the corridor floor and its side walls (101,6) and (101,10) copied back (`tools/rooms/restore_cells.py`), and the strip behind the corridor opening that room 5's painting lost when its wall was cut out. Props follow the painting (the west quay's fire urn became amphorae, the east quay's urn and corner amphora were dropped, so the room has no explosive urns). A new kind of room: a **soul-fire lake** (one big pit, `PitFire`) crossed by stone isles and gold bridges, joined to room 5 by a corridor (rows 7-9). West and east quays, a central isle (where the reward chest lands), a south isle with a bone nest, a back ledge with another nest (split by rubble, so the bridges are the only way across), a balustrade along the front. **Soul-fire geysers** (`SoulGeyser`, the layout's `GEYSERS`) erupt beside the three bridges in turn: red ring and hiss for 1.1 s, then a column that burns anyone on the bridge, enemies too. Hex Witches and Flaming Skulls fly over the fire; three waves end with a volatile elite; holds the exit portal |
| 7 | THE WEAVER'S DEEP (`arena`) | 127-148, rows 3-18 | **the boss arena**, painted (`assets/rooms/arena_jade`, guide `arena_01`, `--look=136.5,11.5 --zoom=0.46`, clipped to columns 125+; it lined up as painted, props unchanged). A corridor (rows 10-12, cut through room 6's painted wall with `tools/rooms/cut_walls.py`) leads into a big open floor with four freestanding columns. The boss **Arachne, the Titan Weaver** (`Titan`, `data/enemies/titan.tres`, sheets `titan_walk`/`titan_attack`) rises in the middle; drops a legendary chest and holds the exit portal |

**The hub, THE LAST OBOL (2026-11-28, `src/dungeon/layout_hub.gd`, `--level=hub`):** the
temple's exit portal no longer just goes one depth deeper: it throws the gunslinger out at
the hub, Charon's tavern on his dock at the dead end of the Styx (the owner liked both "a
void dock where souls linger" and "a bar", so it is both: the dead who couldn't pay the obol
drink there on credit). **Painted (2026-11-28):** the owner's painting
(`assets/rooms/hub_01`, original `docs/paint_guides/hub_painted_sol.webp`, guide `hub_guide`,
`--look=13.5,7.2 --zoom=0.43`): violet stone, flower planters, a compass rose, and Charon's
green-sailed ship moored at the quay's front with a gangplank, where the ferry is now used
(the code-drawn boat only shows on the unpainted kit). It turned the pier into a balustrade,
so the landing (where the portal drops you) is reached along the back walkway. Imported with
`walls` and `pits=src/dungeon/layout_hub.gd` (`import_room_paint.py`: dark paint in pit
cells is keyed out, so the soul-fire glints through the lake). Weapons and abilities are holstered there (`Game.in_hub`); **E**
(`interact`) uses whatever `Hub` (`src/hub/hub.gd`) has in reach:
- **Charon's bar** (`HubMenu` "bar"): one drink per crossing from `Meta.DRINKS`, a stat bonus
  until you come back; talking to him tells the story a line at a time (`LayoutHub.CHARON_LINES`).
- **The Soul Forge** ("forge"): permanent upgrades from `Meta.UPGRADES`, bought with souls.
- **Lingering souls** (`Shade`, `LayoutHub.SHADES`): each says its lines in turn.
- **The ferry** ("ferry", the painted ship's gangplank): to the temple or the Phlegethon at
  any depth up to `Meta.best_depth + 1` (`World.sail`).
Figures and set pieces are drawn procedurally until there is art (`Shade`: souls, the smith
and Charon; `HubProp`: anvil, bar bottles, the moored ferry), and hidden in paint guides.
**Souls** (`src/core/meta.gd`, static, saved to `user://progress.cfg`): `Meta.kill_value`
per kill (1, heavies 3, elites +8, a boss 120, +25% per depth), plus a few per cleared room;
the HUD shows them over the health bar. `Build.recalc` adds `Meta.stat_bonus()`. Bot runs,
`--look`/`--shots` stills and paint guides never load or save progress; `--fresh` starts a
blank save. Dev: `--souls=N`, `--hub-menu=forge|bar|ferry`, `--all-shores`. The bot tours the hub (forge,
bar, a soul, ferry) and sails one depth deeper.

**The second shore, THE PHLEGETHON (2026-11-28, `src/dungeon/layout_phlegethon.gd`,
`--level=phlegethon`):** the owner's lava biome (`docs/concept/mockup_03_phlegethon_lava.webp`:
ashen purple rock islands in a sea of lava, a giant half-buried skull with a laurel, bone
heaps, ruined arches, braziers of coals) laid out after their room sketch
(`docs/concept/layout_sketch_phlegethon.webp`), keeping its numbers as the order of play:
1 `ashfall` -> 2 `ossuary` -> 3 `crossroads` (three island wings, a side branch) and
4 `gauntlet` (a court and a long colonnade south) -> 5 `vault` (dead end, legendary chest)
-> 6 `forgegate` -> 7 `throne` (the finale and exit portal; the shore's keeper, its boss,
is not built yet). Sketch x is map i, sketch y is map j. The map was generated once by
`tools/rooms/gen_phlegethon.py` (seeded ragged island edges, causeways, props), then edited
to match the paintings: never regenerate it. **Painted (2026-11-28):** the owner's nine
SOL paintings (`assets/rooms/phl_*`, originals `docs/paint_guides/phl_*_painted_sol.webp`)
with their own props: giant laurel skulls (rooms 1, 4's court, 7), rib cages and bone heaps,
skull pillars (6), a three-skeleton monument (5), braziers of coals on pedestals. Each was
clipped to the islands it owns with `tools/rooms/rect_clip.py` (cell rectangles; tall things
keep their height; neighbouring paintings overlap across causeways), imported with
`holes=src/dungeon/layout_phlegethon.gd` so the dark painted sinkholes show the lava, and
the map's props, columns and sinkholes were moved onto the painted ones (read off
`tools/rooms/grid_overlay.py`, which draws the cell grid over a painting). **Repainted with
painted lava (2026-11-29, the owner disliked the generated lava sea):** the nine paintings now
paint the lava too and are the shore's look; the code lava (`LavaShore.sea`) only shows where
no painting reaches, and `LavaShore` skips its cliffs under paintings. SOL shifted/rescaled
several frames: `tools/rooms/fit_paint.py` fits each onto its guide (scale + offset maximising
the stone mask's IoU; the crossroads east wing was used unfitted). Overlapping paintings that
paint everything are shared by `tools/rooms/own_clip.py LAYOUT tools/rooms/phlegethon_own.json
OUT tools/rooms/phlegethon_carve.json` (each island to its own painting, each lava cell to the
painting owning the nearest island; tall things keep their height; feathered seams), then
imported (`import_room_paint.py` keeps a painting's own alpha). `tools/rooms/lava_mismatch.py
LAYOUT [--fix CARVE]` lists walkable cells painted as lava: `--fix` turns rim cells into lava
while every cell stays reachable and writes the causeway cells the paintings left out to the
carve list (no painting keeps them, so kit stone shows). Props, columns and sinkholes were
re-read off the grid for the repaint. **Black rock where the paint left a gap (2026-11-29, the
owner's call: "just add black floor to have it connect"):** `tools/rooms/rock_patches.py LAYOUT`
finds walkable floor cells the paintings show as lava (big lava regions only: an opening of
the lava mask drops gold plates and brazier flames; later paintings sampled first, as the
game draws them on top) and writes `LayoutPhlegethon.ROCK`; `RockPatches`
(`src/dungeon/rock_patches.gd`) lays ragged slabs of black
basalt over them (z -13, above the paintings) with cracks, a hot seam and a short face where
they meet lava. Rerun it after any repaint or map change. **Gap fixes (2026-11-29):** the owner had SOL paint stone over those cells from six guides (`docs/paint_guides/phl_fix_a..f_*`, the current view with the gaps outlined in red, prompt in the paint guide README); each was cut to its cells and their plain-floor neighbours with `tools/rooms/patch_cells.py` and imported as `assets/rooms/phl_fix_*`, listed last in `PAINTS` so they draw on top. `ROCK` is now empty (one cell, (34,48), became lava to match the narrower painted causeway). `own_clip.py` also hands every
lava cell left unclaimed to any painting covering it, so the game's own lava never shows
through as a square, and the unpainted kit floor is tinted near-black. The crossroads'
east painting left out the centre island and moved the causeway two rows south, so the map
follows it there. `tools/rooms/paint_coverage.py LAYOUT` lists walkable cells no painting
covers: only the ossuary-court causeway is left (SOL painted it off the map's line), drawn
in kit tiles tinted to dark ash (`Dungeon.floor_tint`). How it differs from the
temple: no `ENCLOSE` walls and no soul-fire pits; every void is the **lava sea**
(`lava_sea.gdshader` on a big quad in the world under the islands, `LavaShore.sea`, z -25,
so it can't slide against the islands when the camera leads or shakes; the owner found the
first, screen-space version "moves weird", 2026-11-28; it now drifts slowly one way like a
river, orange with dark red currents, after their mockup; hidden in paint guides), `LavaShore` (`src/dungeon/lava_shore.gd`) draws ragged basalt cliffs glowing
orange where the floor drops into it, a hot seam on every shore, warm lights and embers,
lone spaces inside a room are sinkholes onto the lava, causeways are plain floor with
cliffs on both sides, `Dungeon.fly_margin` (3) keeps flyers within reach of the shore, and
the kit is tinted to ashen rock (`Dungeon.tint_kit`) until it is painted. Shores are listed
in `World.SHORES` (name, `tier` = extra depths of difficulty, `after` = the shore whose exit
portal unlocks it); the Phlegethon is tier 2 (`Game.shore_tier`), unlocked by reaching the
temple's portal (`Meta.shores`), and the ferry lists it. Nine paint guides
(`docs/paint_guides/phl_*`), prompt in the paint guide README: SOL paints the lava pure
black so the game's moving lava shows. The bot clears the whole shore (about 5 minutes at
level 1).

**The third shore, COCYTUS (2026-11-29, `src/dungeon/layout_cocytus.gd`, `--level=cocytus`,
first planned as a forge and re-themed):** the frozen river of wailing, Dante's ninth circle,
where traitors are locked in black ice; its keeper (to come) holds the next piece of the
contract. Ice blue, cyan, deep indigo, black basalt and silver with a touch of gold: nothing
like the jade temple or the lava Phlegethon. From the owner's ten-room grid sketch
(`docs/concept/layout_sketch_forge.jpg`), built **floor-first** (the owner's proposal): the
map is only the floor, read off the sketch by `tools/rooms/sketch_floor.py` (one sketch
square = one cell, sketch x = map i, y = j; doorways added from the sketch's door lines),
`ENCLOSE` puts collision walls on every open edge, and the void cells between rooms are `P`
walls. Paint guides show only the floor (`--floor-guide`; `tools/rooms/floor_lines.py
GUIDE_JSON LAYOUT OUT [GUIDE_PNG]` draws the outline as line art). Rooms (`ROOMS` ids): 1
`rime` the Rime Gate, 2 `wailing` the Wailing Hall, 3 `crypt` the Ice Crypt, the central
crossing, 4 `traitors` the Chained Traitors, 5 `lake` the Frozen Lake, 6 `caina`, 7
`antenora`, 8 `ptolomea` (named after the rounds of Cocytus), 9 `hoard` the Silver Hoard
(optional dead end), 10 `judecca` the Ice Throne (finale, exit portal). **Painted
(2026-11-29) with an image generator** in one style (heavy ink, cel shading, frozen hooded
mourners in the walls, cyan soulfire braziers, silver meander borders): eleven paintings
(`docs/paint_guides/cocytus_*_painted.webp`, guides `cocytus_*_guide/lines.png`, prompt in
the paint guide README), each painting its own walls. Rooms whose guide shows pieces of
the neighbours came back merged, so they were repainted from room-only guides
(`tools/rooms/room_lines.py`, `cocytus_*_room_lines.png`). Each was fitted onto its outline
by its painted silver border (`tools/rooms/fit_border.py`, or `fit_floor.py`; check with
`overlay_lines.py`), then shared by `tools/rooms/room_clip.py LAYOUT tools/rooms/cocytus_own.json
OUT 1.3333` (every floor cell to its room's painting, walls to the room in front of them,
painted walls keep their height but never rise over another room's floor higher than the
game's wall; output at 2048 px with a scaled camera) and imported with `walls`. `PAINTS`
are listed back to front. The layout sets `paint_only_walls`: walls no painting covers and
camera-side walls are not drawn at all (they still block), so near edges are the painted
lip dropping into the dark, as in Hades. Tier 4, unlocked by the Phlegethon's portal;
`GradeLut` preset `cocytus` (icy teal shadows, silver highlights, gentle contrast); the
unpainted kit is tinted cold blue. The bot clears it (about 7-9 minutes). **Its hazards (2026-11-29):** black ice, wailing vents and the frost / shatter loop (section 3
"Cocytus hazards", section 6 "Black ice and wailing vents"), placed by cell in the layout's
`BLACK_ICE` and `FROST_VENTS` (not in `MAP`), built by `World._build_frost()` whenever
`World.is_frozen_shore()`.

**Path guide (2026-11-28, the owner found the branching Phlegethon "super confusing"):**
between fights a trail of gold chevrons on the floor (`PathGuide`, `src/vfx/path_guide.gd`,
BFS over walkable cells) leads toward `EncounterDirector.next_goal()`: the first room in
layout order that isn't cleared, skipping side branches marked `"optional": true` in
`ROOMS` (the Phlegethon's crossroads and vault), then the open exit portal; the HUD says
"NEXT ◆ ROOM NAME" under the controls line. Gold, never red. On every shore, not the hub.

**The story so far (owner approved 2026-11-28):** the gunslinger sold his soul for the
blessed Hellfire revolvers, then walked into the underworld, guns drawn, to take it back.
His contract was torn into pieces, each guarded by the keeper of a shore (Arachne, the
Titan Weaver, holds the first thread). Charon stopped ferrying when the dead stopped paying;
his boat still knows the way if it is fed souls. Each new biome is a new shore with its
keeper as the boss.

**Jade set (2026-11-27, current):** the owner repainted every room in a jade/teal palette
with more irregular stone; rooms 2-5 from the round-2 guides (`docs/paint_guides/*_02_*`),
with their enclosing walls. In the game as `assets/rooms/*_jade` (`LayoutTemple.PAINTS`);
the previous set is `PAINTS_V3`, shown with `--paint-set=v3`. Each painting was clipped to
its room's band of map columns with `tools/rooms/band_clip.py` (room 1: i < 24, room 2:
24-40, room 3: 40-57, room 4: 57-82, room 5: 82-102 (re-cut on 2026-11-28 for room 6's
corridor: the painted near wall over the corridor opening was cut out with its full
upright shape, not just its ground cells), room 6: 102-125 (plus the corridor it owns: see its row in the table; its east wall has the
doorway to room 7 cut out with `tools/rooms/cut_walls.py`), room 7: 125+, cut mid-corridor; walls and props on the
band keep their painted height) so neighbours never paint over each other; room 4's halves
were also split along the terrace edge as before. Room 1's west painting has no enclosing
walls, so its camera-side walls are still kit art.

Rooms are joined by 3-wide stone corridors (map rows 2-4, and rows 13-15 into room 5;
they were gold bridges until 2026-11-27), and `ENCLOSE` walls in every open floor edge
(`Dungeon._enclose_floor`), so the world reads as one building, not islands; the last
room holds the exit portal (`X`, and `"exit": true` in its `ROOMS` entry), which
throws you out at the hub (The Last Obol, below), where the ferry goes back down a depth
deeper (the same rooms, harder). When adding a room after it, move
the `X` and the exit flag. New rooms
go further right in the **same map**: only ever add columns to the right or rows at the
bottom, never insert any before existing ones, or every painting's camera stops
matching its room. Keep a gap of abyss (4+ cells) between rooms, bridged, so each
room's back walls stay tall. **The art comes from the owner's image generator, SOL**, painted over frames the
game renders ("paint guides"). Recipe for every new room:

1. **Lay out the room** in a layout file (copy `src/dungeon/layout_temple.gd`). Rules:
   - The map's **top row and left column are the back walls** (on screen +i is
     down-right, +j down-left). They render 6 m tall automatically. Never put walls
     along the bottom rows or right columns: they would stand in front of the room.
   - Legend: `W` mural wall, `M` soul-fire niche, `P` frieze wall, `O` column, `Q` broken
     column, `:` plain floor, `B` bridge (over a pit or across the abyss), a space inside
     the floor = a soul-fire pit (enclosed void), `k` urns, `n` candles, `p` candelabra,
     `*` soul brazier, `o` laurel-skull plate, `w` cracked slabs, `,` mossy slabs, `S`
     start, `X` exit portal, `_` the face of a drop to a lower floor (void), `/` stairs
     (see "Terraces and stairs" in section 6). Full legend in `src/dungeon/dungeon.gd`
     (`FLOOR_CHAR`, `WALL_CHAR`, `PROP_CHAR`).
   - Check on the guide that nothing tall stands right in front of a feature on screen:
     cells with the same `i - j` line up vertically, the nearer one in front.
   - Keep explosive fire urns (`b`, 3.2 m blast) at least 2 cells off the entry path.
     Props, walls and markers stand on plain stone; only `.` gets random floor variants.
   - The path runs left to right like the mockup; keep one room within about one
     screen so one painting covers it.
   - Hook the layout up in `World._layout()` (as `--level=temple` is) and add `ROOMS`
     beats for its fights.
2. **Render the paint guide** (no HUD, no player, camera saved next to it), then its line art:
   ```bash
   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1536x1024x24" godot --path . --resolution 1536x1024 --fixed-fps 30 --audio-driver Dummy -- --level=temple --look=5.2,8.3 --zoom=0.8 --paint-guide --shots=/tmp/guide --shot-every=5 --quit-after=2.2
   cp /tmp/guide/shot_000.png docs/paint_guides/ROOM_guide.png; cp /tmp/guide/shot_000.json docs/paint_guides/ROOM_guide.json
   python3 tools/rooms/guide_lines.py docs/paint_guides/ROOM_guide.png
   ```
   `--look=X,Y` is the tile point the camera centres on; zoom 0.8 is the framing SOL
   handled best (the sanctum used 0.72 to fit the whole room). Look at the guide before
   handing it over. Guides show every wall solid (no fading around the hidden player)
   and hide the dormant exit portal.
3. **The owner paints it in SOL**: attach `ROOM_lines.png` + the mockup (+ `ROOM_guide.png`
   if SOL takes a third image), with the prompt in `docs/paint_guides/README.md` (edit the
   "What things are" list for the room). Ask for the result **as a PNG file**, not pasted
   inline, and with **pure black** outside the floor.
4. **Check alignment**: `python3 tools/rooms/check_paint.py PAINTING docs/paint_guides/ROOM_lines.png /tmp/check.png`
   and look at it: pits, bridges, columns and props must sit on the red lines. (SOL
   once followed an older guide's framing: try each guide's lines and use the one that fits.)
   SOL sometimes swaps or drops small props (the sanctum came back with amphorae for
   candles, shrubs, and no braziers). Walls and pits must match, but props can follow the
   painting: change the layout's prop letters to what was painted, because each prop
   shows the painting through its own outline. Bone nests are the exception: they keep
   their own sprite (`RoomPaint.KEEP_OWN`) so they still pulse and vanish when broken.
   Black out any stray bits SOL paints on the abyss (the altar came back with ruin
   fragments in a corner) before importing, or they draw over the neighbouring room:
   `tools/rooms/clip_paint.py PAINTING GUIDE_JSON OUT "i,j i,j ..."` blacks out a polygon
   given in layout cells. Where two paintings overlap (room 4), give each its own part
   along an architectural edge the same way; walls and props then draw whichever
   painting shows something at their base (`RoomPaint._pick`).
5. **Import** with the matching guide's camera, then list it in the layout's `PAINTS`:
   ```bash
   cp PAINTING docs/paint_guides/ROOM_painted_sol.webp
   python3 tools/rooms/import_room_paint.py docs/paint_guides/ROOM_painted_sol.webp docs/paint_guides/ROOM_guide.json ROOM
   godot --headless --path . --import
   ```
6. **Test and look**: `check_scripts.tscn`, a bot run in the room
   (`-- --bot --level=... --start=<room id> --quit-after=50`), and a rendered screenshot
   (`--look=... --shots=...`, section 6). If the room layout changes later, the painting no
   longer matches: render a new guide and repaint.

**Current art style (v3, Nov 2026):** the owner had SOL restyle every room painting with
heavy black ink, flat cel shading and purple-tinted shadows on green-grey stone, much closer
to the mockup; all five rooms in the game use it. Keep new rooms in this style: attach one
of the v3 paintings (`docs/paint_guides/*_painted_sol*.webp`) as a style reference next to
the mockup.

How it works: `src/dungeon/room_paint.gd` (painting = floor layer; walls/props draw it
through `paint_cutout.gdshader` so they still hide actors behind them; tiles stay where
the painting has no floor). Gameplay (collision, pits, enemies) always comes from the
layout. Details and limits: `docs/paint_guides/README.md`.

## 1. What we're making

**Genre:** a **2D isometric action-RPG twin-stick shooter**: fast, aggressive, loot-driven
dungeon crawling. It is fully 2D in **Godot 4.7.x (GDScript)**. Characters only *look* 3D
because they are pre-rendered from Blender.

**Feel targets (the original brief):**
- **DreadHunter:** isometric gunplay, aggressive encounters, weapon feedback.
- **DOOM Eternal:** relentless aggression, resource loops, visceral destruction.
- **Diablo IV:** loot rarity, builds, synergies, dungeon crawl.
- **Warframe:** fluid movement and abilities.
- **The Ascent:** dense isometric presentation.

**Pillars:** Speed · Impact · Fluidity · Progression · Chaos *with readability*.

**It is NOT:** a cover shooter, a slow tactical shooter, wave survival, or an extraction
game. "Waves" exist only as encounter beats inside rooms. The player should feel like an
apex predator: dash through formations, flank armoured enemies, pop explosives in crowds,
execute staggered enemies for health. **The game must be fun before it becomes big.**
Judge every feature by: does it make combat more satisfying, responsive, readable, or create
interesting decisions / build diversity?

**Original directive guardrails (keep honouring them):**
- Movement is never locked by animations; shooting, dashing and abilities overlap freely.
- Every enemy attack is telegraphed (pose + ground marker + sound) and is interruptible
  by stagger.
- Encounters mix enemy roles; never just "more of the same enemy".
- Loot modifiers change *behaviour* (pierce, ricochet, split, chain, explode, sustain),
  not just numbers.
- Camera shake is budgeted, hit-stop is short and rare, and VFX must never hide the fight.
- The architecture is modular and data-driven (Resources, a signal bus) and avoids giant
  scripts.

## 2. Art direction: Hades-style visuals, DreadHunter gameplay

The owner wants the game to look like **Hades**, with gameplay closer to **DreadHunter**:
a **hand-inked, cel-shaded mythic Greek underworld**.

**Concept art by the owner (the target look):**

| Mockup | What to take from it |
|---|---|
| ![](docs/concept/mockup_01_soul_fire_temple.webp) `docs/concept/mockup_01_soul_fire_temple.webp` | Dark green-stone temple, gold Greek-key (meander) trim, laurel/skull floor emblems, broken columns, urns, candles, **bright green soul-fire pits**. Gunslinger (hat, red scarf, dual pistols) with dash afterimages and golden tracers. Enemies: shield/sword skeleton warriors with green flame, flaming skulls, magenta enemy projectiles. HUD: portrait in a gold diamond plus a long red health bar (bottom-left), Q/E diamond ability icons (bottom-centre), "WAVE 2/4" plate with diamond pips (top-right), ammo "18/36" with bullet icons (bottom-right). |
| ![](docs/concept/mockup_02_forge_lava.webp) `docs/concept/mockup_02_forge_lava.webp` | **Second biome (not built yet):** forge/lava: molten channels, gears, chains, red banners, furnace altars, giant statue head. Enemies: floating sorceresses firing red diamond shard spreads, hellhounds, cloaked shield warriors. Same HUD language. |
| ![](docs/concept/gunslinger_design_armed.webp) `docs/concept/gunslinger_design_armed.webp`, `gunslinger_design_holstered.webp` | **The player character, the owner's own design (2026-11-27):** black double-breasted long coat with gold piping and buttons, sleeves rolled to the elbow (cream cuffs), big red scarf with flowing tails, black flat-brimmed hat with a square crown, red band and gold trim, brown gauntlet gloves, belt with a square gold buckle and two holsters, brown knee boots with gold-edged cuffs, ornate gold flintlock pistols. `build_player.py` models him after it, and the HUD portrait is cut from it (`tools/ui/portrait_from_art.py`). |

**Gameplay/feel references (DreadHunter screenshots):** `docs/concept/ref_dreadhunter_01..05_*.webp`.
These show camera angle, scale, density, HUD placement and lightning/critical-hit VFX.
They are reference only and not shipped art.

**Style rules:**
- Thick dark ink silhouettes and inner lines.
- 3-band toon shading with purple-tinted shadows.
- Saturated but dark palette: green-black stone, gold accents, crimson cloth.
- Bright emissive accents: green soul-fire, warm torches, magenta enemy magic.
- Strong colour separation: player is warm red/gold, enemies get a red rim and elites a
  gold rim, danger telegraphs are always red, spawns are green.
- UI font is **Cinzel** (`assets/fonts/`, OFL licence included), with gold frames and
  diamonds.

**The owner plans to make their own final art eventually.** Treat everything in
`assets/sprites` as high-quality placeholder. Keep all art behind the sheet contract
(`docs/ASSETS.md`). Never hard-code sprite sizes or offsets in gameplay code.

## 3. Current state (what exists)

All of this is playable, and a bot plays the whole route without errors:

- **Player (gunslinger):**
  - Responsive movement and a 2-charge dash with i-frames. The dash's speed carries into the
    run and bleeds off gently (`DASH_CARRY`, `CARRY_DECAY_M`), presses are buffered so dashes
    chain (`DASH_BUFFER`), and a kill during or just after a dash refunds a charge
    (`DASH_KILL_WINDOW`).
  - Twin-stick aim: mouse soft-lock (onto enemies, and onto breakable props such as nests
    and urns: shots fly at muzzle height, so without it a diagonal shot at a low prop
    passes visually through it and misses), or stick with aim assist.
  - Three weapon slots: Twin Hellfire Revolvers (alternating barrels), Hellmouth
    Blunderbuss, Stormcaller (heat-based chain lightning).
  - Longshot (charge rail) as loot, and three void guns (2026-11-28; the owner wanted
    magenta, blue and purple shots): **Nyx Repeater** (`repeater`, magenta, fast auto,
    ricochet), **Styx Lance** (`lance`, blue, heavy semi-auto bolts, pierce 3) and **Erebus
    Scattergun** (`scatter`, purple pellets, ricochet). They start in the backpack (Tab to
    equip) and drop as loot; they reuse the rifle/rail/shotgun torsos. Bolt heads stay
    tinted (not white) so each gun keeps its colour through the bloom. Dev flag
    `--weapons=a,b,c` sets the three slots.
  - F Firebomb (was RMB until 2026-11-27).
  - Movement (owner: "should feel as satisfying as DreadHunter / Hades"): 7.6 m/s with
    snappy accel/stops; dash 6.1 m (bursts out, eases into the landing, exits at 1.3x run
    speed), with dust, a shock ring, a speed streak, dense afterimages and a camera push.
  - Feel pass (2026-11-28, owner: "the control and movement could feel slightly better"):
    up/down movement and dashes are 1.3x faster in metres (`SCREEN_Y_COMP`: at the 2:1
    camera a metre up the screen is half the pixels of one across, so up/down felt like half
    speed); a change of direction swings the velocity round and keeps its speed
    (`TURN_RATE`; a reversal still brakes); rubbing a wall at a shallow angle (a diagonal
    corridor run with one key) keeps 95% of the speed (`WALL_GLIDE`); analog sticks reach
    full speed at ~75% tilt (`STICK_GAIN`); the camera's run lead is eased on its own, so
    starting, stopping and dashing don't lurch the view (`GameCamera._lead`).
- **Abilities:** Q Shock Nova, E Seeker Swarm, RMB **Hellfire Saber** (`blade.gd`; the
  owner found the old whip pointless, so it was removed 2026-11-27). Melee is part of
  moving, so it sits on RMB for fast presses:
  - Tap or hold for slash, back-slash, heavy cleave. Each swing lunges forward and snaps
    onto an enemy in front within 4 m; the next swing can cancel the end of the last.
  - RMB during or right after a dash: a piercing dash-slash.
  - Any swing on a staggered (or nearly dead) regular enemy executes it for health and
    ammo; heavies only below 30% health. Elites and bosses are never executed (the owner
    saw the sword melt them): a staggered one takes a PUNISH hit (1.6x, guaranteed crit),
    and the sword builds stagger on them at half rate. Every sword kill spills ammo and
    health (the DOOM loop: diving in is how you refill).
  - The slash cuts enemy shots out of the air. Drawn by `vfx/slash_fx.gd` (a hellfire
    crescent swept on the ground plane), and the gunslinger swings a glowing saber with
    it: `PlayerVisual.swing()` swaps the torso for a sword sheet for the swing's length
    (light, the light one played backwards for the return cut, heavy, thrust), timed so
    the blade crosses while the crescent sweeps; the legs keep running.
  - **Dash animation:** while dashing (and 0.07 s after, the landing) the whole body is
    one sprite in a low lunge (`player_dash`: push off, flight, landing), drawn on the
    legs sprite with the torso hidden, so the afterimages show the lunge too.
  - **Death animation:** the killing blow knocks him over backward (`player_death`, 16
    dirs × 5 frames: hit, knees buckle, falling, hits the ground, lying still; hat and
    pistols fall away), in a moment of slow motion; he lies still, then burns away in
    green soul-fire with souls rising (`PlayerVisual.play_death` / `update_death`, the
    entity shader's dissolve) before the respawn. `--die-at=S` drops him dead S seconds in
    (with `--look` it plays in an empty room); `--dmg-mult=N` forces deaths in a fight.
  - **Hit reaction:** every hit knocks the sprite a few px along the blow; a flinch
    (`player_hit`, whole body, 16 dirs × 3 frames: the blow lands, stagger, recover, facing
    the attacker) plays at most every 0.5 s and not while running flat out (it would skate).
    Movement is never locked by it. `--hit-at=S` lands a 10-damage hit at S s, then every 1.5 s.
  - **Idle:** standing still for 0.6 s without firing, he drops into a relaxed loop (whole
    body, 16 dirs × 6 frames over 2 s, one per torso): `player_idle` pistols lowered at his
    sides like the design, `player_idle_shotgun` the blunderbuss carried at the hip muzzle
    down, `player_idle_arc` the stormcaller cradled across the body, `player_idle_rail` the
    longshot resting on his shoulder; breathing, coat and scarf stirring. Moving, firing, a
    swing, an ability or a hit snaps him back to the aiming stance.
  - All the whole-body animations (dash, flinch, idle, death) are drawn on the legs sprite
    with the torso hidden (`PlayerVisual._set_body`); a saber swing keeps the two layers.
- **Enemies** (internal ids stay `mite/spitter/brute/bloater`; names and art are themed):
  - **Hellhound** (`mite`): flanking swarmer, pounce.
  - **Hex Witch** (`spitter`): flying caster, shard fans.
  - **Shade Legionnaire** (`brute`): tower shield = 70% frontal armour (breakable), weak
    back, slam + charge, stuns itself on walls.
  - **Flaming Skull** (`bloater`): flying kamikaze that hurts enemies too.
  - **Elite affix layer:** frenzied, shielded, volatile, molten.
  - **Idle and hit reactions (2026-11-28):** the four regular enemies have an idle loop
    (`<name>_idle`, 16 dirs × 6: the hound sniffing about and panting, the witch weaving
    over her orb, the legionnaire on guard, the skull bobbing with its jaw chattering),
    played whenever one stands still, and a hit sheet (`<name>_hit`, 16 dirs × 4: the blow
    lands, recoil, reeling, recovering). Hits flinch them (at most every 0.4 s, elites half
    as often, never over a wind-up or an attack, so telegraphs stay readable); while
    staggered they reel, rocking between the reeling frames (the legionnaire's shield
    drops: he's open). `EnemyData.sheet_idle` / `sheet_hit`; empty for the boss (a titan
    doesn't flinch at bullets) and the spiderlings (titan sheets). `--look=X,Y
    --enemy-pose=S` lines one of each up beyond the player, held still: idle, a hit at S s,
    staggered 1.5 s later. The Phlegethon's roster (below) has no idle or hit sheets yet:
    with the fields empty they keep the old behaviour.
  - **The Phlegethon's own roster** (2026-11-28, after **the owner's "Ashen Underworld" design
    sheet**, `docs/concept/enemies_ashen_underworld.webp`; follow it): models in
    `tools/blender/build_ashen.py` (purple cloth, gold, bone, lava cracks; 8 directions,
    `-- preview` renders a contact sheet, `-- threads=2 NAME ...` renders sheets, ~35 min for
    all six in two processes). Behaviours are variants of the temple's:
    - **Ash Hoplite** (`hoplite`, `Hoplite` < `Brute`): skeleton spearman, round shield =
      frontal armour; a spear **thrust** down a red lane with a lunge (`Brute.thrust`), and the
      shield rush.
    - **Ribbound Warden** (`warden`, `Warden` < `Brute`): rib-caged hulk with a coffin shield
      (75% frontal armour) and a crescent axe chopping a wide circle; no charge, 950 HP.
    - **Talos Remnant** (`talos`, `TalosRemnant` < `Brute`): bronze giant; its hammer slam sends
      an orange fire ring across the island (`SoulRing.fire`); the molten core makes its back
      the weak spot (`back_mult` 2.0); 1100 HP.
    - **Cinder Hound** (`cinder`, `CinderHound` < `Mite`): two-headed hound; its pounce leaves a
      short trail of burning ground. Bone nests on the Phlegethon breed these (`World.SHORES`
      `breed`, `World.nest_breed()`).
    - **Pyre Votary** (`votary`, `Votary` < `Spitter`): robed priest with a burning skull censer;
      keeps its distance and lobs fire onto red circles at and around the player, leaving
      burning ground (`SkyStrike` "fire").
    - **Amphora Spitter** (`amphora`, `Amphora` < `Spitter`): a walking urn; spits one big molten
      glob where you are heading, and bursts into fire when broken (hurts enemies too).
    `Brute` takes `slam_r_m`, `slam_reach_m`, `thrust`, `can_charge` and an `after_slam()` hook
    for these variants.
  - **Boss: Arachne, the Titan Weaver** (`titan`, `src/enemies/titan.gd`, room 7), after
    **the owner's own titan design** (a mockup they made, 2026-11-28; follow it closely): a
    colossal spider (~7 m) of purple chitin with glowing magenta cracks, a bone skull mask
    with magenta eyes, huge ivory tusks sweeping out and up, big yellow-gold plates arching
    along its back, and an amber heart glowing out of its rear and through its belly.
    Its masked front is armoured (`front_armor`, breakable) and it turns slowly; the heart is
    the weak point (`back_mult` 2.2), so the fight is about circling it. 9000 HP (the owner
    found the first version far too easy, 2026-11-28). Attacks, all telegraphed: **stomp**
    (red circle in front) that **shakes rocks loose from the ceiling** onto red circles at
    and around the player (`SkyStrike` "rock"; rocks crush spiderlings too); **charge**
    aimed where the player is heading (red lane; a wall or column in the way stuns it for a
    long opening, but the crash brings more rocks down); **venom volleys** (fans of big inked shards, `Projectile.size` 2.8; every other one falls
    short and splashes a venom pool, tag `venom_pool`); stomps drop 4-10 rocks and a crash
    6-12;
    **venom mortar** (6-10 globs arc onto red circles around the player and leave burning pools, `SkyStrike`
    "venom"); **brood**: spiderlings (`spiderling`, a tiny copy of itself on hound
    behaviour, `data/enemies/spiderling.tres`) and from phase 2 Flaming Skulls. From phase 2
    (below 60%) also a **magenta fire nova** (`SoulRing`: dash through it or outrun it) and a
    **spiral** bullet storm (rotating arms of shards). Phase 3 (below 25%) enrages it
    (faster, shorter cooldowns, double charges and rings, more rocks). The bot dodges the
    red circles through the `ground_danger` group. Bosses blink faintly when hit and keep
    their colours (status and wind-up tints are scaled down): a full white flash per bullet
    hid the design. The HUD shows a boss
    bar with phase marks; its death is a slow-motion chain of amber and magenta blasts. Sheets are
    8 directions and colour + emission only (no normal map) to keep VRAM down;
    `Enemy._update_visual` reads the direction count from the sheet.
- **Cocytus hazards (2026-11-29; the frozen shore, `--level=forge` until it is renamed
  `cocytus`):** they make fights more interesting, not slower.
  - **Black ice** (`BlackIce`, `Dungeon.ice` / `Dungeon.ice_at()`, a smooth 0..1 field):
    the gunslinger keeps only part of his grip (`Player.ICE_*`: push 42%, braking 17%,
    turning 30%), so stops become ~1.9 m slides and turns drift wide, but input always
    steers; a dash exits faster (`ICE_CARRY` 1.6) and that momentum bleeds off far slower,
    the dash drift; skidding throws ice shavings and scrapes (`Player._skid`). Enemies'
    footing is 22% (`Frost.ENEMY_GRIP`): hounds overshoot and slide past. Knockback on ice
    keeps going (friction `ICE_FRICTION_M` 7 m/s² plus drag `ICE_DRAG` instead of the
    floor's 55 m/s²), so a blunderbuss or heavy cleave sends a body skating; hitting a wall
    or column at 4+ m/s is a **slam** (`Frost.wall_impact`: 10% + 2.5%/m/s of its health,
    max 45%, elites half, stagger, chill, a crunch); a skating body that runs into another
    passes its momentum on (bowling, `Frost.collide`).
  - **Frost / shatter** (`src/combat/frost.gd`): frost sources (vent bursts, slams) build
    `Enemy.chill` (slows up to 45%, pales the sprite; elites at 55%, bosses are only slowed);
    at 100 the enemy **freezes** for 1.7 s (elites 1.1): its attack is cut off, it is a
    block of ice (`IceBlock`, shivers and cracks before the thaw), its frontal armour is no
    use and it slides almost freely. A **hard hit** on a frozen enemy (melee, explosion,
    any shot with 1.5+ m/s knockback such as the blunderbuss, a hit for 20% of its health,
    a slam credited to the player) **shatters** it: regulars die on the spot (SHATTERED,
    two health orbs and ammo, ice burst); elites and bosses take a punish hit instead
    (2.5x, at least 12% of their health, crit) and come out of the ice reeling. The shatter
    is decided in `Combat.hit_enemy()` (`Frost.before_hit`), so every Build/Perk hook
    fires; slams are credited to whoever caused the knockback (`Enemy.knock_src`). The
    saber prefers frozen targets and never executes/punishes them (it shatters them).
  - **Wailing vents** (`FrostVent`, layout `FROST_VENTS`): a traitor's mask in the floor on
    a shared clock (idle 3 s, warn 1.1 s: red ring, frost sucked into the glowing mouth,
    a rising wail; burst 0.55 s). The burst chills everything in its 2.1 m ring once:
    enemies +110 chill (regulars freeze, elites need two) and a small outward push (frozen
    bodies slide on the ice; only the player's blows shatter them against walls), the
    player 9 damage and a short slow with a frost tint (`Player.apply_chill`, never a
    freeze; dash i-frames dodge it). Lure them in, then shatter them.
  - Sounds `ice_shatter`, `ice_crack`, `ice_freeze`, `vent_wail`, `frost_burst`, `ice_skid`
    (`gen_sfx.py`). The bot prints `[bot] frost {...}` (freezes, shatters, slams, bowls,
    vent hits). Dev: `--freeze-at=S` freezes every enemy at S s, `--shatter-at=S` shatters
    every frozen one (with `--look` and `--enemy-pose`, for stills).
- **Loot:** six rarities, stat affixes, behaviour affixes and legendary/mythic perks.
  Also inventory (Tab), XP/levels and four attributes.
- **Dungeon:** the temple dungeon (default, section 0) and the original handcrafted test
  level (`--level=test`, `src/dungeon/layout_test.gd`, ASCII):
  - Threshold → Bone Corridor → secret Reliquary behind a breakable wall.
  - Locked Kennels arena (nests spawn hounds until destroyed).
  - Stormwalk (shock-plate hazard).
  - Hall of the Legion (elite finale) → descent portal to depth N+1, with harder enemies.
- **Temple look-test room** (`--level=temple`, `layout_temple.gd`), built toward mockup 01
  and now covered by the owner's SOL painting (`assets/rooms/temple_01`, see "Paint guides
  and room paintings"); `--no-paint` shows the kit underneath:
  soul-fire pits with capstone lips (the owner's pit pack), gold Greek-key bridges with
  sunburst medallions, mural walls with the hooded figure and laurels, green fire niches,
  dark green columns, grey slab floor. **The owner's goal (2026-11-27): make this room
  match the mockup, then build a whole dungeon from that concept**, so every piece is
  modular (pits from any void shape, bridges from `B` cells, walls by legend).
- **Presentation:**
  - Pooled VFX: particles, lights, decals, telegraphs.
  - **Combat feel (2026-11-28, the owner asked for exaggerated, epic, satisfying combat):**
    - Muzzle flashes are big (`VFX.muzzle`, `MUZZLE_BOOST`) and, since 2026-11-29, built on
      Claude of Duty's rules for a flash (github.com/mshumer/claude-of-duty `src/fx/muzzle.js`,
      MIT; the owner asked): no radial stars (the "cartoon sticker"); 3-5 one-sided tongues of
      gas (`TexGen.flash_lobe`, 4 noise variants in `T.lobes`, a port of their FLASH_LOBE
      painter) leave the crown at uneven angles, one choked short and one long, re-rolled
      every shot; a small lumpy core (`T.flash_core`) and a white-hot heart are the only white;
      the gas is the gun's own colour, dim enough that bloom keeps the hue; a short forward
      jet, powder sparks in a forward cone, smoke after. 2-4 frames. Pooled flash layers
      (`VFX.flash_layer`), never new nodes per shot. Rapid-fire guns get less light.
      `--muzzle-test=S` fires one flash per gun at S s and freezes time, to look at them.
    - Bullets and pellets draw a tapering ribbon of light along their path
      (`ProjectileSystem.TRAIL_LEN`, `_ribbon`); a spent bullet's trail lingers for
      `AFTERGLOW_T`. The rail beam is thicker and lasts 0.45 s; lightning has a soft halo
      (`VFX.LIGHTNING_BOOST`). Impacts use star flashes and more sparks.
    - Hits squash and stretch the enemy (`Enemy._hit_punch`). Kills fling the corpse along
      the blow with a hop and a spin while it burns away, pop a white-hot star and a ring,
      and send green soul motes arcing into the gunslinger (`VFX.soul_streaks`).
    - `KillFeel` (`src/vfx/kill_feel.gd`): 3+ kills within 0.8 s call out CARNAGE /
      MASSACRE / ANNIHILATION / APOCALYPSE with a forced hit-stop and a camera punch; an
      elite's death and the last kill of an encounter trigger `Game.slowmo` (real-time
      slow-motion that eases back to full speed; hit-stops still freeze on top of it).
    - The gunslinger leans into runs and stretches into dashes (`PlayerVisual`), a dash
      leaves a golden light streak (`DashStreak`), and the camera leads along the run.
    - Second pass (owner: "a lot more", after a DreadHunter-style shooter reference):
      every muzzle flash, impact and dash also throws a starburst of long thin spikes of
      light (`VFX.spikes`, `MUZZLE_BOOST` 2.3, a 96-layer flash pool).
  - **Mood:** a drifting ground fog over the floor (`GroundFog`, a noise shader quad that
    follows the camera, z -13; off on the Low preset), denser ambient embers and green
    soul-motes (`AmbientMotes`).
  - **Exit portal** (`ExitPortal`): hidden until the last fight is won, then it tears open
    as an upright black-and-purple vortex on a rune circle (y-sorted with walls and actors,
    so it stands in front of the back wall). `--open-exit` opens it at once, to look at it.
  - Hit-stop, trauma shake, HDR glow, post FX.
  - **Colour grade (2026-11-29):** the full post shader runs the frame through a 33³ lookup
    table computed in code (`GradeLut`, `src/vfx/grade_lut.gd`, a port of Claude of Duty's
    procedural grade `src/render/lut.js`: ASC-CDL, split tone, saturation, film-shoulder
    highlight desaturation, a contrast S-curve on mid grey). One preset per place (`temple`:
    cool teal shadows and gold highlights; `phlegethon`: ember highlights, plum shadows;
    `hub`: violet dusk), set by `World._apply_grade()`; `--grade=none` turns it off to
    compare. Full post only (Medium/High).
  - **The frozen shore's air and ice kills (Cocytus, 2026-11-29):** everything keys off
    `World.is_frozen_shore()` (the one place the id is checked: `forge` or `cocytus`;
    `--no-frost` turns it off for A/B), which sets `VFX.frost` before each level is built.
    - `FrostAtmosphere` (`src/vfx/frost_atmosphere.gd`, built with the level, kept on the
      camera): snow in three depths (fine flakes under the actors at z -12, a mid layer, a
      few big out-of-focus flakes in front of the lens at z 40) plus twinkling glints, all GPU
      particles drifting down-right with the wind. **Light design** (round 2, after a blind
      comparison with Hades): every room gets 1-2 cracks of glacial light high in its back
      wall, each throwing a textured beam (a Polygon2D with a streaked, dusty beam shader, z 30,
      off on Low) down onto a soft pool of cold light, and a warm flickering brazier sconce on
      its left wall as the warm counterpoint; the level's even overhead fill is dimmed so rooms
      read as pools of light and dark; cold mist is banked along the base of the walls (static
      sprites with a breathing noise shader). **Breath** puffs from the gunslinger every ~2 s
      and from a nearby walker now and then; a quiet
      looping **wailing wind** (`assets/audio/wind_cocytus.wav`, `gen_sfx.py`).
    - `World._apply_mood()`: warm `AmbientMotes` off (`set_frost`), `GroundFog.set_cold`
      (cold blue, finer grain, faster drift, kept clear around the middle of the screen where
      the fight is), `PostFX.set_frost` (the vignette goes indigo
      and pale rime with crystal veins creeps in from the corners; the lite shader only cools
      and frosts the rim), CanvasModulate a touch cooler, grade preset `cocytus` (cyan
      highlights, indigo shadows, pale-blue whites). Shore names are announced in ice blue,
      and sailing there flashes cold blue instead of soul-green.
    - `FrostFX` (`src/vfx/frost_fx.gd`, pools made only on that shore): a kill **shatters**:
      the body freezes pale cyan and dissolves in 0.2 s while inked ice shards (`TexGen.
      ice_shards`, a 4-frame atlas picked per particle) tumble out along the blow and up,
      glints twinkle, frost dust puffs, a cold star pop, ring and light, `ice_shatter(_big)`
      sounds, and hoarfrost (`TexGen.frost_decal`) is left on the floor (a full bloom under
      heavies and elites, a faint dusting under the rest). Bullet hits throw six-pointed
      frost crystals and a cold glint instead of sparks and blood (wall hits keep some of the
      gun's colour). No white-outs: frost pops are cyan, not white, and their rings are half a
      body wide. Executions are sequenced (the saber's crescent, then the ice bursts 0.07 s
      later, no extra ring or flash).
    - Everywhere: an enemy's hit flash is capped at 32% (`Enemy.FLASH_CAP`, ~2 frames) and never
      covers the ink outline (`entity.gdshader`), so a hit enemy stays readable (pale cyan on
      the frozen shore). Lightning has a white-hot core, forks and a strike spark. Banners sit
      high (9.5% down) and fade in 2.1 s; the controls line hides during fights; call-outs
      (`VFX.popup`) use heavy Cinzel with a thick ink outline and always scale-pop. Enemy shots (`shard`, `acid`) and
      energy hits are unchanged. `--frost-test=S` fires three shatters and three impacts at
      S s and freezes time mid-burst, for stills.
    - Software-rendered screenshots (lavapipe) look far too dark with HDR 2D on: take them
      with `--gfx=high --g-hdr=false` (the auto preset there is Low: no fog, shafts or full post).
  - Normal-mapped dynamic 2D lights.
  - Green soul-fire abyss shader.
  - Procedural SFX and layered music.
  - Gold-diamond HUD and minimap.
- **Performance:**
  - Low/Medium/High presets (V, auto-picked by GPU, auto step-down below 45 FPS).
  - VRAM-compressed sprites (~122 MB).
  - Tiered static lights and a 1080p render cap on large screens.
  - F3 overlay.

**Not built yet / next ideas:**
- Still missing from mockup 01: the broken rock edge and dark broken posts in the
  foreground, a large laurel-skull floor plate, candles on ledges, skeleton sword-and-shield
  warriors with green-flame heads, and moodier lighting (darker edges, pools of light).
- A full dungeon built from the temple pieces (the owner's next step after the room).
- The Phlegethon's keeper (its boss, room 7) and its paintings; a forge biome (mockup 02).
- Basic skeleton swordsman enemy.
- A boss with phases.
- Skill tree (reuse `Build.stat()` and perk hooks).
- Procedural room stitching.
- Options menu (progress is saved: `Meta`, user://progress.cfg).
- Painted-art pass over the renders.
- Tuning by human playtest.

## 4. Code map

```
src/world.gd        Scene root: layers, environment, level build/rebuild, enemy factory, graphics presets, dev flags
src/autoload/       InputSetup (all bindings) · Events (signal bus) · Game (refs, hit-stop, settings) · Audio · VFX
src/core/           iso.gd (projection math) · sheet_db.gd (sprite sheets) · damage_info.gd
src/player/         player.gd (controller, movement, dash, weapons, inventory) · player_visual.gd (legs+torso compositor)
src/combat/         weapon_data/weapon/weapon_db · projectile(_system) · combat.gd (hit/explode) · build.gd (stats + perk hooks) · perks/
src/enemies/        enemy_data · enemy.gd (base FSM, armour, stagger, status, death) · mite/spitter/brute/bloater · elite.gd
src/abilities/      shock_nova · seeker_swarm · blade (RMB saber: combo / dash-slash / execute)
src/loot/           item · loot (generation/drops) · pickup
src/dungeon/        layout_test (ASCII + rooms/beats) · layout_temple (mockup look-test room) · dungeon.gd (grid collision, DDA raycast, flow field, floor/walls/lights) · pit_fire (soul-fire in enclosed chasms) · terrace (drops and stairs between floor levels) · encounter_director · prop · doors/portal/shock floor
src/ui/             hud.gd (procedural HUD + minimap) · inventory_ui.gd · hub_menu.gd (forge / bar / ferry screens)
src/hub/            hub.gd (stations, prompt) · shade.gd (souls, Charon) · hub_prop.gd (anvil, bar, ferry)
src/core/meta.gd    souls, forge levels, drink, save (user://progress.cfg)
src/vfx/            shaders/ (entity, glow_rim, post, post_lite, void_bg) · camera · post_fx · telegraph · tex_gen · glow_mat
src/debug/          bot_driver.gd (automated playtester)
data/weapons, data/enemies   .tres definitions — tune numbers here, not in code
```

**Key concepts:**
- **Three coordinate spaces** (`src/core/iso.gd`):
  - *screen* = node positions.
  - *ground* = `(x, y / 0.5)`, true metric with 1 m = 90.51 px. All speeds, radii and
    AoE use this.
  - *tile* = grid coords, where walls are axis-aligned squares.
- **Projection:** classic 2:1 isometric, like the owner's mockup: a 2 m cell is a 256×128
  diamond and a metre of height is 78.38 screen px (camera pitch 30°; it was 48.6° /
  256×192 until Nov 2026, changed so rooms read like the mockup).
  `Iso.lift(g, h_m)` draws a point that is h metres above the ground.
- **Collision:** custom grid collision and DDA raycasts (not physics bodies) for actors
  and projectiles. Enemy AI uses a flow field toward the player plus soft separation;
  stepping into a cell with a standing prop costs more (`Dungeon.PROP_FLOW_COST`), so
  enemies walk around props instead of getting stuck pushing into them, and they only walk
  straight at the player when a body-wide corridor is clear (`Enemy._clear_walk`), so they
  don't grind against a column's corner. Still keep props
  from boxing in corners: the bot log prints where the last enemies are (`left:`) when a
  room stalls.
- **Combat routing:** all player damage goes through `Combat.hit_enemy()`, so the
  `Build`/`Perk` hooks (`before_hit`, `after_hit`, `on_kill`, `on_fire`, `on_dash`,
  `on_explosion`) fire for every source. To add a modifier, write a Perk class in
  `perk_lib.gd` and give it an `INFO` entry.
- **Content is data-driven:**
  - New gun = a `.tres` file plus an optional torso sheet.
  - New enemy = a `.tres` file plus a behaviour subclass of `Enemy`, registered in
    `World.spawn_enemy()`.
  - Room encounters = `ROOMS` beats in the layout file.
- **Systems talk through `Events` signals.** The HUD, audio, encounters and bot listen
  there.

## 5. Art production method (Blender → 2D sprites)

All placeholder art is built procedurally in **Blender via the `bpy` Python module**:
models are made from primitives in code, then rendered through a custom stylizer.

- **Setup:** `python3 -m venv ~/venvs/bpy && ~/venvs/bpy/bin/pip install bpy==5.3.0 pillow numpy`
  (needs Python 3.13). Always `import common` before `from mathutils import ...`,
  because bpy provides mathutils.
- **Rig** (`tools/blender/common.py`): orthographic camera, yaw 45°, pitch asin(0.5) =
  30°, 90.51 px/m, so it matches `Iso` exactly (`common.ISO_K` = `Iso.K`). Key light from screen upper-left, cool
  rim from behind.
- **Stylizer** (`render_stylized()`): every frame is rendered at 2× supersampling as
  separate Cycles passes:
  - flat **albedo** (emission branch inside every material)
  - **lighting** (white diffuse override, including self-shadowing)
  - **meta** (metalness, emissive flag, view depth)
  - **normal** (top-down frame for Godot `Light2D`)
  - **emission**

  numpy then composites them:
  - 3 light bands with purple shadow tint
  - gold/metal glints
  - paper grain
  - ink lines from depth/normal/albedo discontinuities plus a dilated outer silhouette

  The result is downsampled to final size. Tune it with `common.STYLE`.
  `build_env.py` uses calmer `ENV_STYLE`/`FLOOR_STYLE` so floors stay readable under
  combat.
- **Painted textures** (`tools/blender/textures/`): environment surfaces can use painted
  images instead of flat colours. They are made with the environment prompt book
  (https://claude.ai/artifact/9JXvw5rE37iezcSMhqP5Yv) and must be flat and straight-on,
  never isometric.
  - `C.mat(..., tex=C.tex_path("file.png"), tex_size=(x, y, z))` maps one onto a model
    (metres per repeat along object X/Y/Z, centred on the object's origin). The image
    feeds the albedo pass too, so shading, ink lines and normal maps still come from the
    stylizer. Options: `tex_proj` (`"FLAT"` for floors, because Cycles' box projection
    swaps axes on upward faces; `"BOX"` for walls), `tex_rot`, `tex_extension`
    (`"EXTEND"` for single non-tiling images), `tex_gain`, and `tex_emit` for painted
    light such as flames.
  - `build_env.py → PAINTED` says which file each floor/wall kind uses. A missing file
    falls back to the modelled look, so the kit still runs without textures.
  - Current set: floors are large 50–90 cm slabs, lifted ×1.3 in the material (`flag2`
    uses the same slabs turned 90°). `tools/blender/prep_textures.py` makes them from the
    kit originals in `textures/kit_2026-11-27/textures_large_slabs/`: it evens out
    slab-to-slab colour (otherwise the 2 m repeat reads as a checkerboard) and blends the
    edges so the image repeats (`slab_worn`, `slab_damaged`, `slab_moss_bones`). Its
    `cool()` then makes the copies the game actually uses (`slab_*_cool`): half the
    saturation and slightly cooler, because the mockup's floor is grey stone, not olive,
    and with the slab joints widened and darkened, because the kit's hairline joints
    vanish at game size. `slab_worn_cool_plain` (no joints) is for the pit capstones.
    Also `floor_border_meander` (floors, the low `cut` wall and bridge bands),
    `floor_emblem_skull`, `floor_emblem_sun` (sunburst plate and bridge medallions),
    `wall_ashlar` (gold band moved lower), `soulfire_flames` (fire-alcove niches) and
    `wall_hooded_panel`: the kit's painted hooded-figure wall module unprojected flat by
    `prep_textures.py` (`HOODED` holds the measured corner lines), used as the mural on
    relief walls (legend `W`). Older textures (`floor_flag`, `floor_cracked`, `floor_moss`,
    `column_wrap_v1`) are kept but unused.
  - Unprojecting painted modules: generated modules are drawn at roughly the game angle
    but not exactly, so they can't be used as tiles directly. Measure the face's corner
    lines on the image, resample it to a flat rectangle (`unproject_relief()`,
    `prep_pit_textures.py`), and use the result as a texture or a runtime-drawn surface.
  - `textures/kit_2026-11-27/` holds the owner's full generated kit (textures, props,
    wall modules, decals, glow masks) with its own README and prompts.
    `textures/kit_2026-11-27_pits/` holds the owner's floor-and-pit pack (pit edges and
    corners, a whole pit, README, prompts); its bridge and floor images didn't come
    through as files and aren't stored.
- **Props are painted, not modelled:** `tools/blender/import_painted_props.py` turns the
  kit's painted prop sprites into the 8 prop sheets (amphorae → `crate`, candles →
  `canisters`, fire urn → `barrel`, chest, soul brazier → `crystals`, candelabra →
  `pylon`, broken statue → `cryotube`, bone nest → `eggs`). It scales each from its
  real-world size, anchors it on its base and builds the glow layer from the kit's glow
  masks. They ship without normal maps. `build_env.py -- props` brings back the
  modelled ones.
- **Sheet edges:** `SheetWriter.save()` runs `bleed_alpha()` on colour sheets. Without it
  the stylizer leaves faint white semi-transparent pixels at silhouettes, and texture
  filtering turns them into light fringes and dotted seams between floor tiles.
- **Output** goes to `assets/sprites/<category>/<name>_c.png` (colour), `_n.png`
  (normal), `_e.png` (emission) and `.json` (frame size, origin = feet/tile centre,
  rows = directions). See `docs/ASSETS.md`.
- **Directions:** row 0 faces screen-right and rows go clockwise; row 4 of 16 faces the
  camera. Characters use 16 dirs. The player torso uses 32 aim dirs in a 4×8 grid; the
  legs sheet uses 16 dirs with 8 run frames + 1 idle.
- **Scripts and render times (4 cores):**
  - `build_player.py`: gunslinger legs, 4 torsos; ~30 min. The model follows the owner's
    design (`docs/concept/gunslinger_design_*.webp`): the long coat's skirt is six panels
    hinged at the belt on the legs layer (front ones kicked by the thighs, the rest
    streaming behind in the run cycle). `-- swings` renders the saber sheets (light 5,
    heavy 6, thrust 2 frames, 16 dirs; poses keyed in `SWING_KEYS`/`THRUST_KEYS`) and
    `-- dash` the full-body dash (`DASH_POSES`), ~45 min for both in two parallel
    processes; `-- death` the full-body death (`DEATH_POSES`), ~15 min; `-- hit` the flinch
    (`HIT_POSES`) and `-- idle` the idle loop (`pose_idle`), ~20 min in two processes;
    `-- idles` the long guns' idle loops (holds in `IDLE_GUNS`), ~45 min in three. The HUD portrait is not rendered any more: it is
    cut from the design art with `tools/ui/portrait_from_art.py ART CX CY SIZE`
    (`-- portrait` still renders one from the model).
  - `build_enemies.py`: hound/witch/legion/skull (move, attack, idle, hit), one sheet per
    animation (`-- hound:idle,hit` renders only those); ~20 min per
    pair. Run two processes in parallel.
  - `build_env.py`: 19 floor kinds (11 floors, then 8 bridge decks), 10 wall kinds (incl.
    freestanding `pillar` and `pillar_broken`, legend `O`/`Q`, and `cut`, a waist-high
    wall) in a 3 m and a 6 m sheet (`-- walls` renders both, `-- tall` only the 6 m one),
    3 low blocks, 8 props, and the 16 pit capstone pieces (`-- pits`); ~3 min.
    Index order is fixed because the layout legend maps to it.
  - `prep_pit_textures.py` (plain python): unprojects the pit pack's painted wall into
    `assets/sprites/env/pit_wall.png` (one clean masonry course, tiling) and
    `pit_flames.png` (the painted flames on transparency, tiling along x).
- **Before full renders:** preview a few frames first (render a contact sheet with
  `render_stylized()` and look at it). That's how every model so far was iterated.
- **After re-rendering:** run `godot --headless --path . --import`. Sprites import
  VRAM-compressed (`compress/mode=2`, set as the project importer default).

## 6. Testing & tooling

```bash
godot --headless --path . --import                                    # refresh imports + class_name cache (needed after adding class_name scripts)
godot --headless --path . res://tools/dev/check_scripts.tscn          # compile-check every script/resource
godot --headless --path . --fixed-fps 60 -- --bot --quit-after=240    # automated playthrough of the temple dungeon, prints a combat log
godot --headless --path . --fixed-fps 60 -- --bot --level=test --quit-after=120   # the same on the original test level
godot --headless --path . --fixed-fps 60 -- --bot --bot-human --bot-nododge --quit-after=120   # harder difficulty probe
godot --path . -- --start=gallery --depth=2 --gfx=low                 # jump to a room / depth / preset while playing
```

- **The hub:** `--level=hub` starts at The Last Obol (section 0).
- **The second shore:** `--level=phlegethon` (rooms for `--start`: `ashfall ossuary
  crossroads gauntlet vault forgegate throne`).
- **Rooms for `--start`:** temple dungeon (default) `temple sanctum altar gallery
  undercroft shades lethe arena`; with `--level=test`: `landing conduit vault hatchery spine reactor`.
  `--level=temple` is still accepted (it is the default).
- **Look test:** `--level=temple` builds a single room composed like the temple mockup
  (`layout_temple.gd`), laid out the mockup's way so the path runs left to right with
  nothing in front of it: the map's left column and top row are the back walls (6 m
  tall: the mural wall up the left to a corner column, then the frieze wall with columns
  around the back of the arena), a band of soul-fire pits with two gold bridges runs down-right
  from the mural wall's base, the open arena spreads right, and the near edges break off
  into the abyss. (On screen +i is down-right and +j down-left, so walls on the map's
  bottom rows or right columns would stand in front of the room.) Add `--start=temple` with
  `--bot`. `--zoom=N` multiplies the camera zoom; at the 30° camera the default zoom
  already matches the mockup's scale. `--look=X,Y` makes a still: the player stands on
  that tile point, no encounters start and the camera has no mouse look-ahead. Use it
  with `--shots` (the first shot is at 2 s) to compare a room against concept art:
  `-- --level=temple --look=5.5,8.5 --shots=/tmp/s --shot-every=5 --quit-after=2.2`.
- **Near walls fade:** a wall with the room behind it and nothing walkable in front
  (`dungeon._cut_near_walls()` marks it in `near_walls`) is a full wall that fades out in
  a wide window around the player (`_fade_occluders`), DreadHunter-style, so rooms are
  enclosed on the camera side too without hiding the fight. Paint guides show them solid.
- **Enclosure:** with `ENCLOSE` in the layout, every empty cell touching walkable floor
  becomes a wall (`_enclose_floor`; pits and drops excepted). Older paintings show abyss
  where those walls stand, so they keep their own art; a painting made from a guide that
  includes them is imported with `walls` (`import_room_paint.py ... NAME walls`) and then
  draws them too. The background beyond the walls is black. `Dungeon.unstick()` pulls an
  actor whose centre ends up inside a wall (hard knockback into a corner) back out.
- **Paintings vs live objects:** props are painted into room paintings, so a breaking prop
  (or an opening chest) patches its painted copy out with floor cloned from beside it
  (`RoomPaint.patch_prop`, `paint_patch.gdshader`; test with `--break-props=S`). Camera-
  side walls in paintings made with walls get a backfill of cloned plain floor
  (`RoomPaint._backfill`), so fading them shows the room, not the painted wall. Kit walls
  no painting covers are tinted toward the paintings' `mean` colour.
- **Character style:** `entity.gdshader` (player and enemies) has a style pass so the
  Blender renders sit in the inked paintings: a thick dark ink outline, inked inner edges,
  flatter cel shading, cool deep shadows and a little more saturation (`style = 0` turns
  it off). It narrows the gap; truly matching needs painted character art (section 2).
- **Feedback VFX:** `PostFX.shockwave(world_pos, radius_px, dur, strength)` bends the
  screen in a ground-flattened ring (full post shader only, i.e. Medium/High presets;
  up to 4 at once). Used by explosions, big deaths, Shock Nova, heavy sword hits, punish
  and execute, the blunderbuss, the charged rail and the dash. Each gun's extra muzzle
  effect is `WeaponData.muzzle_fx` (`sparks`, `blast`, `arc`, `rail`); deaths release
  green souls (`VFX.souls`); guns kick out casings and smoke.
- **Chasms:** void cells enclosed by walkable floor on all four sides become soul-fire
  pits automatically (`pit_fire.gd`), built after the owner's pit pack: a narrow row of
  capstones at floor level, plain masonry dropping 1.4 m, and green fire burning low
  inside so the lip always reads. Three layers:
  - Interior (z −19, just above the floor): far walls in painted masonry (`pit_wall.png`,
    dark under the lip, fire-lit at the foot), green light streaks, a glowing bed and two
    rows of the pack's painted flames (`pit_flames.png`, swayed by
    `pit_flames.gdshader`). All of it is clipped to the pit openings with
    `Geometry2D.intersect_polygons`, so the near rim hides what it should at any pit
    size, and the masonry paints over the floor tiles' own edge inside a pit.
  - Capstones (z −18): `env/pit_coping`, one piece per grid corner chosen by a 4-bit
    mask of which of the four cells around it are pit (see `build_env.py`), so straight
    edges and inner and outer corners all join. Stones facing into the pit drop into it;
    on the near side only their lip shows.
  - Tier-1 green lights that tint the stone around the pit.
  Gaps between rooms are enclosed by walls, so they stay plain abyss. `:` in a layout is
  plain flagstone floor (no random variants).
- **Bridges:** `B` cells in a layout are bridge decks over a pit (gold Greek-key bands
  along both sides, paving down the middle, a sunburst medallion where they meet land, a
  dark stone face over the pit). `Dungeon._orient_bridges()` picks the axis and end
  pieces from the neighbours, and the decks are drawn above the pit layers (z −17) so
  the fire glows under them. The pit side under a deck is "open": no masonry, just glow.
- **Soul-fire lake and geysers (room 6):** a lake is just a big pit: every void cell must
  have walkable (non-wall) floor within 8 cells in all four axis directions, or it isn't a
  pit and becomes a wall or a hole (`PitFire.find_pits`). Isles, rubble islets (`x`) and a
  front balustrade (`|`) close it; a wall on an isle's edge breaks the scan along that
  line. Geysers (`src/dungeon/soul_geyser.gd`, layout `GEYSERS`: `from` a lake cell, `at`
  the bridge cell it burns, `offset` in cycles) share one clock: idle 2.4 s, warn 1.1 s
  (red ring, simmering lake, hiss), erupt 0.7 s (22 to the player, 55 + burn + knockback to
  enemies, once per eruption). Dormant in paint guides. The bot steps out of and waits
  outside warning rings (`SoulGeyser.danger_at`). In an enclosed level, flyers cross only
  the level's own void (pits, lake, drops), never the void outside the walls
  (`Dungeon.walk_blocked`).
- **Black ice and wailing vents (Cocytus):** `World._build_frost()` reads
  `LayoutForge.BLACK_ICE` (inclusive cell rectangles; only floor cells freeze) and
  `FROST_VENTS` (`at` a floor cell, `offset` in cycles so a room's vents take turns), both
  kept out of `MAP` so the paintings own the map. `BlackIce` draws one quad over the ice's
  bounding box with `black_ice.gdshader` (a cell mask, linear-filtered and broken by noise
  into a ragged frosted rim, a dark cold gloss, slow reflection streaks with a little
  camera parallax, hairline cracks, rare glints; never red) at z -13: above the paintings,
  under decals and telegraphs, so red rings stay readable on it. Vents draw their mask on
  the hazards layer and their breath plume at z 1. Placement rules: ice against walls and
  corners (that's where slams happen), never on a doorway's cell; vents off the entry paths
  and next to the ice; neither near the exit portal. Both are left out of paint guides. The
  bot steps out of and waits outside warning rings (`FrostVent.danger_at`, like geysers).
  If the map changes, check the lists still sit on floor (World warns about a vent off the
  floor).
- **Terraces and stairs (floor levels):** the game has one flat ground plane, but at the
  2:1 camera a drop of 1.633 m (one "level") moves a point 128 px down on screen, exactly
  what one cell of depth does. So a floor one level lower is simply laid out one cell
  further down-right (+1 i and +1 j per level), and gameplay stays flat. Between the two
  floors the layout leaves a row of `_` cells per level (void, never a pit), and
  `src/dungeon/terrace.gd` paints the drop's stone face there (green ashlar, gold
  Greek-key band, capstone lip; textures from `tools/rooms/prep_terrace_textures.py`).
  Stairs are walkable `/` cells drawn from their true 3D geometry, so whoever stands on
  one stands on the steps. A stair descending toward +j over `run` cells and `n` levels
  covers rows `j0 .. j0 + run + n` on screen, shifted right by up to `n` cells; mark the
  cells whose centres fall on its visible part `/` (room 4: 4-3-3-3 cells, shifted one
  right every second row) and the rest of the drop rows `_`. The faces and stairs are
  listed in the layout's `TERRACES` (room 4: a two-level drop, a 10-step stair with its
  cut stone side). Rules: a lower floor's walls rise from the lower level, so keep tall
  walls where they can't hide the upper floor (room 4's Undercroft has 3 m walls next to
  the terrace and 6 m ones further down); faces face +j (or +i), toward the camera;
  flying enemies cross drops, walkers use the stairs. Beat spawns can name an `"area"`
  (room 4 puts Hex Witches up on the gallery to shoot down into the hall).
- **Paint guides and room paintings (generated art):** the owner's art comes from an
  image generator (SOL), which takes attached reference images. `--paint-guide` (with
  `--look` and `--shots`) hides the HUD and player and writes each shot's camera next to
  it (`world_to_image`). SOL repaints that frame in the mockup's style,
  `tools/rooms/import_room_paint.py` keys out its black abyss and stores it in
  `assets/rooms/`, and `RoomPaint` (`src/dungeon/room_paint.gd`) lays it back over the
  room: as the floor layer (z −14, over tiles/pits/bridges, under decals and actors),
  and through walls/props via `paint_cutout.gdshader` so they keep y-sorting. Tiles stay
  wherever the painting has no floor. Layouts list paintings in `PAINTS`; `--no-paint`
  turns them off. The painting must match the layout: change the room, repaint it.
  Workflow, prompt and limits: `docs/paint_guides/README.md`.
- **Tall back walls:** walls with nothing walkable within 4 cells behind them
  (`Dungeon._is_back_wall`) use `env/wall_blocks_tall` (6 m, `build_env.py -- tall`):
  the 3 m features plus a ledge, a gold Greek-key band and ashlar above, so rooms are
  enclosed by towering walls like the mockup's. Interior walls stay 3 m and near walls
  are cut low, so walls never hide the fight.
- **Other dev flags:** `--shots=DIR --shot-every=S` (screenshots), `--inv-shot`
  (inventory test), `--dmg-mult=N` (forced deaths), `--die-at=S` (the player dies at S s), `--hit-at=S` (a hit at S s, then every 1.5 s), `--enemy-pose=S` (with `--look`: the four regular enemies held still, hit at S s, staggered at S+1.5), `--bench=S` (avg FPS),
  `--g-<setting>=v` (per-setting overrides).
- **Headless cloud containers:** run rendered screenshots with
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --fixed-fps 30 --audio-driver Dummy -- --bot --start=hatchery --shots=/tmp/s --shot-every=2 --quit-after=8`.
  The software renderer gives about 2–5 FPS, so numbers are only relative. **Always look
  at screenshots after visual changes;** many readability bugs were only visible there.
- **Normal-map sanity check:** `tools/dev/light_test.gd`.

## 7. Gotchas & conventions

- **GDScript type inference:** `:=` fails when the value comes through an untyped
  reference (e.g. `var x := some_untyped.method()`). Use explicit types
  (`var x: float = ...`). `Game.*` refs are typed so they're safe.
- **Class cache:** new `class_name` scripts aren't visible until
  `godot --headless --import` refreshes the cache.
- **Exports:** sprite JSON is read via `FileAccess`. Exports must include `*.json` as a
  non-resource filter.
- **`docs/` is ignored by Godot** via `.gdignore`. Keep concept art and screenshots there.
- **Godot rewrites `project.godot`** when the editor opens it. Pulls can then fail with
  "local changes". The fix is `git stash`, then `git pull`, then `git stash drop`.
- **Don't break the light model:**
  - Sprites are pre-shaded, so `CanvasModulate` ambient stays near-neutral (0.9–1.0).
  - Lights add highlights only.
  - Explosion and ring VFX must stay modest (the 2026-11-28 feel pass made flashes,
    tracers and kills deliberately big but short-lived: keep new effects brief, so the fight
    stays readable). HDR bloom turns big additive sprites into
    screen-filling blobs.
- **Readability rules learned the hard way:**
  - Decorative floor art must never look like telegraphs (red rings) or pickups
    (glowing dots).
  - Spawns are green; attack warnings are red.
  - Keep floors calm.
- **Performance rules:**
  - No per-frame heavy GDScript drawing; use throttled canvas items like the minimap.
  - Don't push shader params every frame unless they changed.
  - New static lights need a tier (0 key / 1 accent / 2 fill).
  - New screen-reading shaders cost a full-frame copy.
- **Git:**
  - Commit `.import` files for assets.
  - Never commit `.godot/`.
  - Generated art and audio are committed so the project runs without Blender.

## 8. Owner preferences

- **Style:** wants **Hades-style visuals with DreadHunter-like gameplay**, and is happy
  with the current direction ("looks pretty dope so far").
- **Art ownership:** will eventually supply their own art for environment, enemies and
  character, so keep the pipeline swappable.
- **Hardware:** reported lag on their machine once, which is why the performance presets
  and auto-quality exist. Keep perf in mind and ask for their F3 overlay numbers if
  "laggy" comes up.
