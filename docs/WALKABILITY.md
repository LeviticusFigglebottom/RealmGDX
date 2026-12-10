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
- 60 random open-forest pairs 60–160 apart, passable inside the forest within 1.6× the straight distance;
- every point of every v2 trail is a feasible capsule centre;
- the share of open forest columns with leaves below head height.

**Dungeon:** door anchors against D1. The reference stairs' risers are recorded.

## Results (2026-12-10, 24 generated cottages, seeds 2000–2023)

| | before (v1 / reference) | after (v2) |
|---|---|---|
| Reference cottage | V1 door 12×26, V3 door closed, V10 window head 17 < 22, V11 hollow | unchanged (golden-exact) |
| Cottages with violations | **24 / 24** | **6 / 24** |
| V1 door height | 24 | 0 (all 32) |
| V2 door width | 9 | 0 (12–14) |
| V3 room unreachable | 24 hall, 11 outshot, 3 wing | 1 outshot |
| V4 upper storey unreachable | 18 (no stairs) | 0 (18 houses: straight or quarter-turn, 10–12 risers of 3.75–4.0, going 4–5, width 10–12) |
| V7 stair headroom | n/a | 1 (29 < 32) |
| V8 use point unreachable | n/a | 3 (one bed, one washstand, one hearth) |
| V10 window head below eye | 22 | 0 |
| V11 unfurnished | 24 | 0 (6–19 pieces, typically 11–13) |
| V12 beds / table short | n/a | 2 / 2 (small one-room houses) |
| Region trunks / pairs under 9 | 480 / 184 | 306 trees plus thickets / 18 |
| Region gap p5 | 9.5 | 12.6 |
| Sampled forest routes passable | 24 / 60 | 40 / 60 |
| Trail points walkable | (no trails) | 479 / 479 |
| Leaves below head height | 58 % of open forest | 40 % (walk-through) |
| Dungeon doors | 17 / 18 meet D1; cellar 14×30 under | reference |
| Dungeon stairs | inn and gallery risers 6 (> 4) | reference |

The v2 violations left are all in the smallest houses or are near misses:
- 4×3 one-room houses and 5×3 lofts can't fit the whole household's beds and a table without breaking R1. The planner drops the piece and logs it rather than block the room.
- 2017's double bed and 2019's washstand have a use point within 9–10 of the flood rather than 8.
- 2023's lean-to doorway is blocked by the hearth stack, and its quarter-turn stair has 29 headroom at one tread.

`out=` lists them per house.

## Fixes that made the difference (for whoever touches the generators next)

- **Open doors.** The reference door is drawn closed (a full-height leaf in the opening). v2 draws the leaf open against the hinge wall and keeps its swing clear.
- **Glazing in the wall plane.** The reference sets glass one voxel inside the wall, which narrows the room's first column.
- **Bigger houses.** Rooms sized for a household (R2), with wings 2 bays wide and outshots that run the gable's full depth.
- **Stair rules.** Approached from the front only. A stair may not cut the hall in two. The planner rescans after the hearth is built, so the stair search sees the inglenook.
- **Beds and chests under windows.** Only tall pieces need a solid wall at +20.
- **The forest.** Trails with clear corridors. Thickets instead of trunks that stand too close. No logs, boulders, stumps or hedges across a trail.

## Captures

`game/tools/scale_capture.gd` needs a window. Run it with `godot --path game --fixed-fps 30 --script res://tools/scale_capture.gd -- out=<dir>`. It writes to `captures/scale/`:
- `house_<seed>_ground.png` and `house_<seed>_upper.png` for 6 v2 houses (first person, eye 21.5, FOV 68);
- `stair_look_up.png` and `stair_look_down.png`;
- `door_first_person.png`;
- `door_villager_player.png` (a villager in the doorway, the player's capsule beside it);
- `forest_trail.png`, `forest_off_trail.png` and `forest_v1_same_spot.png`;
- `cutaway_ground.png` and `cutaway_upper.png` (top sheets of the furnished floors).
