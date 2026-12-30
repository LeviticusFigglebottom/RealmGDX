# Result 1230_124538_worldgen_gt11b (whole, 13:07 UTC, by GT11's second session)
- branch: claude/prod-country-b11-mend @ d04094e8c4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **12 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:47 UTC: **point 4 whole** (country_sums, seeds 1, 6, 9 and 11, numbers 0 to 2, old side 7d0542fe) and **point 3** (test_village_ground: default, seed=1, 2, 3). What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| country_sums~A_seed1 | 7d0542febb | pass | 123 | 3.2 | 0 | 0 | 2 |
| test_village_ground~default | d04094e8c4 | pass | 103 | 3.3 | 0 | 0 | 2 |
| country_sums~A_seed11 | 7d0542febb | pass | 132 | 3.2 | 0 | 0 | 2 |
| country_sums~A_seed6 | 7d0542febb | pass | 145 | 3.2 | 0 | 0 | 2 |
| country_sums~A_seed9 | 7d0542febb | pass | 146 | 3.2 | 0 | 0 | 2 |
| country_sums~B_seed6 | d04094e8c4 | pass | 121 | 3.2 | 0 | 0 | 2 |
| country_sums~B_seed11 | d04094e8c4 | pass | 124 | 3.2 | 0 | 0 | 2 |
| country_sums~B_seed1 | d04094e8c4 | pass | 126 | 3.2 | 0 | 0 | 2 |
| test_village_ground~seed1 | d04094e8c4 | pass | 104 | 3.3 | 0 | 0 | 2 |
| test_village_ground~seed2 | d04094e8c4 | pass | 104 | 3.3 | 0 | 0 | 2 |
| country_sums~B_seed9 | d04094e8c4 | pass | 132 | 3.2 | 0 | 0 | 2 |
| test_village_ground~seed3 | d04094e8c4 | pass | 117 | 3.4 | 0 | 0 | 2 |

### country_sums~A_seed1, run 1: the lines asked for (6)
```
LAID s1 r0: 2702 ms, 57 files read
DONE s1 r0: 3 places, 114 sites, 0 pages, 2431 sums
LAID s1 r1: 5809 ms, 48 files read
DONE s1 r1: 6 places, 240 sites, 0 pages, 5031 sums
LAID s1 r2: 3064 ms, 10 files read
DONE s1 r2: 3 places, 125 sites, 0 pages, 2631 sums
```

### country_sums~A_seed11, run 1: the lines asked for (6)
```
LAID s11 r0: 1836 ms, 59 files read
DONE s11 r0: 3 places, 75 sites, 0 pages, 1649 sums
LAID s11 r1: 6021 ms, 54 files read
DONE s11 r1: 13 places, 307 sites, 0 pages, 6664 sums
LAID s11 r2: 1943 ms, 8 files read
DONE s11 r2: 3 places, 90 sites, 0 pages, 1933 sums
```

### country_sums~A_seed6, run 1: the lines asked for (6)
```
LAID s6 r0: 1546 ms, 60 files read
DONE s6 r0: 3 places, 74 sites, 0 pages, 1632 sums
LAID s6 r1: 7894 ms, 57 files read
DONE s6 r1: 10 places, 292 sites, 0 pages, 6232 sums
LAID s6 r2: 1698 ms, 13 files read
DONE s6 r2: 3 places, 87 sites, 0 pages, 1869 sums
```

### country_sums~A_seed9, run 1: the lines asked for (6)
```
LAID s9 r0: 2222 ms, 62 files read
DONE s9 r0: 3 places, 96 sites, 0 pages, 2066 sums
LAID s9 r1: 8339 ms, 51 files read
DONE s9 r1: 9 places, 299 sites, 0 pages, 6316 sums
LAID s9 r2: 1988 ms, 12 files read
DONE s9 r2: 3 places, 106 sites, 0 pages, 2242 sums
```

### country_sums~B_seed6, run 1: the lines asked for (6)
```
LAID s6 r0: 1053 ms, 60 files read
DONE s6 r0: 3 places, 74 sites, 0 pages, 1632 sums
LAID s6 r1: 5658 ms, 57 files read
DONE s6 r1: 10 places, 292 sites, 0 pages, 6232 sums
LAID s6 r2: 1457 ms, 13 files read
DONE s6 r2: 3 places, 87 sites, 0 pages, 1869 sums
```

### country_sums~B_seed11, run 1: the lines asked for (6)
```
LAID s11 r0: 1160 ms, 59 files read
DONE s11 r0: 3 places, 75 sites, 0 pages, 1649 sums
LAID s11 r1: 5390 ms, 54 files read
DONE s11 r1: 13 places, 307 sites, 0 pages, 6664 sums
LAID s11 r2: 1598 ms, 8 files read
DONE s11 r2: 3 places, 90 sites, 0 pages, 1933 sums
```

### country_sums~B_seed1, run 1: the lines asked for (6)
```
LAID s1 r0: 2669 ms, 57 files read
DONE s1 r0: 3 places, 114 sites, 0 pages, 2431 sums
LAID s1 r1: 5659 ms, 48 files read
DONE s1 r1: 6 places, 240 sites, 0 pages, 5031 sums
LAID s1 r2: 3258 ms, 10 files read
DONE s1 r2: 3 places, 125 sites, 0 pages, 2631 sums
```

### country_sums~B_seed9, run 1: the lines asked for (6)
```
LAID s9 r0: 2017 ms, 62 files read
DONE s9 r0: 3 places, 96 sites, 0 pages, 2066 sums
LAID s9 r1: 6159 ms, 51 files read
DONE s9 r1: 9 places, 299 sites, 0 pages, 6316 sums
LAID s9 r2: 1900 ms, 12 files read
DONE s9 r2: 3 places, 106 sites, 0 pages, 2242 sums
```

**Point 4: the old journeys are the same, bit for bit.** pages=0 ground=3 on both sides, A = 7d0542fe, B = d04094e8. 40696 sums on each side, 0 differing, none only on A, none only on B.

| seed | number | sums on A | sums on B | differing or only on A | only on B |
|---|---|---|---|---|---|
| 1 | 0 | 2431 | 2431 | 0 | 0 |
| 1 | 1 | 5031 | 5031 | 0 | 0 |
| 1 | 2 | 2631 | 2631 | 0 | 0 |
| 6 | 0 | 1632 | 1632 | 0 | 0 |
| 6 | 1 | 6232 | 6232 | 0 | 0 |
| 6 | 2 | 1869 | 1869 | 0 | 0 |
| 9 | 0 | 2066 | 2066 | 0 | 0 |
| 9 | 1 | 6316 | 6316 | 0 | 0 |
| 9 | 2 | 2242 | 2242 | 0 | 0 |
| 11 | 0 | 1649 | 1649 | 0 | 0 |
| 11 | 1 | 6664 | 6664 | 0 | 0 |
| 11 | 2 | 1933 | 1933 | 0 | 0 |
