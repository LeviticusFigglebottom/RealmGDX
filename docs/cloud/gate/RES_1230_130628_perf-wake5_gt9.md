# Result 1230_130628_perf-wake5_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-perf-wake @ 53aad3a8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 13:11 UTC; moved at 13:27 UTC to your newer a644a4cfdd (1230_131428_perf-wake6): test_pages_new_day, test_bodies_one_a_look, test_life_captive, test_town_inn_bed, test_place_bodies_stand.** test_defeat_frame and test_sleep_frame are GT5's there. test_every_script_loads had begun on 53aad3a804 and stands below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 53aad3a8 | pass | 209 | 3.1 | 0 |
| test_pages_new_day | a644a4cf | pass | 241 | 4.7 | 0 |
| test_bodies_one_a_look | a644a4cf | pass | 84 | 3.3 | 0 |
| test_life_captive | a644a4cf | pass | 480 | 4.8 | 0 |
| test_town_inn_bed | a644a4cf | pass | 516 | 5.5 | 0 |

