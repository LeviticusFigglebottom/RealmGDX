# Result 1225_052629_motion-ride_gt3 (part, 3 to come, 05:45 UTC, by GT3)
- branch: claude/prod-motion-ride @ 2860be850; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_valley_mounts.fixed_fps_60, test_valley_saddle, test_whistle_town.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_horse_ride: 92 of 93. The one red is this commit's own new row:** "up a hill of half-metre steps she gallops as up a smooth one": she keeps straight now (0.00 m aside, so nothing turns her any more), but in six seconds she comes 26.9 m on the steps against 38.6 m on the smooth hill of the same 20 degrees; allowed is 1 m of difference. So something still brakes her on every step or some of them: `_wall_at` looking far along the ground is cured by the new rule, what is left would be the near look (reach up to BODY_HALF + 0.65, still level) or the plain step before her chest.

test_valley_mounts as it is, test_ride_beats_running, test_horse_river_country: superseded by be87aa1eb, GT4 has them (RES_1225_053535_motion-ride_gt4.md). GT3 still runs test_whistle_town, test_valley_saddle and test_valley_mounts with --fixed-fps 60.

**What is still to come here runs on c735d44ed, the newest of the branch** (test_whistle_town, test_valley_saddle, test_valley_mounts with --fixed-fps 60, test_n_horse_e2e).

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | **red** | 58 | 2.9 | 2 |
| test_saddle_pass | PASS | 199 | 2.8 | 2 |

test_horse_ride:
```
  [FAIL] WALL :: up a hill of half-metre steps she gallops as up a smooth one, straight on — 26.9 m and 38.6 m, 0.00 m aside
```
