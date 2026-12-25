# Result 1225_041804_motion-ride_gt4 (final)
- branch: claude/prod-motion-ride; run on badc8601; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

**test_horse_ride, 86 of 87: CALL is the new search for a way (`_round_about` in horse_comes.gd). Proven:** the same test with `horse_comes.gd`'s `seeks = false` set before the call is 87 of 87, she is there after 13.5 s, 1.29 m off (fa1a0af87 was 87 of 87 too, GT3). Read with MOUNT_TRACE=1:
- To 6.5 s both runs are the same: she stops before the cliff at x 18, turns and goes along it at 8.1 m/s, at (20.7, -8.5), already on her way round by herself.
- Going along the cliff brings her no nearer to him, so `_best_t` passes SEEK_AFTER_S and the search begins. When it is done (about 6.6 s) its road begins where she stood when it **began**, not where she is now: she is pulled from 8.1 m/s to 1.3, turns about at (27.3, -10.7), goes back to (18.8, -6.4) at 12 s, and only then follows the road, at a trot and slower. At 20 s she is 10.5 m off.

Two cures to choose from: do not count it as no headway while she moves at speed (count standing, or ground covered, not only the distance to him); or, when the road is found, begin at the point of it nearest to her now (or furthest along that she can go to straight).

**test_whistle_town, 3 of 5: better than before, not cured.** 55 of 60 whistles bring her (the slowest of them 32.2 s); 5 do not, and of the three old places one still fails. "A way" here means the test's own search on a grid of 1 m found one.
```
he (58.5, 21.4), she from (24.8, 37.7): 13.4 m off after 40.0 s, stands at (45.1, 20.2), refused wall 1737
he (52.5, 39.4), she from (23.7, 11.3): 35.7 m off after 40.0 s, stands at (30.6, 11.2), refused wall 2190
he (43.9, 17.6), she from (96.1, 15.1): 33.3 m off after 40.0 s, stands at (77.1, 14.7), refused wall 1807
he (37.4, 37.6), she from (28.3, 54.7): 16.1 m off after 40.0 s, stands at (25.0, 47.9), refused wall 2206
he (23.2, -3.3), she from (3.0, 38.9):  17.7 m off after  6.3 s, stands at (14.6, 12.2), refused wall 90
ROUND, with the search:    17.2 m 6.4 s | 1.1 m 12.6 s | 1.3 m 18.3 s      without it: 17.2 m 40.0 s | 1.1 m 24.8 s | 1.1 m 17.4 s
```
- The place (23.2, -3.3) is another fault than the four: she gives up **by herself** after 6 s (`_road_end`, so her search ended with no cell nearer). The test's grid of 1 m finds a way there, hers of 1.5 m (SEEK_STEP_M) does not. Likely the gap is one that the coarser grid steps over. From the code, not traced.
- The four others still stand with their feelers at a wall when the 40 s are over. Not traced.
- The other two of the three old places come without the search too, so today only the first proves it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ride_pose | - | PASS | 33 | 2.5 | 0 | - | badc8601 |
| test_horse_ride | - | RED (exit 1) | 39 | 2.5 | 0 | - | badc8601 |
| test_whistle_town | --fixed-fps 60 | RED (exit 2) | 830 | 3.7 | 0 | 1414 | badc8601 |

test_horse_ride, the failing lines:
```
  [FAIL] CALL :: called from 60 m she comes within call_arrive_m in under 15 s over the ground — 20.0 s, 10.50 m off, refusals { &"slope": 16 }
SUMMARY 86/87
```

test_whistle_town, the failing lines:
```
  [FAIL] COMES :: every whistle with a way brings her -- 60 whistles, 0 without any way for a horse, 5 she did not come to, the longest of the others 32.2 s
  [FAIL] ROUND :: from where she gave up before she comes now -- 17.2 m 6.4 s; 1.1 m 12.6 s; 1.3 m 18.3 s; 17.2 m 40.0 s; 1.1 m 24.8 s; 1.1 m 17.4 s; 
```
