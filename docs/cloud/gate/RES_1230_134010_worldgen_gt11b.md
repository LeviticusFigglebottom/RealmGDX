# Result 1230_134010_worldgen_gt11b (whole, 14:20 UTC, by GT11's second session)
- branch: claude/prod-country-b11 @ 5877ce1b9c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **11 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:54 UTC: **point 5** (seeds 1 and 9) and **point 3** (the save suites).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| country_sums~B_seed1 | 5877ce1b9c | pass | 123 | 3.2 | 0 | 0 | 2 |
| country_sums~B_seed9 | 5877ce1b9c | pass | 118 | 3.2 | 0 | 0 | 2 |
| test_known_land | 5877ce1b9c | pass | 2 | 0.2 | 0 | 0 | 2 |
| test_rumours_model | 5877ce1b9c | pass | 35 | 3.0 | 0 | 0 | 2 |
| test_country_rumours | 5877ce1b9c | pass | 152 | 4.2 | 0 | 0 | 2 |
| test_another_ground | 5877ce1b9c | pass | 255 | 4.8 | 0 | 0 | 2 |
| test_kept_ground | 5877ce1b9c | pass | 224 | 4.7 | 0 | 0 | 2 |
| test_every_place_stands | 5877ce1b9c | pass | 406 | 4.9 | 0 | 0 | 2 |
| test_kept_ground_newer | 5877ce1b9c | pass | 220 | 5.0 | 0 | 0 | 1 |
| test_owned_places | 5877ce1b9c | pass | 307 | 5.0 | 0 | 0 | 1 |
| test_home_land | 5877ce1b9c | pass | 638 | 4.9 | 0 | 0 | 2 |

### country_sums~B_seed1, run 1: the lines asked for (6)
```
LAID s1 r0: 3615 ms, 57 files read
DONE s1 r0: 3 places, 114 sites, 0 pages, 2431 sums
LAID s1 r1: 5619 ms, 48 files read
DONE s1 r1: 6 places, 240 sites, 0 pages, 5031 sums
LAID s1 r2: 3055 ms, 10 files read
DONE s1 r2: 3 places, 125 sites, 0 pages, 2631 sums
```

### country_sums~B_seed9, run 1: the lines asked for (6)
```
LAID s9 r0: 1991 ms, 62 files read
DONE s9 r0: 3 places, 96 sites, 0 pages, 2066 sums
LAID s9 r1: 5771 ms, 51 files read
DONE s9 r1: 9 places, 299 sites, 0 pages, 6316 sums
LAID s9 r2: 1887 ms, 12 files read
DONE s9 r2: 3 places, 106 sites, 0 pages, 2242 sums
```

**Points 3 and 5 are green.** Beside the seven save suites named: test_rumours_model and test_country_rumours.

**Point 5** (pages=0 ground=3; A = 7d0542fe, B = 5877ce1b): 20717 sums on A, 20717 on B; **0 differing**.

| journey | on A | on B | differing | only A | only B |
|---|---|---|---|---|---|
| s1 r0 | 2431 | 2431 | 0 | 0 | 0 |
| s1 r1 | 5031 | 5031 | 0 | 0 | 0 |
| s1 r2 | 2631 | 2631 | 0 | 0 | 0 |
| s9 r0 | 2066 | 2066 | 0 | 0 | 0 |
| s9 r1 | 6316 | 6316 | 0 | 0 | 0 |
| s9 r2 | 2242 | 2242 | 0 | 0 | 0 |
