# Result 1230_131949_worldgen_gt11b (whole, 13:30 UTC, by GT11's second session)
- branch: claude/prod-country-b11-mend @ 169f771489; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **5 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:24 UTC: **point 4** (seeds 1 and 9; the old side's sums stand here from 1230_124538) and **point 5** (test_village_ground default and seed=2, test_journey_countries SEEDS=6,9). Points 1, 2 and 3 are free. Point 1 I cannot do: it wants a .json laid on the hub, and I may push only RES_*.md and my own status page there.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| country_sums~B_seed1 | 169f771489 | pass | 118 | 3.2 | 0 | 0 | 2 |
| country_sums~B_seed9 | 169f771489 | pass | 126 | 3.2 | 0 | 0 | 2 |
| test_village_ground~default | 169f771489 | pass | 97 | 3.3 | 0 | 0 | 2 |
| test_village_ground~seed2 | 169f771489 | pass | 92 | 3.3 | 0 | 0 | 2 |
| test_journey_countries~seeds6,9 | 169f771489 | pass | 139 | 3.2 | 0 | 0 | 2 |

### country_sums~B_seed1, run 1: the lines asked for (6)
```
LAID s1 r0: 2688 ms, 57 files read
DONE s1 r0: 3 places, 114 sites, 0 pages, 2431 sums
LAID s1 r1: 6796 ms, 48 files read
DONE s1 r1: 6 places, 240 sites, 0 pages, 5031 sums
LAID s1 r2: 2993 ms, 10 files read
DONE s1 r2: 3 places, 125 sites, 0 pages, 2631 sums
```

### country_sums~B_seed9, run 1: the lines asked for (6)
```
LAID s9 r0: 2092 ms, 62 files read
DONE s9 r0: 3 places, 96 sites, 0 pages, 2066 sums
LAID s9 r1: 5993 ms, 51 files read
DONE s9 r1: 9 places, 299 sites, 0 pages, 6316 sums
LAID s9 r2: 1988 ms, 12 files read
DONE s9 r2: 3 places, 106 sites, 0 pages, 2242 sums
```

### test_journey_countries~seeds6,9, run 1: the lines asked for (6)
```
ok   JC1 seed 6, country 3: 3 places, 0 faults []
ok   JC1 seed 9, country 3: 3 places, 0 faults []
ok   JC2 planted: a thing of the square in the street
ok   JC2 planted: a well taken away
ok   JC2 planted: the plot of settlement_hamlet_1_b2 stripped
ok   JC2 planted: no name board
```

**Point 4** (pages=0 ground=3, numbers 0 to 2; A = 7d0542fe, B = 169f7714): 20717 sums on A, 20717 on B; **0 differing**.

| journey | on A | on B | differing | only A | only B |
|---|---|---|---|---|---|
| s1 r0 | 2431 | 2431 | 0 | 0 | 0 |
| s1 r1 | 5031 | 5031 | 0 | 0 | 0 |
| s1 r2 | 2631 | 2631 | 0 | 0 | 0 |
| s9 r0 | 2066 | 2066 | 0 | 0 | 0 |
| s9 r1 | 6316 | 6316 | 0 | 0 | 0 |
| s9 r2 | 2242 | 2242 | 0 | 0 | 0 |
