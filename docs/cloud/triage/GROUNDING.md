# Grounding: `sample_terrain_y` and the 768 ground table

Cloud E, 2026-12-17. Branch `claude/cloud-e-grounding`, off integration `38811281`. Owner of record for the fix was
cloud D (INBOX_D 07:13, branch `claude/cloud-d-ground`); that branch was never pushed, so this one does the same job.

## What was wrong

`ValleyWorld.ground` is the legacy 768 x 768 voxel table at 1/16 m. It covers x and z in **[-24 m, +24 m] only**.
Four files read it directly to ground things: `valley_pillar_hub.gd` (waystones), `valley_activity_stations.gd`
(stations), `valley_road_encounters.gd` and `valley_wilderness_sites.gd` (both through their own copy of
`sample_terrain_y` and `_grounded_world_pos_for_voxel`). Three faults in that read:

1. **Horizontal clamp.** A position past +-24 m is clamped to the table's edge column and gets the edge's height.
   Measured headless against `ValleyWorld.ground_y_at` over +-240 m: up to **27.5 m** wrong (corner of the valley).
   This is the "+-24 m" in D's 07:02 log: a range in x and z, not a height error of 24 m.
2. **Floor.** Heights are clamped to `GROUND_Y` (2.31 m), so ground below that would read too high (the table's own
   area never goes below 2.75 m, so this only matters together with 1).
3. **Quantization.** The table holds one height per 0.5 m block, so inside it heights are up to 0.25 m off on slopes.

## Is anything misplaced today?

No, not on integration `38811281` with the region off. All 18 records (5 waystones, 6 stations, 3 encounters,
4 wilderness sites) and the road patrol's path sit inside +-21.25 m on the flat green, where the table and
`ground_y_at` agree exactly (3.250 m). The fault is latent: it bites as soon as any of these is placed past +-24 m
(the region work, or moving a "wilderness site" to its real landmark: the quarry, standing stones and barrow are all
far outside the table). The existing suites could not catch it: W8/W9 compare each position with `sample_terrain_y`
itself.

**List of objects whose position changes with this fix: none.** Before and after, every record's y is 3.250 m
(gate GR-03 checks each one against the old formula), so there is nothing new to photograph.

## Fix

- New `game/scenes/valley/valley_ground.gd` (`ValleyGround`): `height_at(world, x, z)` and
  `grounded_voxel(world, vox)`, both on `ValleyWorld.ground_y_at` (bridge decks and jetties included).
  `grounded_voxel` keeps the old record shape: `voxel.y` = first air voxel, `ground_y_vox` = top solid voxel;
  `world_pos.y` is now the exact ground, not a 1/16 m step.
- The four files call it instead of reading the table; both `sample_terrain_y` functions keep their signature.
- `grounded` is now `world_pos.is_finite()`; the old `gy >= GROUND_Y - 2` test only meant "the table had a value".
- `valley_world.gd` is not touched, so this does not collide with D's paging branches. On `claude/cloud-d-paging`
  `ground_y_at` already answers from the region outside Belorgard, so after D's merge these callers are right on
  the open country too, with no further change.

## Tests

- New `game/tests/world/test_valley_grounding.gd`, 7 gates: 7/7 with the fix; GR-05 fails on the old code
  (27.5 m). Run after an `--import` pass (new `class_name`):
  `godot --headless --path game --script res://tests/world/test_valley_grounding.gd`
- Nearby suites, each run on this branch and on unchanged integration `38811281` (Linux, 4 cores, headless):

  | Suite | This branch | Integration | Same gates failing |
  |---|---|---|---|
  | `test_waystone_stones` | 37/37 | - | - |
  | `test_wave8_valley_encounters` | 34/36 | 34/36 | yes: W8-06 (`[E]` interact on stations/waystones), W8-36; digest `76bf23d74fba02a0` both |
  | `test_playable_wave5_integrated` | 30/36 | 30/36 | yes: W5-04/05/06/32/33 (CalendarSeasonHud), W5-36; digest `35615e44a215b4ac` both |
  | `test_overhaul_p4_valley_world` | 9/10 | 9/10 | yes: P4-06 scene budget |
  | `test_wave7_valley_stations` | 4 then abort | 4 then abort | yes: W7-05/06, then a null `pressed` at line 250 |
  | `test_wave9_wilderness_sites` | 5 then abort | 5 then abort | yes: W9-06/07 (interact), then the same abort |

  W9-03, W8 grounding gates and W7-02 (all grounding) pass on both. The failures are all interaction cards and the
  calendar HUD: they exist on integration today and are unrelated to this change. Worth a look by whoever owns the
  valley's `interact` routing.

## Not done, left for whoever owns them

- `ValleyWorld.ground` is still built and still read by `living_valley.gd` anchors and the footstep surface lookup
  (`_resolve_valley_surface` clamps to the 768 volume, so footsteps past +-24 m read the edge column's material).
  B1_AUDIT says "remove it"; that belongs with D's paging work.
- The barrow save loading in the hamlet is not this fault: it is D's point 2 (`restore_into_dungeon` off on
  purpose), queued by the lead after D's part 2.
