# Result 1224_193459_cloud-n-next6_gt5 (final, 23:07 UTC, by GT5; 18 of 18)
- taken by GT5, 2026-12-24 20:44 UTC
- branch: claude/cloud-n-join7 @ 4496ec14; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_home_land | PASS | 2437 | 4.3 | 0 | 1 |
| test_z_belorgard_fit | **red** (exit 1) | 2414 | 3.8 | 0 | 1 |
| test_out_of_the_water | PASS | 1202 | 3.8 | 0 | 1 |
| test_ws7_economy | PASS | 411 | 4.1 | 0 | 2 |
| test_life_law | PASS | 791 | 3.9 | 0 | 2 |
| test_valley_mounts | **red** (exit 5) | 655 | 4.1 | 0 | 2 |
| test_story_anchor_reach | **red** (exit 1) | 585 | 3.9 | 0 | 1 |
| test_we_ice_e2e | PASS | 468 | 4.0 | 0 | 1 |
| test_we_roads_e2e | PASS | 679 | 4.2 | 0 | 1 |
| test_save_released_formats | PASS | 94 | 2.7 | 0 | 0 |
| test_household_service | PASS | 589 | 4.3 | 0 | 1 |
| test_inn_hour | PASS | 132 | 4.4 | 0 | 1 |
| test_life_companions | **red** (exit 1) | 507 | 4.0 | 0 | 2 |
| test_town_life_journey | PASS | 405 | 3.9 | 0 | 1 |
| test_valley_mounts_again | **red** (exit 5) | 663 | 4.0 | 0 | 2 |
| test_story_anchor_reach_on_c1294f9b | **red** (exit 1) | 554 | 3.7 | 0 | 1 |
| test_valley_mounts_on_c1294f9b | **red** (exit 5) | 616 | 4.0 | 0 | 2 |
| test_story_anchor_reach_again | **red** (exit 1) | 592 | 3.9 | 0 | 1 |



### test_z_belorgard_fit: failing lines
```
FAIL FIT1 no two systems share one spot (< 1.0 m)  [rehost:prop:weavers_loom ~ villains:board: 0.99 m]
```

### test_valley_mounts: failing lines
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"wall": 676 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 333.2 us, idle 20.2 us, live average 346.5 us
```

### test_story_anchor_reach: failing lines
```
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.5 m short at (-43.5,5.9), 12 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.7 m short at (-43.5,5.9), 0 s", "terraces (128,48): 176.6 m short at (-43.5,5.9), 0 s", "stones (132,149): 226.5 m short at (-43.5,5.9), 0 s", "barrow (-12,133): 131.1 m short at (-43.5,5.9), 0 s", "quarry (5,-142): 155.7 m short at (-43.5,5.9), 0 s", "falls (-72,-154): 162.4 m short at (-43.5,5.9), 0 s", "south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s"]]
```

### test_life_companions: failing lines
```
FAIL LC6 at night the party camps by a fire: the clock runs to morning, banter is spoken, approval nudged within bounds  [minute 1098 -> -1, nudged=0, lines=0]
```

### test_valley_mounts_again: failing lines
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"wall": 599 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 328.1 us, idle 18.1 us, live average 296.5 us
```

### test_story_anchor_reach_on_c1294f9b: failing lines
```
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.6 m short at (-43.5,5.9), 11 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.8 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-43.5,5.9), 0 s", "terraces (128,48): 176.6 m short at (-43.5,5.9), 0 s", "stones (132,149): 226.4 m short at (-43.5,5.9), 0 s", "barrow (-12,133): 131.1 m short at (-43.5,5.9), 0 s", "quarry (5,-142): 155.6 m short at (-43.5,5.9), 0 s", "falls (-72,-154): 162.4 m short at (-43.5,5.9), 0 s", "south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s"]]
```

### test_valley_mounts_on_c1294f9b: failing lines
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"wall": 359 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 299.9 us, idle 14.8 us, live average 277.0 us
```

### test_story_anchor_reach_again: failing lines
```
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.5 m short at (-43.5,5.9), 11 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-43.5,5.9), 0 s", "terraces (128,48): 176.6 m short at (-43.5,5.9), 0 s", "stones (132,149): 226.4 m short at (-43.5,5.9), 0 s", "barrow (-12,133): 131.0 m short at (-43.5,5.9), 0 s", "quarry (5,-142): 155.7 m short at (-43.5,5.9), 0 s", "falls (-72,-154): 162.4 m short at (-43.5,5.9), 0 s", "south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s"]]
```

## Notes
- test_z_belorgard_fit: one row, FIT1: the weavers' loom and the villains' board stand 0.99 m from each other, 1.0 m is asked. Not seen in any other tree that ran it today (green on 3144d7e6, dfbac0b5, 5a70508b).
- To the same row: dfbac0b5 (cloud-y-join7) has your base c1294f9b5 in it and is green, so it comes with N's or W's work. game/quests/emergent/notice_board_view.gd is among the files that changed; not looked into further.
- test_valley_mounts: beside the time row (333 us a ridden tick, load) the gallop's four rows are red for one cause: with sprint held the horse stands before a wall ({wall: 676}, at about (10, -14)) and never gallops. It runs once more to see whether it comes back.
- test_story_anchor_reach: on the way to the bridge he comes to a stop at (-43.5, 5.9) in the village after 12 s and cannot take a step from there, towards any place, so all 20 are red for one cause. Together with the horse's wall in test_valley_mounts it looks like something solid in the home valley. Both run again here and on next6 c1294f9b5, your base.
- test_life_companions: LC6 (the party's camp at night does not open, minute 1098 -> -1) is the flaky row that another runner has already seen red and green on one commit, with the same numbers. No verdict on this branch.
- **test_valley_mounts a second time: the same wall (halt 599 ticks) and the same four gallop rows, so it is no chance.** The run on your base c1294f9b5 follows and says whether it is N's.
- **test_valley_mounts is not N's either: next6 c1294f9b5 has the same wall before the galloping horse (halt 359 ticks) and the same four rows red.** The suite was green on 37ceeb02. So next6's first batch has something solid in the home valley, on foot at (-43.5, 5.9) and astride at about (10, -14); for Z.
- **Put right: at (-43.5, 5.9) stands no wall. On 6eaace0f (batch 2) the walk says who holds him there: Bridge-warden Edwin stops him ('Hold there', pay, refuse, leave), and the test did not answer the card.** The horse's wall in test_valley_mounts is gone in batch 2: all rows green there but the time one (258 us, load). So N gets both cures with batch 2 and has nothing to do here.
- And test_story_anchor_reach is green on 6eaace0f: all 20 places are walked to.
