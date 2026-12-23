# Result 1222_231347_dungeons (final, 23:52 UTC, by GT3): 10 of 11 suites green (valley_mounts when alone), test_home_land red
- branch: claude/prod-dungeon-ends @ d934385a; 13 runs, up to 3 other jobs beside, own XDG_DATA_HOME

**test_home_land will print script errors on this commit too (read from the code, the run follows):** `_in_the_mouth` makes the lambda `on`, which captures `w` by value, the first world. The loop closes that journey and opens another; `w = lv.world` afterwards does not reach the lambda. From the second spot ("at its wall") on, `on.call()` reads `barrow_pos` of a freed world (272955ec: test_home_land.gd:112, called from 116, 144 and 145). Taking `var mouth := w.barrow_pos` once before the lambda and using that in it would cure it; the place is the same in every load.

**23:32 UTC: test_home_land is RED on d934385a, and now for a second reason that is not the barrow's:**
```
FAIL the old save: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), ...], 1 of 8 steps
```
- On 272955ec the ground without the stair was still the old one (2b7e99e4...). Here it is another (b14cbf9f...). It came with the merge of claude/trial-s4b f19a6d39: 03d50cde and 247dcdad (look-handcart) dig the watering place under the bridge, level the mill road's bend and ease the watchtower switchback (`valley_site_plan.gd`, `voxel_terrain_field.gd`), in an old journey's valley too.
- **For the lead, proved at 23:42 UTC: the candidate trial-s4b f19a6d39 itself is red in test_home_land**, without the barrow's branch: `FAIL the old save: its own ground`, `FAIL saved again and loaded: its own ground`. Green on 950e90a4. The rest holds there: the same 35 houses, no house in the earth, the hero 0.00 m over the ground. Either the old number is renewed on purpose with a reason (old journeys get the new road and watering place), or an old journey keeps its land.
- The 24 cells beside the stair's box and 1 of 8 steps are as on 272955ec.
- test_home_land's end (806 s): `saved on the passage's floor: the hero stands on the stair (0.31 m over it, 0.01 m from its middle, 0.69 m from where he was)` is measured before the lambda breaks, so it counts: 0.31 m where 0.15 is allowed. Together with "1 of 8 steps" it says that the ground's steps do not lie at their pads' heights where the test measures them. The three script errors and the two reds after it (`at its wall`, `what he laid down`) are the lambda's, as written above.
- The plants of test_home_land: `cell` is seen (25 cells outside, not 24), `stay` too (1.00 m over the stair where it is 0.31 without it, and what he laid down 10.0 high at z 137.5). Both only by numbers, as the check is red without them. `a horse left in the passage stands before the arch (136.00 m out)` is red in all three runs and uses the same lambda.
- test_valley_mounts: PERF alone (159.9 us with 3 jobs beside, limit 100); alone it passes with 87.0 us.

## Every run on d934385a (23:49 UTC, 13 of 13; a plant must be red)
| run | verdict | seconds | what is red |
|---|---|---|---|
| test_vault_journey | PASS | 457 |  |
| test_leaving_asks | PASS | 383 |  |
| test_barrow_end | PASS | 214 |  |
| test_home_land | **RED** | 806 | FAIL the old save: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (-15.125, 13 <br> FAIL saved again and loaded: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (- <br> FAIL saved on the passage's floor: the hero stands on the stair (0.31 m over it, 0.01 m from its middle, 0.69 m from where he was) <br> FAIL saved at its wall: the hero stands on the stair (-1.68 m over it, 14.00 m from its middle, 1.57 m from where he was) <br> FAIL and what he laid down lies on the step in his reach ((0.0, 0.0, 0.0)) <br> FAIL a horse left in the passage stands before the arch (136.00 m out) |
| test_barrow_mouth | PASS | 319 |  |
| test_vault_hero | PASS | 61 |  |
| test_esc_takes_the_top | PASS | 313 |  |
| test_vault_fight | PASS | 83 |  |
| test_ws8b_valley_barrow | PASS | 220 |  |
| test_valley_mounts | **RED** | 319 | [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 159.9 us, idle 8.8 us, live average 286.3 us |
| test_items_valley_live | PASS | 190 |  |
| test_home_land, plant=cell | red, as it must be | 873 | FAIL the old save: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 25 changed outside it [(-15.375, 136.125), (-15.125, 13 <br> FAIL saved again and loaded: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (- <br> FAIL saved on the passage's floor: the hero stands on the stair (0.31 m over it, 0.01 m from its middle, 0.69 m from where he was) <br> FAIL saved at its wall: the hero stands on the stair (-1.68 m over it, 14.00 m from its middle, 1.57 m from where he was) <br> FAIL and what he laid down lies on the step in his reach ((0.0, 0.0, 0.0)) <br> FAIL a horse left in the passage stands before the arch (136.00 m out) |
| test_home_land, plant=stay | red, as it must be | 849 | FAIL the old save: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (-15.125, 13 <br> FAIL saved again and loaded: its own ground but for the barrow's stair: without the stair b14cbf9f30d9b383 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (- <br> FAIL saved on the passage's floor: the hero stands on the stair (1.00 m over it, 0.00 m from its middle, 0.00 m from where he was) <br> FAIL and what he laid down lies on the step in his reach ((-14.0, 10.0, 137.5)) <br> FAIL saved at its wall: the hero stands on the stair (-3.27 m over it, 14.00 m from its middle, 0.02 m from where he was) <br> FAIL and what he laid down lies on the step in his reach ((0.0, 0.0, 0.0)) <br> FAIL a horse left in the passage stands before the arch (136.00 m out) |

SCRIPT ERROR 9

## 00:05 UTC, beyond the request: test_valley_site_dungeon_mount on d934385a, alone on the box: 20/21, SM2 red
```
[FAIL] SM2 at the entry the key is the way out (prompt '[E] Climb back up', out at (8184.634, 1.508895, 533.0581))
```
- The words stand there, but after the key he is still below: that place is in the dungeon's space. On 924cbb6b the same check brought him out at (-880.0, 53.0, 70.05). One run so far; it is repeated twice here and once on 924cbb6b.
- 00:15 UTC: repeated with 3 jobs beside: SM2 green twice on d934385a and green on 924cbb6b (SM14 red under that load, as always). So SM2 is red 1 of 3 here, and the red run was the one with the box to itself: perhaps a matter of a FAST machine. Three quiet runs on each commit follow.
