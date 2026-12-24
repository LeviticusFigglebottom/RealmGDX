# Result 1224_180801_cloud-y-join6_b_gt3 (part, 3 to come, 21:35 UTC, by GT3)
- branch: claude/cloud-y-join7 @ dfbac0b5d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Rows 12 to 16 of the list (n_week_e2e, grounded_props, ws7_economy, town_crisis_matters, town_crisis_unrest).

**test_n_week_e2e, 25 of 28 in the first run; a second run and one on next6 c1294f9b are on their way.** From its own log:
- **quarry, 150 -> 86:** he earns 9 to 32 a day (17.9 on the mean) and a day costs him about 20, board and bed; the face "wants a day or two of weather" after one or two blocks, every day.
- **farm, 150 -> 90:** he earns 46 a day from the second day on, but the first day costs 106 (138 -> 32, "sow the strip with Moonleaf Herb") and the fifth and seventh are dear too.
- **hunt, a need at its worst (fatigue 100):** he comes home at 18.0 h and is refused, "no room", four nights of seven, and does not sleep. He earns well (150 -> 640).

Seconds of runs between 21:25 UTC and the end of test_town_crisis_matters are too low (their clock stood still while that suite was given time); the verdicts are not touched.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_grounded_props, test_n_week_e2e, test_town_crisis_unrest, test_ws7_economy

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_grounded_props | PASS | 165 | 3.7 | 2 |
| test_n_week_e2e | **red** | 629 | 4.2 | 1 |
| test_town_crisis_unrest | PASS | 2449 | 4.6 | 2 |
| test_ws7_economy | PASS | 214 | 3.9 | 2 |

test_n_week_e2e:
```
  [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 86
  [FAIL] WK04 :: no need at its worst -- { "hunger": 0.72, "thirst": 14.4, "fatigue": 100.0 }
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 90
```
