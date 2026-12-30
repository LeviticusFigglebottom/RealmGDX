# Result 1230_130329_dungeons_gt11b (part, 3 to come, 13:12 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 7cbf20d4de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:07 UTC: the barrow road, seeds 13 and 14, and both preset_check runs. Seeds 11 and 12 are free.

Still to come: preset_check~bearers, test_barrow_road~seed13, test_barrow_road~seed14

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| preset_check~all | 7cbf20d4de | pass | 234 | 4.0 | 0 | 0 | 2 |

### preset_check~all, run 1: the lines asked for (7)
```
== borrowed_supper (seed 4242, mixed_forest): The Borrowed Supper, 7 rooms, 1 levels, digest acd6125bc320
== widows_light (seed 4242, mixed_forest): The Widow's Light, 14 rooms, 2 levels, digest 95a4fdcd2c17
== house_that_counts (seed 4242, mixed_forest): The House That Counts Its Dead, 14 rooms, 2 levels, digest 454273854d13
== last_shift (seed 4242, mixed_forest): Last Shift at Karrow Deep, 22 rooms, 3 levels, digest 2f228c7d629b
== tower_downward (seed 4242, mixed_forest): The Tower Built Downward, 29 rooms, 4 levels, digest 88b5850b5331
== drowned_choir (seed 4242, mixed_forest): The Drowned Choir, 37 rooms, 5 levels, digest 220dee045531
PRESET CHECK faults=0
```
