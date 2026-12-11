# WALKABILITY — can the player get around what we build?

`game/tools/walkability.gd` checks content against docs/SCALE.md with the player's capsule:
- 26 voxels tall;
- radius 4.5;
- step-up 4.

It runs headless and does not render anything.

```
godot --headless --path game --script res://tools/walkability.gd -- [reference] [cottages] [region] [dungeon] [n=24] [v1] [v2] [out=<dir>]
```

With no arguments it runs everything. `out=` writes `walkability.json` with per-house details: missing pieces, unreached use points and blocked trail points. The exit code is the number of v2 cottage violations; reference and v1 content is reported but never fails the run.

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
| V12 | a bed for every member of the household (a double sleeps two) and a table |

**Region checks:**
- trunk components at 0.6 m and the clear gaps between them (pairs under the capsule's 9);
- 60 random open-forest pairs 60–160 apart, passable within 1.6× the straight distance (A* over capsule centres, 8-connected without corner cutting; it was 4-connected, which charged a diagonal route up to 1.41× its length). Each failed route is re-run with every tree voxel removed, to tell trees from terrain;
- every point of every v2 trail is a feasible capsule centre;
- the share of open forest columns with leaves below head height.

**Dungeon:** door anchors against D1. The reference stairs' risers are recorded.

**Physics walk-through (the release controller, not the flood):** `spikes/rig/tests/test_houses.gd` builds each v2 house into a RigWorld with the release PlayerController (capsule, step-up and mantle code) and drives it with input:
- street → door → 10 inside, walking only (no mantles);
- the stair up and down at lateral offsets 0, ±2, ±3 from the centre line (a quarter-turn's landing takes half the offset). A walker blocked on an off-centre line for 20 frames steers back to the centre line and on, as a player would at a boxed flight (counted as `steered_in`);
- a villager standing in the doorway makes way for a player walking in.

```
godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_houses.gd -- [n=24] [seed=2000] [only=a,b] [kit=town|overworld]
```

## Results (2026-12-10, re-run after the verifier's findings; 24 generated cottages, seeds 2000–2023)

| | before (v1 / reference) | after (v2) |
|---|---|---|
| Reference cottage | V1 door 12×26, D3 steps 2 deep, V3 door closed, V10 window head 17 < 22, V11 hollow | unchanged (golden-exact) |
| Cottages with violations | **24 / 24** | **3 / 24** |
| V1 / V2 door | 24 / 9 | 0 / 0 (32 × 12–14) |
| D3 front steps (going ≥ 4) | 24 (2-deep treads) | 0 (2 treads of 6) |
| V3 room unreachable | 24 hall, 11 outshot, 3 wing | 0 |
| V4 upper storey unreachable | 18 (no stairs) | 0 (18 stairs: straight or quarter-turn, 10–12 risers of exactly 4.00, going 4–5, width 12, boxed) |
| V7 stair headroom | n/a | 0 |
| V8 use point unreachable | n/a | 0 (all use points reached) |
| V10 window head below eye | 22 | 0 |
| V11 unfurnished | 24 | 0 |
| V12 beds / table short | n/a | 2 / 2 (2014 beds 2 of 3; 2016 beds 1 of 2 and no table; 2018 no table — the smallest plans) |
| Region trunks / pairs under 9 | 480 / 184 | 250 / 2 |
| Region gap p5 | 9.5 | 15.2 |
| Sampled forest routes passable | 31 / 60 | 58 / 60 (the 2 left cross the plateau scarp, where the only way up is a narrow ramp) |
| Trail points walkable | (no trails) | 479 / 479 |
| Leaves below head height | 58 % of open forest | 2 % |
| Dungeon doors | 17 / 18 meet D1; cellar 14×30 under | reference |
| Dungeon stairs | inn and gallery risers 6 (> 4) | reference |

Physics walk-through with the release controller (`test_houses.gd`, town kit, seeds 2000–2023): doors 24/24 walked in without jumping; stairs 90/90 up and 90/90 down at offsets 0, ±2, ±3 (17 runs steered in from ±3 at the boxed entry); a villager in the doorway made way 24/24. The village's own house (seed 70, overworld kit) and candidates 49, 53: 3/3 doors, 15/15 stairs each way, 3/3 villagers.

Release fall sweep (`test_fall.gd minutes=3`, and the exported build `--test-sweep minutes=3 seed=777`): new phase 0 sprints and jumps from the spawn in 8 directions before the background collision is done: 0 frames held, 0 off the floor, 0 falls; coverage 0 of 33,792 columns missing, 0 falls in every phase. With `slowbuild` (400 ms per chunk) the fence turned the player back on 61 frames, 0 held, 0 falls. `legacy` still FAILs as intended.

## Fixes that made the difference (for whoever touches the generators next)

- **Open doors.** The reference door is drawn closed (a full-height leaf in the opening). v2 draws the leaf open against the hinge wall and keeps its swing clear.
- **Glazing in the wall plane.** The reference sets glass one voxel inside the wall, which narrows the room's first column.
- **Bigger houses.** Rooms sized for a household (R2), with wings 2 bays wide and outshots that run the gable's full depth.
- **Stair rules.** Approached from the front only. A stair may not cut the hall in two. The planner rescans after the hearth is built, so the stair search sees the inglenook.
- **Beds and chests under windows.** Only tall pieces need a solid wall at +20.
- **The forest.** Trails with clear corridors. Thickets instead of trunks that stand too close. No logs, boulders, stumps or hedges across a trail.

## Captures

All in `captures/scale/`; every image was viewed before it was described.

`game/tools/scale_capture.gd` (needs a window: `godot --path game --fixed-fps 30 --script res://tools/scale_capture.gd -- out=<dir>`):
- `house_<seed>_ground.png` / `house_<seed>_upper.png` for 6 v2 houses (first person, eye 21.5, FOV 68). The eye is the free standing spot nearest a step inside the door (a capsule-sized column of air), aimed at the farthest open floor in sight; proto2 used a fixed 9 voxels in, which jammed it against the stair in 2012 and 2005;
- `stair_look_up.png`, and `stair_look_down.png` from the stair head down the last flight (proto2 aimed at the foot, round the corner of a quarter-turn);
- `door_first_person.png`, `door_villager_player.png`, `forest_trail.png`, `forest_off_trail.png`, `forest_v1_same_spot.png`, `cutaway_ground.png`, `cutaway_upper.png`.

`spikes/rig/tools/scale_shots.gd` (the release scene itself: `godot --path spikes/rig --fixed-fps 60 --script res://tools/scale_shots.gd -- [out=<dir>] [legacy]`):
- `village_house_player.png` (the v2 house in the village, the player and villagers by the door), `village_door_first_person.png`, `village_interior.png`, `village_stair_foot.png` (the boxed flight), `village_forest_player.png`, `village_forest_first_person.png`;
- raw collision coverage maps (`legacy` = proto-0.1).

`game/tools/scale_legend.py <raw dir> <out dir>` adds titles and colour keys:
- `collision_coverage.png`: before (proto-0.1, 84.8 % of columns without collision) | after (release, 0 %);
- `walk_map.png`: v1 | v2 region, capsule reachability from the spawn (raw maps from `scale_audit.gd -- region [v2]` with `SCALE_OUT`).
