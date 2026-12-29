# Result 1229_222114_slopes-corner_gt6 (complete, by GT6)
- branch: claude/prod-slopes-r29 @ 20726702; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

taken by GT6: suites test_rock_in_country, test_rock_bars, test_horse_ride, test_horse_river, 22:28 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_rock_in_country | 20726702 | **FAIL** rc=1 | 217 | 4.6 | 0 |
| test_rock_bars | 20726702 | pass | 271 | 4.2 | 0 |
| test_horse_ride | 20726702 | pass | 40 | 3.0 | 0 |
| test_horse_river | 20726702 | pass | 128 | 4.3 | 0 |

**test_rock_in_country** @ 20726702 (rc=1, 217 s)
```
FAIL RC1 out of reach: (236.0, 10.12353, 368.0) of (236.0, 10.25831, 366.0) (238.0, 10.37588, 368.0) (236.0, 10.12353, 368.0), ground 13.78
FAIL RC1 7923 corners of beds within 60 m of the hill, 1 where no block can reach (0.90 m over the ground at the most, 3.66 m under it); planted, twice as high: 7877
test_rock_in_country: 1 FAILED
```
