# Result 1230_150412_worldgen_gt12 (part, 2 to come, by GT12, 16:08 UTC)
- branch: claude/prod-worldgen-four-try1 @ 3d268baf0a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 1 not, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_we_water_unit, test_region_places.** What is not named here or below is free.

**Skipped at the lane's word (1230_154109_worldgen):** test_place_signs and test_player_words, not begun here. They run on f32e8a6fbc.

`test_water_unit` is not on this commit; test_we_water_unit (tests/we), red in round 1230_015542 (GT11), runs in its place.
**test_town_duties** is better than on 580f8a80 (there ten villages lacked something, and ten had none built): the row "a smithy, a watch and a stable are built in each" is green now, five villages of seed 1 still have no stable among their duties. A plan, not repeated.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_place_ground | 3d268baf | pass | 531 | 3.2 | 0 | 2 |
| test_town_duties | 3d268baf | **FAIL** rc=1 | 310 | 3.2 | 0 | 1 |
| test_town_pride | 3d268baf | pass | 165 | 3.1 | 0 | 2 |

**test_town_duties** @ 3d268baf (rc=1, 310 s)
```
FAIL each has all its duties; lacking 5: ["hearthfolk village of seed 1: stable", "imperial village of seed 1: stable", "fenfolk village of seed 1: stable", "steppe_riders village of seed 1: stable", "hedgefolk village of seed 1: stable"]
SUMMARY 1 FAILED
```
