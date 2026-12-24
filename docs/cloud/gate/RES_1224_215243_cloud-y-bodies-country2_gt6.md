# Result 1224_215243_cloud-y-bodies-country2_gt6 (part, 2 to come, by GT6)
- branch: claude/cloud-y-bodies-country @ ecd31571; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_place_bodies_stand **parts 3 and 4**, test_place_bodies, test_places_apart (Y_SEEDS=1,5,11), test_place_bodies_walk, 21:53 UTC. **Free: parts 1 and 2, data_tools, test_nature, test_wild_country_places, test_wild_places_change, test_opening_g32_scene_gate.**

**Superseded by 1224_220134 (a205dee8), where GT6 runs the same five rows.** The two parts of test_place_bodies_stand were stopped after two and three minutes: CUT or rc -9 there is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies_walk [--fixed-fps 60] | ecd31571 | pass | 357 | 2.7 | 0 |
| test_places_apart (seeds_1_5_11) | ecd31571 | pass | 173 | 2.7 | 0 |
| test_place_bodies_stand (part_3) | ecd31571 | **FAIL** rc=-9 | 217 | 3.9 | 0 |

**test_place_bodies_stand (part_3)** @ ecd31571 (rc=-9, 217 s)
```
FAIL BS0 every kind asked for has a place in this country  [13 of 14]
```
