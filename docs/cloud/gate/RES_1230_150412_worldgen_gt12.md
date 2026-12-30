# Result 1230_150412_worldgen_gt12 (part, 2 to come, by GT12, 16:15 UTC)
- branch: claude/prod-worldgen-four-try1 @ 3d268baf0a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 2 not, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_region_places, test_we_water_unit.again.** What is not named here or below is free.

**Skipped at the lane's word (1230_154109_worldgen):** test_place_signs and test_player_words, not begun here. They run on f32e8a6fbc.

`test_water_unit` is not on this commit; test_we_water_unit (tests/we), red in round 1230_015542 (GT11), runs in its place.
**test_town_duties** is better than on 580f8a80 (there ten villages lacked something, and ten had none built): the row "a smithy, a watch and a stable are built in each" is green now, five villages of seed 1 still have no stable among their duties. A plan, not repeated.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_place_ground | 3d268baf | pass | 531 | 3.2 | 0 | 2 |
| test_town_duties | 3d268baf | **FAIL** rc=1 | 310 | 3.2 | 0 | 1 |
| test_town_pride | 3d268baf | pass | 165 | 3.1 | 0 | 2 |
| test_we_water_unit | 3d268baf | **FAIL** rc=1 | 219 | 3.9 | 0 | 1 |

**test_town_duties** @ 3d268baf (rc=1, 310 s)
```
FAIL each has all its duties; lacking 5: ["hearthfolk village of seed 1: stable", "imperial village of seed 1: stable", "fenfolk village of seed 1: stable", "steppe_riders village of seed 1: stable", "hedgefolk village of seed 1: stable"]
SUMMARY 1 FAILED
```

**test_we_water_unit** @ 3d268baf (rc=1, 219 s)
```
     page (0, -1): 11 tiles of water in 4870 ms
       tile 13: [0, 0, 3438, 0, 6], first 
       tile 27: [0, 0, 2192, 0, 9], first 
       tile 42: [0, 0, 1367, 0, 4], first 
       tile 58: [0, 0, 2686, 0, 5], first 
       tile 5: [52, 0, 2205, 0, 22], first (119.2, -704.8) water 25.29 ground 23.00..23.50 skin 25.24
       tile 13: [47, 0, 2901, 0, 11], first (71.8, -640.8) water 24.38 ground 22.50..22.50 skin 24.30
       tile 20: [36, 0, 2695, 0, 7], first (10.8, -576.2) water 23.59 ground 21.50..21.50 skin 23.48
       tile 21: [21, 0, 759, 0, 25], first (73.2, -627.8) water 24.31 ground 23.50..24.00 skin 24.13
       tile 27: [23, 0, 1951, 0, 27], first (-30.2, -514.2) water 22.75 ground 21.00..21.50 skin 22.69
       tile 28: [13, 0, 974, 0, 8], first (0.8, -550.2) water 23.25 ground 22.50..22.50 skin 23.19
       tile 35: [77, 0, 2474, 0, 53], first (-57.8, -451.2) water 21.95 ground 21.00..21.00 skin 21.88
       tile 42: [30, 0, 1205, 0, 20], first (-65.2, -384.2) water 21.12 ground 20.00..20.00 skin 21.03
FAIL H (fault) a horse that does not scramble up a bank is caught in the river at 0 places
```
