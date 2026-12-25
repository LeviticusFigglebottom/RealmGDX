# WALKABILITY — can the player get around what we build?

`game/tools/walkability.gd` checks content against docs/SCALE.md with the player's capsule:
- 26 voxels tall;
- radius 4.5;
- step-up 4.

It runs headless and does not render anything.

```
godot --headless --path game --script res://tools/walkability.gd -- [reference] [cottages] [region] [dungeon] [n=24] [seed=2000] [only=a,b] [routes=60] [notes] [v1] [v2] [out=<dir>] [oldrule]
```

With no arguments it runs everything. `seed=`/`only=` pick the houses (an `only=` that matches no house fails the run: "no house was run"); `routes=` samples more forest routes (the first 60 are still reported alone); `notes` prints each house's furnishing log. `out=` writes `walkability.json` with per-house details: missing pieces, unreached use points and blocked trail points. The exit code is the number of v2 violations: cottage violations, plus the v2 region's trunk pairs under the capsule and its blocked trail points. Reference and v1 content is reported but never fails the run. `oldrule` runs the region with proto 0.2's looser route rule, for comparison.

## Method

**Solid:** a voxel is collision-solid when its palette entry does not sway. Leaves, bushes, flowers and grass are walk-through, as in the game's collision.

**Standing position (x, y, z):**
- There is a floor top at y (y-1 solid, y air) in the column or within 2.5 voxels of it. The capsule's rounded foot rests on a step's edge.
- The column itself is clear for [y, y+26).
- No column within the radius has anything solid in [y+4, y+26). Anything lower is stepped onto.

**Flood:** neighbouring stands connect when the rise is ≤ 4 or the drop is ≤ 26. Each house is built alone on a dirt pad, and the flood starts in the street 24 in front of the door.

**Cottage checks:**

| id | check |
|---|---|
| V1 / V2 | door clear height ≥ 32 / width ≥ 12 |
| D3 | front steps street → threshold on the door's centre column: every rise ≤ 4, every tread ≥ 4 deep |
| V3 | every room (hall, wing, outshot) is reached through the door |
| V4 | the upper storey is reached by its stairs |
| V6 | standing area per room ≥ max(0.75 m², 15 % of its floor); an outshot store ≥ 0.5 m² |
| V7 | headroom ≥ 32 over every reached stair tread |
| V8 | every furniture use point (`anchors.uses`: bed sides, seats, hearth, chest fronts, doorways, stair foot) is within 8 of a reached stand |
| V10 | ground windows' heads at or above the eye (22) |
| V11 | furnished (≥ 6 pieces) |
| V12 | a bed for every member of the household as generated, and a table. A double, a bunk or a box bed sleeps two; a single bed or a straw pallet one. A plan whose rooms cannot take another bed bounds its household (`household bounded: n of m`, listed under `WALK_BOUNDED`), and that **fails** (since 2026-12-11). 0.2 reported it and then compared the beds with the lowered number, so a bounded house passed V12 by construction (2024 slept 1 of 3, 2055 1 of 2) |
| V13 | no piece overhangs its reserved footprint (a bed cover's drape, a chest lock, a towel, a chair pushed out): a column outside the footprint that stops being walkable when the piece is drawn is logged as `overhang` and fails |
| H1 (stair foot) | every reached ground stand within 12 of a stair foot keeps 26 + 4 clear over its whole disc, so the step-up can lift the body onto the first tread (a geometric rule; see the note on 2010 below: no controller failure is tied to it) |

**Region checks:**
- trunk components at 0.6 m and the clear gaps between them (pairs under the capsule's 9; a v2 pair under 9 fails). A structure's bark counts too: the lumber camp's log pile is a "trunk" here;
- 60 random open-forest pairs (or `routes=N`) 60–160 apart, passable within 1.6× the straight distance (A* over capsule centres, 8-connected without corner cutting). Each failed route is re-run with every tree voxel removed, to tell trees from terrain. A tree-blocked route is blamed: the trunks near its blocked points and the first solid voxel group (and its height) in its way;
- every point of every v2 trail is a feasible capsule centre (a blocked point fails);
- the share of open forest columns with leaves below head height.

**The route rule** (`game/tools/walk_rule.gd`, the same file as `spikes/rig/tools/walk_rule.gd`) since 2026-12-11:
- The capsule rests on its rounded bottom. Over a cell it settles at the highest (column top − (4.5 − √(4.5² − d²))) of the columns its disc covers, d = the distance from the cell centre to the column. The feet follow this rest height.
- A centre is feasible when no column in its disc (every column the radius reaches) has anything solid in the body band, and the body rests at most 8 above its own column.
- A step to a neighbour changes the rest height by ≤ 4.5. Uphill, over the next k cells in that direction the rest height may rise at most 4.5 + 1.1 × (k − 1) × the cell length (k ≤ 6): a step-up, then going.
- The constants are calibrated against the release controller by `spikes/rig/tests/test_slopes.gd`: 17 ramp profiles, along the grid and on the diagonal, walked and sprinted up and down. The rule may be stricter than the controller, never looser.
- **0.2's rule was looser than its own documented method (verifier F1).** A centre was refused only if a column within its radius stood more than 25 higher. Neighbouring centres connected on a ground step ≤ 4 with no going rule. A scarp rising 4 voxels per voxel therefore counted as a ramp. The verifier's release-controller run stuck at (671, 95) and (528, 98) on routes that rule called passable. `test_routes oldrule` walks the old rule's routes with the controller (seed 77, rerun 2026-12-11): of 60 sampled, the old rule calls 59 passable; 54 walked, 4 got stuck at the plateau scarp (z 95–97), and 1 starts on a centre with no room for the capsule (exit 5).

**Route gate with the release controller:** `spikes/rig/tests/test_routes.gd` builds the release scene, samples routes exactly as the harness does (seed 77), and walks every path the rule passes with the release PlayerController, waypoint by waypoint, without jumping. A route the rule passes that the controller does not walk fails. It also fails if the two copies of `walk_rule.gd` differ.

```
godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_routes.gd -- [routes=60] [seed=77] [modes=walk,sprint] [oldrule]
godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_slopes.gd -- [modes=walk,sprint] [oldrule]
```

**Dungeon:** door anchors against D1. The reference stairs' risers are recorded.

**Physics walk-through (the release controller, not the flood):** `spikes/rig/tests/test_houses.gd` builds each v2 house into a RigWorld with the release PlayerController (capsule, step-up and mantle code) and drives it with input:
- street → door → 10 inside, walking only (no mantles);
- the stair up and down at lateral offsets 0, ±2, ±3, ±4 from the centre line (a quarter-turn's landing takes half the offset), **in every movement mode: walking, sprinting, crouching and walking backwards** (`modes=`; default all four). A walker blocked on an off-centre line for 20 frames steers back to the centre line (counted as `steered_in`); any steer-in fails the run. **A mantle (an air step) on the climb or the descent also fails** (verifier F3: 0.2 gated mantles on the door leg only);
- each climb starts standing still on its offset line at the foot. 0.2 walked there and climbed from wherever the momentum left it: sprinting, up to 4.9 off-centre;
- the centre line is the flight's middle. 0.2 added half a voxel to the anchors, so its "+4" walked 4.5 off-centre (1 voxel into the screen: the 13 `mantles: 1` at +4) and its "−4" only 3.5;
- a point counts as reached only when the walker stands there: a sprinter flies off the noses for a few treads coming down. A descent ends once the walker stands on the ground floor within 8 of the foot (momentum can carry it past onto furniture);
- the run fails if no house was tested (an `only=` that matches nothing used to PASS on zero houses);
- a villager standing in the doorway makes way for a player walking in.

The flights are 16 wide and the capsule 9, so a body has ±3.5 of side play. A walker held on ±4 rubs the screen and slides along it.

```
godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_houses.gd -- [n=24] [seed=2000] [only=a,b] [kit=town|overworld] [modes=walk,sprint,crouch,back]
```

## Results (2026-12-10, prototype 0.2; 64 generated cottages, seeds 2000–2063)

| | before (v1 / reference) | 0.1 (HEAD before 0.2, same 64 seeds) | 0.2 (v2) |
|---|---|---|---|
| Reference cottage | V1 door 12×26, D3 steps 2 deep, V3 door closed, V10 window head 17 < 22, V11 hollow | unchanged (golden-exact) | unchanged (golden-exact) |
| Cottages with violations | **24 / 24** (of 24) | **19 / 64** | **0 / 64** |
| V4 upper storey unreachable | 18 (no stairs) | 6 (the stair foot behind the gable wall, in the outshot) | 0 (49 stairs, all 16 wide, risers exactly 4.00) |
| V8 use point unreachable | n/a | 6 (bed drapes over the reserved footprint) | 0 |
| V11 unfurnished | 24 | 1 | 0 |
| V12 beds / table short | n/a | 8 / 7 | 0 / 0. 0.2 still bounded 2 households (2024 slept 1 of 3, 2055 1 of 2) and passed them by construction. Since 2026-12-11 a bounded household fails, and none is bounded (see below) |
| V13 overhangs (new gate) | n/a | (not checked; when it was added it fired in most houses, on the washstand's towel: see the note below) | 0 |
| H1 at a stair foot (new gate) | n/a | (not checked; 2010: 48 stands under 30) | 0 |
| V1/V2/D3/V3/V7/V10 | see 0.1 | 0 | 0 |
| Region trunks / pairs under 9 | 480 / 184 | 250 / 2 | 233 / 2 (both against the lumber camp's log pile); 2026-12-11: **229 / 0** |
| Sampled forest routes passable (0.2's loose rule) | 31 / 60 | 58 / 60; 292 / 300 | 60 / 60; 299 / 300. **These counted routes the controller cannot walk** (verifier F1; see "The route rule") |
| Sampled forest routes passable (walk_rule, 2026-12-11) | 18 / 60; 121 / 300 | | **55 / 60; 265 / 300**. Every one of the 35 failures also fails with every tree removed, so all are terrain (the plateau scarp, banks). All 265 were walked by the release controller (`test_routes routes=300`) |
| Trail points walkable | (no trails) | 479 / 479 | 479 / 479 |
| Leaves below head height | 58 % of open forest | 2 % | 1 % (1844 of 210,743 columns) |
| Dungeon doors | 17 / 18 meet D1; cellar 14×30 under | reference | reference |
| Dungeon stairs | inn and gallery risers 6 (> 4) | reference | reference |

**The forest's last 2 of 60 were trees, not the scarp.** proto2's note blamed the plateau scarp. The blame report (trunks and first solid group on each blocked route) showed three causes: trunks standing within a body of a terrain wall, which closed the only way round it; solid red berry caps on bushes (`capred`, the one solid voxel in a walk-through bush); and mushrooms perched on top of ferns. All three are fixed (SCALE.md T1).

**But under the stricter rule the scarp is back (2026-12-11).** 0.2's 60 / 60 used a rule that walked up scarps the controller cannot climb. Under walk_rule, 5 of the first 60 routes and 35 of 300 fail. Every one of them also fails with all trees removed. The terrain is the limit now, not the trees: the plateau scarp and the stream banks have no ramp on those lines. Making them climbable is terrain work, not done here.

**The trunk pairs under the capsule were a log pile (2026-12-11).** The 2 pairs 0.2 reported, (385, 188)/(374, 187) at 1.6 and (385, 188)/(392, 201) at 7.0, were an oak and a birch standing by the lumber camp's log pile. The pile is a bark mass 22 × 16 at +11. `RegionStructures` now records each structure's footprint (`solid_boxes`). A v2 trunk or deadfall keeps PASS (11) clear of anything solid in a body's band there, as it does of another trunk, so the region has 0 pairs under 9 (4 trees became thickets). A v2 pair under 9 now fails the run. The verifier's other blocked "gap", 11.9 at (663, 3)/(650, 15), is not a T1 pair: its walk-through line runs into the region's edge wall at z 0.

Physics walk-through with the release controller (`test_houses.gd`, 2026-12-11: four movement modes, mantles on a flight fail):
- town kit, seeds 2000–2023: doors 24/24 walked in without jumping; 18 stairs, **504/504 up and 504/504 down** (0, ±2, ±3, ±4 × walk, sprint, crouch, backwards), **0 steer-ins, 0 mantles**; a villager in the doorway made way 24/24;
- overworld kit, the village's own house (70) and candidates 49, 53: 3/3 doors, 84/84 stairs each way, 0 steer-ins, 0 mantles, 3/3 villagers;
- with 0.2's test the same houses failed in sprint (the verifier's F2: 8 failed runs, 20 steer-ins) and logged 32 mantles (F3). Three of the causes were the test's own:
  - its centre line was half a voxel off the flight's middle, so "+4" pressed 1 voxel into the screen;
  - a sprinted approach started the climb up to 4.9 off-centre;
  - a sprinter flying over the foot point coming down counted as having arrived, and was then judged in the air;
- one cause was the controller's: falling back off the foot walking backwards against a wall behind it, the step-up treated that wall as a ledge and hopped 3 voxels (a "mantle"). `_step_up` now climbs only a wall in the way (`spikes/rig/actors/rig_actor.gd`). With the corrected test and 0.2's controller, 2005 backwards +4 fails with 1 mantle; with the fix it passes; the fix is ported to the game's controller (`game/actors/player/rig_actor.gd`, 2026-12-11), gated by `game/actors/player/tests/test_house_back.gd`: a body backing off a step onto a wall behind it mantled 4 of 4 times with the old `_step_up` and 0 of 4 with the port; house 2005 backwards at 0, ±2, ±3, ±4 walks 7/7 up and down with 0 mantles, and 24 houses (seeds 2000–2023) 504/504 in all four modes;
- with the modes and the mantle gate added but none of the corrections, the town run fails with 58 (20 steer-ins, 32 mantles, 6 failed runs); everything corrected, it passes;
- outside ±4 a body is pressed into the screen: the verifier's house 70 at +5 and +6 still stall walking. That is past the 16-wide flight's ±3.5 of play, not a claim made here;
- `only=` matching no house now FAILs ("no house was tested"); it used to PASS on zero houses.

**2010's shelf: the gate stands, the story did not reproduce (verifier F4).** 0.2 said a wall shelf at +27 over 2010's stair foot stopped the release controller at −3 and −4. The verifier rebuilt the +27 shelf. The H1 stair-foot gate fails on it (53 stands under 30, not the 48 given), but `test_houses only=2010` passes 7/7. That 0.2 failure had another cause, possibly the half-voxel centre line above. The shelf stays at +32 and H1 stays as a geometric rule; no controller failure is shown to depend on it.

**V13's justification (verifier F8).** The 0.2 table blamed "chest locks, towels". Reverting only the chest's reserve to 14 × 9 gives 0 V13 in 12 houses. Reverting the washstand to 10 × 7 as well fires V13 in 12 of 16 houses, all on the towel. The towel was the overhang; the chest's 14 × 10 reserve is harmless but not shown to be needed.

**Households (V12, verifier F6).** A bounded household now fails V12, compared with the household as generated. Two fixes leave none bounded in 2000–2063:
- A bed is served from either side where its foot point lies past the room's far wall. In 2024's and 2055's 31-wide wing a 30-long bed left its foot point outside the room, so no bed could go there. Such spots are tried after all others, with no draw from the furnishing rng, so other houses furnish as before.
- A 5 × 3 bay house under a loft houses at most 2 (it was 3). The quarter-turn stair takes a third of the loft, which then holds one bed with its way to it; the second sleeper goes below.
- Now 2024 (a wealthy fisher, 2 people) and 2055 (a wealthy cooper, 2 people) each have a single bed in the loft and a straw pallet in the wing.
- The V12 gate fails before these fixes (2024 "1 of 3", 2055 "1 of 2") and passes after: 0 of 64 houses with violations, 0 bounded.

Release fall sweep (`test_fall.gd minutes=3`, and the exported build `--test-sweep minutes=3 seed=777`): new phase 0 sprints and jumps from the spawn in 8 directions before the background collision is done: 0 frames held, 0 off the floor, 0 falls; coverage 0 of 33,792 columns missing, 0 falls in every phase. With `slowbuild` (400 ms per chunk) the fence turned the player back on 61 frames, 0 held, 0 falls. `legacy` still FAILs as intended.

0.2 (2026-12-10): `test_fall minutes=3` PASS (0 of 33,792 columns without collision; grid 233 spots, edges 16, drops 56, random 3 min with 140 jumps: 0 falls); `legacy` FAIL (28,755 falls) as intended. The exported prototype 0.2 (`REALM_Prototype.exe`, the rig village) `--test-sweep minutes=3`: seed 777 PASS, 0 falls (150 jumps, 322 step-ups, 115 mantles); seed 4242 PASS, 0 falls (140 jumps, 366 step-ups, 118 mantles); 0 held frames, 0 safety-net respawns in both.

2026-12-11 (walk fix pass, with the `_step_up` change and the v2 region's structure clearance):
- `test_fall minutes=3`: PASS, 0 of 33,792 columns without collision; grid 233, edges 16, drops 56; random 3 min, 140 jumps; 0 falls.
- `legacy`: FAIL as intended (28,704 falls).
- A fresh debug export (main scene `rig_village.tscn`), `--test-sweep minutes=3`:
  - seed 31337: PASS, 0 falls (126 jumps, 484 step-ups, 130 mantles);
  - seed 777: PASS, 0 falls (150 jumps, 301 step-ups, 114 mantles);
  - 0 held frames and 0 safety-net respawns in both.
- `test_rig`: 121 checks, 0 failed. `test_village`: 0 failed. Goldens (`--reuse`): PASS, 0 failed.

## Fixes that made the difference (for whoever touches the generators next)

- **Open doors.** The reference door is drawn closed (a full-height leaf in the opening). v2 draws the leaf open against the hinge wall and keeps its swing clear.
- **Glazing in the wall plane.** The reference sets glass one voxel inside the wall, which narrows the room's first column.
- **Bigger houses.** Rooms sized for a household (R2), with wings 2 bays wide and outshots that run the gable's full depth.
- **Stair rules.** Approached from the front only. A stair may not cut the hall in two. The planner rescans after the hearth is built, so the stair search sees the inglenook.
- **Beds and chests under windows.** Only tall pieces need a solid wall at +20.
- **The forest.** Trails with clear corridors. Thickets instead of trunks that stand too close. No logs, boulders, stumps or hedges across a trail. No trunk or deadfall within a body of a terrain wall; walk-through berries; no perched mushrooms.
- **Wider stairs (0.2).** 16 wide where the room allows; the foot inside the hall.
- **Furniture that keeps to its footprint (0.2).** Reserved footprints include drapes, locks and towels (V13). Beds never count as walk-over, so a pallet cannot be laid across the way to another bed (2062).
- **Beds that fit (0.2).** Bunks, box beds and straw pallets where a double or single does not; a wall table where a free table does not; pieces may go under loft eaves where a bed fits but a person cannot stand.

## Captures

All in `captures/scale/`; every image was viewed before it was described.

**`captures/scale/` is git-ignored (verifier F5).** `.gitignore` has `captures/*` with only `!captures/showcase/` excepted, so these images do not land in the repo. Add them with `git add -f captures/scale/*.png`, or add a `!captures/scale/` exception (the lead's call: `.gitignore` is outside the walk track). The captures predate 2026-12-11's furnishing change: in 2024 and 2055 the wing now has a straw pallet, and other houses' rooms are as captured. Verifier notes, not yet acted on:
- `village_interior` is badly composed (the door leaf fills the centre);
- ground floors in `cutaway_ground` are fairly bare;
- upper floors and 2015's walls are glazed almost wall to wall in chequer leaded glass (`house_2005_upper`, `house_2013_upper`), which reads as a glasshouse;
- `forest_off_trail` and `forest_trail` have a flat, untextured sky.

`game/tools/scale_capture.gd` (needs a window: `godot --path game --fixed-fps 30 --script res://tools/scale_capture.gd -- out=<dir>`):
- `house_<seed>_ground.png` / `house_<seed>_upper.png` for 6 v2 houses (first person, eye 21.5, FOV 68). The eye is the free standing spot nearest a step inside the door (a capsule-sized column of air), aimed at the hall's table and hearth (0.1 aimed at the farthest open floor, which picked 2012's one bare corner); proto2 used a fixed 9 voxels in, which jammed it against the stair in 2012 and 2005. Natural light since 0.2: cool daylight just inside every window pane, the hearth fire and the lanterns (0.1 hung two lamps under the ceiling and never found the hearth);
- `cutaway_upper.png` uses six houses that have an upper floor (0.1 included the single-storey 2015, a black tile);
- `stair_look_up.png`, and `stair_look_down.png` from the arrival, a pace back from the top nose, down the last flight to its bottom tread (proto2 aimed at the foot round a quarter-turn's corner; 0.1 stood beside the well and showed a rail and floorboards);
- `door_first_person.png`, `door_villager_player.png`, `forest_trail.png`, `forest_off_trail.png`, `forest_v1_same_spot.png`, `cutaway_ground.png`, `cutaway_upper.png`.

`spikes/rig/tools/scale_shots.gd` (the release scene itself: `godot --path spikes/rig --fixed-fps 60 --script res://tools/scale_shots.gd -- [out=<dir>] [legacy]`):
- `village_house_player.png` (the v2 house in the village, the player and villagers by the door), `village_door_first_person.png`, `village_interior.png` (0.2: the free standing spot nearest the door that sees the table 30–70 away, lit by the windows, hearth and lanterns; 0.1 stood the eye on the table, in the dark), `village_stair_foot.png` (the boxed flight), `village_forest_player.png`, `village_forest_first_person.png`;
- raw collision coverage maps (`legacy` = proto-0.1).

`game/tools/scale_legend.py <raw dir> <out dir>` adds titles and colour keys:
- `collision_coverage.png`: before (proto-0.1, 84.8 % of columns without collision) | after (release, 0 %);
- `walk_map.png`: v1 | v2 region, capsule reachability from the spawn (raw maps from `scale_audit.gd -- region [v2]` with `SCALE_OUT`).
