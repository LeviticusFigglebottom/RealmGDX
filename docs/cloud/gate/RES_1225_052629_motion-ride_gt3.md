# Result 1225_052629_motion-ride_gt3 (final, 06:19 UTC, by GT3)
- branch: claude/prod-motion-ride @ 2860be850; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_horse_ride: 92 of 93. The one red is this commit's own new row:** "up a hill of half-metre steps she gallops as up a smooth one": she keeps straight now (0.00 m aside, so nothing turns her any more), but in six seconds she comes 26.9 m on the steps against 38.6 m on the smooth hill of the same 20 degrees; allowed is 1 m of difference. So something still brakes her on every step or some of them: `_wall_at` looking far along the ground is cured by the new rule, what is left would be the near look (reach up to BODY_HALF + 0.65, still level) or the plain step before her chest.

test_valley_mounts as it is, test_ride_beats_running, test_horse_river_country: superseded by be87aa1eb, GT4 has them (RES_1225_053535_motion-ride_gt4.md). GT3 still runs test_whistle_town, test_valley_saddle and test_valley_mounts with --fixed-fps 60.

**What is still to come here runs on c735d44ed, the newest of the branch** (test_whistle_town, test_valley_saddle, test_valley_mounts with --fixed-fps 60, test_n_horse_e2e).

**test_valley_mounts with --fixed-fps 60 (c735d44ed): 111 of 112.** She trots at 6.3 and gallops at 10.8 m/s with no refusal; the four RIDE rows are green. So the ride is right, and the red of 6c3ea6d11 was the test's frames on a full box. Left is PERF, 179 us of 100 with two games beside it.

**test_whistle_town (676d4ca42): GREEN.** 60 whistles, she comes to every one that has a way, the longest 25.2 s; two have no way for a horse at all ((-15.1, 23.9) and (-16.1, 66.9)). The three places she gave up at on 9eb311342 take her 16 s and less now.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_valley_mounts.fixed_fps_60, test_valley_saddle, test_whistle_town

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | **red** | 58 | 2.9 | 2 |
| test_saddle_pass | PASS | 199 | 2.8 | 2 |
| test_valley_mounts.fixed_fps_60 | **red** | 292 | 4.6 | 2 |
| test_valley_saddle | PASS | 538 | 4.8 | 1 |
| test_whistle_town | PASS | 1110 | 4.2 | 1 |

test_horse_ride:
```
  [FAIL] WALL :: up a hill of half-metre steps she gallops as up a smooth one, straight on — 26.9 m and 38.6 m, 0.00 m aside
```

test_valley_mounts.fixed_fps_60:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 178.5 us, idle 9.9 us, live average 275.6 us
```
