# DG's bodies, part B: the wrecks, the drowned and the hidden

Eight kinds, `game/world/pois/bodies/dg/<kind>.gd`, rows in `data/surfacing/bodies/dg.json`, strokes in `dg_draw_b.gd`, own suite `tests/test_dg_bodies_b.gd`. Pictures: `bodies_b_1.jpg`, `bodies_b_2.jpg` (three seeds and the view from 80 m), `bodies_b_3.jpg` (what befell them, night, close by): a software raycast of the voxels; `bodies_b_seeds.jpg`: eight seeds of each kind by Y's `body_studio.gd` on llvmpipe. **All NOT GPU-verified.** No body has been set down in a living country yet.

**Done: all eight**, shipwreck, drowned_village, bandit_camp, frozen_ship, stilt_village_ruin, sand_swallowed_caravan, smugglers_cove, wreckers_light. What each lacks stands under "Not proved".

| kind | what it is | by the seed | what is seen of deeds and states |
|---|---|---|---|
| shipwreck | a trader with her back broken; one walks into the hold through the break, and up a gangplank to the deck | three ways of lying, where she broke, which way she looks, masts, planks gone | searched, read (name board), looked out; the drowned buried in a row; burnt; salvagers' camp; ribs. `dig`: bare sand by a set-up spar |
| drowned_village | roofs in the water, a leaning bell tower one climbs by three flights, a dry loft, church walls, a boat on a roof | tower's side, place, lean, height and crown (cap, breast of stone, saddle); a church, its ruin or none; loft and roofs | bell and chest gone, the bell's rope left; lamps along the boards; burnt; an eel fisher in the loft. The bell sways |
| bandit_camp | shelters round a fire under a crag, a worn path to the look-out, a hollow for the takings | the crag and a tooth beside it, the path's side, stakes or stolen carts or logs in front, three look-outs, shelters | raided (tents down, chest open, the dead), paid (coin on the board), scouted; cold; burnt over. The black rag moves |
| frozen_ship | a longship in the ice, the crew at their oars, a slab with hacked steps | length, heel, which way, how many row, mast and sail | chest and shields gone; faces covered and a light for each; runes cleared; burnt. `dig`: a shaft somebody left |
| stilt_village_ruin | a hall whose hearth hangs over open water, huts of which one has knelt into the marsh, a watch with its own stair | which plots were built on, hall, watch, how many boards are gone | the pot gone, jars smashed; lamps; the post wiped clean; a fisher in the hall |
| sand_swallowed_caravan | wagons between two horned dunes, one on end with its pole up | three ways to be lost (scattered, in file, in a ring), the dunes, `bury` 0 to 1 | the older builder's three chests, fewer the deeper it lies (`BacklogPoisBuilder.CARAVAN_CHESTS`); searched; the dead under a cairn. `dig`: smooth sand by a lance's stump |
| smugglers_cove | a cleft in a crag by the water, inside it a landing, goods, a table, a barred door | crag, crest, a stack beside it, what stands on top | raided (door open, goods gone, lamps dark), paid, scouted, burnt. `mouth`: the door of the tunnel to an inn's cellar. `dig`: two paces from an oar |
| wreckers_light | a ship's mast with a lantern, a hut that was a ship's poop, the figureheads of the wrecks in a row | mast, rock, three huts, three to seven figureheads in a row, as an avenue or on the rock | raided: the lantern lies burst; paid; scouted; the drowned buried. The lantern sways |

The measure of blood is the player's: off (things only), low (bones, shrouds), full. The village, the stilts and the cove show none.

**Dress.** What one sees and does not touch (rigging, rags, reeds, litter) is drawn on a second canvas and set down as a still part without walls (`D.dress`): walls stay plain for the feet. What holds by nothing is taken away at the end (`D.settle`).

**The spade.** Four of them (shipwreck, frozen_ship, sand_swallowed_caravan, smugglers_cove) have a `dig`: 0.9 m of bare, level ground, asked by the own suite (BB7); what the player's strokes bring up there is `earth_ways_places.gd` with `data/ai/earth_ways.json` `places` (BODIES_A.md, WAYS.md).

## Proved, headless on Linux
- `test_place_bodies.gd`: the eight kinds 94 of 94, all seventeen of the lane (`lane=dg`) 193 of 193, PB13 (twenty seeds) among them; the hero's walk `test_place_bodies_walk.gd` for the eight 66 of 66; own suite 0 failed.
- The spade: `test_dg_ways_places.gd` 26 of 26. `test_dg_ways_places_e2e.gd` with the caravan as its one honest place (a private copy, one line changed) 17 of 17: a place of the walked valley (the windmill's) wore the caravan, 24 blows by key at its `dig` gave a camel bell and 22 coppers, once. The other three `dig`s were not dug there, only asked for bare ground.
- Lints: raw_rng, public, op, copy_write clean; theme: none of these files. datalint calls `kit.trinket` in `earth_ways.json` unknown (the spade lane's rows, not these bodies).
- The own suite asks what the contract's does not: each kind on two to four lands of its own, seeds 5, 8 and 23, in every state: all hooks reached on foot, nowhere he is held; nothing hangs, where water stands down to its bed; the contract's limits of triangles and time there too; each deed, state and measure of blood is seen. Planted faults for each.

## Not proved
- No frame from a card, no body in a real country (`test_place_bodies_stand.gd` was not run), no save and load of one. No fire on them is drawn as a flame (the contract's own gap). The `mouth` of the cove leads nowhere until DB hangs a tunnel on it.
- How deep the caravan lies follows wear and state; the 90-day wandering of the dunes needs the day in `spec`.

## Ground (worldgen's `place_ground.json`, `claude/prod-worldgen-places` c63762ad2)
Five kinds stand in or by water and are `lay: open`, so that the contract's bank of earth does not fill the water; what stands at the floor goes down to the bed by itself. Each script's `WATER` says what it reckons with: dry from `edge` on (its own +Z), the bed `bed` m down, the water's face at `level`.

| kind | `half` there | needed | `faces` | water in its own axes |
|---|---|---|---|---|
| shipwreck | 7, 11 | 15, 12.5 | land | from z = -1.5 back, 1.2 deep |
| frozen_ship | 7, 11 | 14, 11.5 | land | ice may lie behind it; level where it stands |
| drowned_village | 14, 12 | 15, 15.5 | land | from z = 9.7 back, 1.25 deep |
| stilt_village_ruin | 12, 10 | 14.5, 14.5 | land | from z = 8.4 back, 0.7 deep |
| smugglers_cove | 7, 6 | 12, 13 | land | from z = -4.6 back, 1.2 deep |
| wreckers_light | 4, 4 | 11, 11 | land | from z = -6.6 back, 1.6 deep |
| bandit_camp | 9, 8 | 14, 14.5 | - | - |
| sand_swallowed_caravan | 12, 8 | 14, 12 | - | - |

For Y: `_bank` raises earth in standing water round a `level` body (a ship became an island, 80 000 triangles more). It could stop where the land lies under `spec.water`; then these five could be `level` again.

## Owed by the PC
Frames of each kind by day and by dusk at 5 m and 80 m on its own land; the lantern, the bell, the flag and the sail in motion; smoke over the lived-in ones.
