# Result 1230_090204_worldgen_gt11b (part, 8 to come, 09:17 UTC, by GT11's second session)
- branch: claude/prod-country-b11 @ 7d0542febb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **5 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken: what is named here, of what nobody else had named at 09:06 UTC; the rest is free or others'. Of point 2 the sums of seed 1, A and B; of point 3 the last three; of point 4 the last seven named here.

Still to come: test_country_kept, test_quarters, test_region_callers~onA_a73f4df0, test_region_callers~on_ba0d5da3, test_region_plan, test_region_switch, test_settlement_dress, test_settlement_planner

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_homes_inside | 7d0542febb | pass | 100 | 3.2 | 0 | 0 | 2 |
| country_sums~A_seed1 | a73f4df054 | pass | 217 | 3.2 | 0 | 0 | 2 |
| test_place_works | 7d0542febb | pass | 113 | 3.1 | 0 | 0 | 2 |
| country_sums~B_seed1 | 7d0542febb | pass | 218 | 3.3 | 0 | 0 | 2 |
| test_post_rail | 7d0542febb | pass | 89 | 3.9 | 0 | 0 | 2 |
| test_region_callers | 7d0542febb | RED | 116 | 4.1 | 0 | 0 | 2 |

### test_region_callers, run 1: RED (exit 1)
```
FAIL at 3641 points of Belorgard's north-west quarter: 340 lie in the reach's water and answer its surface (285 wrong; 124 of them too deep to walk now), the other 3301 answer as with the region off (0 changed)
--- last lines
       material: same id 29.1%, same road / not-road class 100.0%
       field height span under 1 m x 1 m: mean 0.161, median 0.000, p95 0.500, p99 0.500, max 4.500 m
ok   design and field agree on 'on the road' at all but 0 of 93 road points
18 checks, 1 failed
```

### country_sums~A_seed1, run 1: the lines asked for (3)
```
LAID s1 r0: 2856 ms, 55 files read
LAID s1 r1: 6622 ms, 45 files read
LAID s1 r2: 3519 ms, 10 files read
```

### country_sums~B_seed1, run 1: the lines asked for (3)
```
LAID s1 r0: 2672 ms, 57 files read
LAID s1 r1: 6127 ms, 48 files read
LAID s1 r2: 3092 ms, 10 files read
```

**Point 2, seed 1, pages=1 (A = a73f4df0 with this commit's country_sums.gd copied in, as its header says; B = 7d0542fe with ground=3): the old countries are the same, bit for bit.**

| number | sums on A | sums on B | differing | only on B |
|---|---|---|---|---|
| 0 | 2461 | 2467 | 0 | 6 |
| 1 | 5229 | 5241 | 0 | 12 |
| 2 | 2670 | 2676 | 0 | 6 |

Every one of the 24 lines that only B has is a place's new `shape` or `own_houses`. Seed 6 is GT14's.
