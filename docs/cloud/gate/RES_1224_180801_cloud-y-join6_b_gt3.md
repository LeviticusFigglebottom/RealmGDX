# Result 1224_180801_cloud-y-join6_b_gt3 (final, 22:02 UTC, by GT3)
- branch: claude/cloud-y-join7 @ dfbac0b5d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Rows 12 to 16 of the list (n_week_e2e, grounded_props, ws7_economy, town_crisis_matters, town_crisis_unrest).

**test_n_week_e2e, 25 of 28: not the join's, next6 c1294f9b alone has three red rows too, and a second run on join7 the same three** (its lines are in the table's failing lines). From the log on join7:
- **quarry, 150 -> 86:** he earns 9 to 32 a day (17.9 on the mean) and a day costs him about 20, board and bed; the face "wants a day or two of weather" after one or two blocks, every day.
- **farm, 150 -> 90:** he earns 46 a day from the second day on, but the first day costs 106 (138 -> 32, "sow the strip with Moonleaf Herb") and the fifth and seventh are dear too.
- **hunt, a need at its worst (fatigue 100):** he comes home at 18.0 h and is refused, "no room", four nights of seven, and does not sleep. He earns well (150 -> 640).

**test_town_crisis_unrest: green, 7 of 7** (41 minutes with two others beside).

**test_town_crisis_matters (the burnt row): red in CM5, stopped by GT3 after it** (65 minutes gone, CM6 and CM7 build on it). CM0 to CM3 are green: the fire is lit, the side is taken on day 29896. He sleeps to day 29897, 7.0 h, and nothing is printed for 44 minutes; the row then comes on **day 29898**: Edda's Sundries asks nothing (paid -1) but says "All built up again. It went quicker than anyone promised", so the row was rebuilt before he had her answer. From the source: `_step` waits for her shop with `_wait_open`, at most 720 times 120 frames, and the long silence and the lost day fit that wait; so **either her shop does not open on the day after the fire, or the rebuilding takes less than two days now.** Not run a second time or on next6, for its length; with CT.

Seconds of runs between 21:25 UTC and the end of test_town_crisis_matters are too low (their clock stood still while that suite was given time); the verdicts are not touched.

3 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: test_grounded_props, test_n_week_e2e, test_n_week_e2e.on_next6_c1294f9b, test_n_week_e2e.run2, test_town_crisis_unrest, test_ws7_economy

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_grounded_props | PASS | 165 | 3.7 | 2 |
| test_n_week_e2e | **red** | 629 | 4.2 | 1 |
| test_n_week_e2e.on_next6_c1294f9b | **red** | 448 | 4.0 | 2 |
| test_n_week_e2e.run2 | **red** | 685 | 4.1 | 2 |
| test_town_crisis_matters | **red (stopped after CM5)** | 2672 | 4.5 | 2 |
| test_town_crisis_unrest | PASS | 2449 | 4.6 | 2 |
| test_ws7_economy | PASS | 214 | 3.9 | 2 |

test_n_week_e2e:
```
  [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 86
  [FAIL] WK04 :: no need at its worst -- { "hunger": 0.72, "thirst": 14.4, "fatigue": 100.0 }
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 90
```

test_n_week_e2e.on_next6_c1294f9b:
```
  [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 87
  [FAIL] WK04 :: no need at its worst -- { "hunger": 8.0, "thirst": 14.4, "fatigue": 100.0 }
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 77
```

test_n_week_e2e.run2:
```
  [FAIL] WK01 :: a week by 'quarry' leaves more than it began with -- 150 -> 86
  [FAIL] WK04 :: no need at its worst -- { "hunger": 0.0, "thirst": 14.4, "fatigue": 100.0 }
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 90
```

test_town_crisis_matters:
```
FAIL CM5 day 29898: Edda's Sundries asks something, and it costs the 8 it says  [paid -1; Edda of Evarbrook points with a thumb. You can smell the new wood from here. "All built up again. It went quicker than a]
```
