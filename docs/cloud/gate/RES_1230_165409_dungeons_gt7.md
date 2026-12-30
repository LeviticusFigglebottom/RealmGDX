# RES 1230_165409_dungeons_gt7
- **in work, 3 to go**, GT7, 2026-12-30 17:21 UTC. claude/prod-dungeons-r29 696a8a6a2. **Taken by GT7, 16:54 UTC: test_db_lord_ship, test_slain_stay_down, test_site_late_ways, test_db_posts, test_db_posts_e2e; seeds 14 and 15.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **`test_site_late_ways`: 10 of 11, red LW1, the blocked door again.** `preset_check --ids=last_procession`, run on 696a8a6a2, says what it said on b1495e93d (RES_1230_154118), digest da150ebfd535 both times: `walk: ["L1 DOOR_BLOCKED_W:L1E08:L1R07:1", "L1 DOOR_BLOCKED_H:L1E08:L1R07:18"]`; plan, shortcut, space, view and play are ok. So the door L1E08 into L1R07 is not mended yet, LW1 is red with `walk false`, and LW2 to LW8 are green. The roads on this commit are walked with that door. Not looked at on 6edb44ee0.
- `test_slain_stay_down` with the new SD4 and `test_db_lord_ship` with SH7: green.

## Red
- `test_site_late_ways` rc 1, 183 s, 0 SCRIPT ERROR, peak 4915 MB, 1 beside at start
    - [FAIL] LW1 below: a grate, no ladder to climb, nothing to use (walk false, ladders ["W00"])
    - SUMMARY: 10/11 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_db_lord_ship | 696a8a6a2 | pass | 123 | 4.3 | 0 |
| test_slain_stay_down | 696a8a6a2 | pass | 48 | 3.3 | 0 |
| test_db_posts_e2e | 696a8a6a2 | pass | 229 | 5.2 | 0 |
