# DG build: houses raised by hand

Branch `claude/cloud-dg-build`. Code: `game/scenes/valley/dg/valley_works.gd` (ValleyWorks), `valley_works_save.gd`, `game/world/works/`
(`works_rules.gd` the grid and the houses, `works_craft.gd` the look and the solid boxes, `works_door.gd`). Numbers and words:
`data/progression/works.json`. The interface is the one in `CONTRACT.md`.

## What a player does
1. Buys **a mallet and a saw** of the smith (the forge's card, 26 copper). They are a thing in the pack (`kit.joiners_tools`): sold or left in a
   chest, they build nothing. Without them the build key says who sells them.
2. Presses **]** (pad: LB + right stick press; action `build_mode`, rebindable). A card offers wall bay, wall bay with windows, stone wall bay, door, roof
   span, hearth, bed, fence and field wall, each with its goods. When the valley has a `ValleyEarth` the card also offers its simple block of earth, wood or stone
   (`set_block`).
3. Sees the piece as a **ghost** where he looks, up to 8 m off. Green: it may stand. Red, with a cross over it and a line "Not here: ...": it may not, and why.
4. **Attack or interact** sets it, **stance** turns it, **swap weapon** takes the next piece, **shove** takes down the piece of his he looks at for half its
   goods (more with the builder's skill), **]** or **pause** puts the tools away. The weapon is stowed meanwhile.
5. Closes a floor with walls, sets a door and a roof: it is a **house** (told, and written in the journal). The door opens and shuts; the hearth warms, dries and
   cooks; the bed is slept in by night, and only in a whole house (`rest_at_home`, as every bed).

A piece is 2 m: two of the towns' 1 m bays. The first one stands on the ground's quarter metres; every later one within 5 m falls on its grid and level. Walls
have a sill of three voxels and a footing down to the lowest ground (1.5 m at most); a door gets a step where the ground lies one cell lower. A
frame runs 16 m at most; a player may have 400 pieces. The walls, gables, roofs, fire, bed and door leaf are drawn by `CottageBuilder`,
`CottageInterior`, `BedroomKit` and `DoorBuilder` in the materials `CottageGrammar` gives a cottage of the land.

## What is refused, and on what knowledge
Roads (`road_edge_at`), water, graves (the barrow, any site whose kind is in `grave_kinds`, the wayside's graves and cairns), yards and lots (the site plan's
clearances, the country's sites and pads), the land agent's plots (for sale, another's, one's own under the builders' pegs), what another slot built (1 m), the residents' places,
the landmarks, the fighting grounds and the watch's rounds (`ValleyGroundedProps`' own list), a person, the player himself, anything solid, ground too high or falling away, a roof with
no wall within two squares, short goods.

## What is proved
| Suite | Result | What |
|---|---|---|
| `game/world/works/tests/test_works_unit.gd` | 35 of 35 | the house by its shape (one piece short is none), the grid, what the roof leans on, the save's bytes, the walls, roof, doorway, footing, hearth, bed and fence as voxels and as solid boxes |
| `game/scenes/valley/dg/tests/test_dg_works_e2e.gd` | 37 of 37 | New Journey, the tool, card, key, mouse and pad; the refusals; the ghost in both views; a 4 x 4 m house set; the door walked through, the wall not; fire, meal, bed; taking down; the earth's guard and block against a stand-in; save, title, Continue. Main thread: asking for a look 0.3 to 2 ms, taking it under 0.1 ms, one look at the land 0.15 ms; the drawing itself (about 0.3 s) on a worker |
| `game/ai/tests/test_hand_bars.gd` | 11 of 11 | the register of what is in the way, without a world: the grid against the squares, doors, fences, a wall across a walk, two valleys |
| `game/scenes/valley/dg/tests/test_dg_alive_walls_e2e.gd` | 18 of 18 | residents, footmen, a wolf's way, deer, a hen and the horse against a house, a wall set and taken down in their way, a pit; the save. A piece costs the register 0.6 ms at most, the first way through 25 houses 9 ms, later ones 6 |
| `game/scenes/valley/dg/tests/test_dg_alive_fire_e2e.gd` | 14 of 14 | torch, burning piece by piece, stone standing, the neighbours' houses untouched, water fetched, mending, his own spell, the save. Main thread: 1 ms a step at most, 2 when a piece goes, 2.6 once when the cold house is let go |
| Suites round it, after the wiring | green | `test_n_home_unit` 22, `test_n_home_e2e` 60, `test_w_craft_live` 39, `test_release_readiness` 24, `test_pad_layout_routes` 40, `test_controls_remap_page` 57, `test_hud_layout` 124, `test_key_as_told` 9, `test_valley_extended_wiring_save` 20, `test_core_init_counts` 4, `test_m6_integrated` 19,896; `test_launcher` and `test_input_and_prefs_wiring` (exit code 0) |

Two of them failed at first by this lane's doing and were mended: the controls help had one row too many (building now shares the row of passing the time), and the remap test
used LB + R3 as a free chord, which is `build_mode`'s now (the test uses LB + RB).

**Not run:** `test_grand_full_game_e2e` (its count of actions was raised by hand), the exported-EXE smoke, `data_tools_ci.sh` and `overhaul_checks_ci.sh` as a whole.

Each check is asked twice: as it is, and with a fault planted that it must catch.

## Walls are walls for all
`game/ai/hand_bars.gd` (HandBars) is the one register of what hands have put in the way: every piece but the roof (`ValleyWorks._bar`, from the same boxes the
player bumps into) and the lips of whatever is dug or heaped up (`ValleyEarth._tell_walkers`, a step of 0.75 m or more). Whoever walks without physics asks it in one of
three places, none of them a creature's own: `TownNav.find_path`, `PathWalk` (every planned walk: residents, the other towns' people, arrivals, settlers) and `WalkRound`
(foes, bands, companions, wolves, stags). The herds and the yard animals have a line each. The horse goes by the solid bodies and by the ground, as before.
- A wall stops everybody. A man goes in at a door: it opens before him and shuts after. A beast needs it open. A fence stops beasts; a man climbs it when there is no other way.
- A pit is walked round. Whoever is in one climbs out of it, on the ground all the while.
- When a piece is set or taken down, or ground is dug, every walk that crosses it is asked again, not all in one frame.
- Ways are found by the engine's grid search on quarter-metre squares, over one cluster of pieces at a time.

## Fire
A house a player raised is a `ValleyMatterSite` like a cottage of the town: the same voxels the works draw, on a strip of its own ground (`game/world/works/works_matter.gd`,
built on a worker), stepped by `ValleySpellCaster`. `ValleyWorksFire` finds the frame near a spell or a torch, and while it burns looks at one piece a step.
- A timber piece with less than two fifths of its wood left is gone: from the records, from the walkers' way, from the save. A roof with nothing to lean on comes down with it.
  Pieces of stone and the hearth stand. He mends the house by building the pieces again; nobody builds into a burning one.
- Twelve seconds after the last flame the site goes and the works draw what is left, unscorched.
- The town's residents near by, and the settlers of the place, fetch water and throw it, by the same `FireResponse` as in town. Children run.
- The site holds his frame and the ground under it and nothing else, so no town house and none of lane N's can be touched by it. His own house burnt by his own hand is no crime.

## What is not proved
- **No picture from the game.** No GPU here. The pieces were looked at only as raw voxels outside the engine. The ghost's look (colours, cross), the fire's light and the door leaf's
  mesh have never been seen in the game.
- The frame time on a real renderer: measured is the main thread's part on this machine without one.
- Carts keep to the roads, where nothing may be built; a road dug through by a way of its own (a ditch) does not turn them.
- A man walled in on all sides with no door stands and waits until a wall comes down. No path tells him so in words.
- How it looks when somebody climbs a fence or a pit's side: he is slowed there, with no climbing motion of his own.
- Building outside Belorgard's own page (the country) goes by the same rules, but no suite builds there.
- No siege breaks a player's house, and no smoke rises from its stack.
- A fire still burning when the journey is saved is out after Continue; what had burnt by then stays burnt. A fence burns only as a site of its own, and never takes from the house.
- Nobody has seen it burn: no frame here. The hand-over from the works' mesh to the matter's (and back) is the thing to look at.
- A fire the Chronicle tells of in the place (`EK_FIRE_STARTED`) is still only told.
- The simple block (`ValleyEarth.set_block`) and the guard against digging under walls (`add_guard`) are wired by name; they were run against a stand-in with
  the contract's calls; the earth lane's own node is not on this branch.
- A second player's pieces were tried as records of slot 1, not with a second player.
- In the e2e the coin and half the stone are given by code, the player is set down where he would walk to, and the view is turned by writing the camera's angles.

## Found by the way (not mine, not changed)
- `ValleyLand._give(slot, good, -1)` returns at once for a negative amount, so what it should take is not taken: eating one's own grain, fish or meat and feeding the animals from
  one's grain cost nothing. The hearth takes its own measure and stays right when that is mended.

## The PC must look at
1. A house at noon and at night, from outside and in: frames, corners, eaves, windows, the ridge; the hearth's fire and light; whether the sill hides grass and flowers inside.
2. The ghost on grass, on stone and at dusk: is the refused one plain without its colour? Is the line on the HUD too long at the largest text size?
3. The third-person camera inside a 4 x 4 m house, and the door swinging against the player.
4. The first piece's hitch, if any: the materials' first use and the mesh's upload.
