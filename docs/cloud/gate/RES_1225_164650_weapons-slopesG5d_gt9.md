# Result 1225_164650_weapons-slopesG5d_gt9 (complete, by GT9)
- branch: claude/prod-living-waters @ 2d853e76; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 16:54 UTC: test_river_fall, test_we_water_unit.** What is not named here is free.

**Nearly mended, one place left in both suites** (look-walls 8a9371fd had 36 and 5 to 7): one of 101201 places in the river is told another height, 0.1172 m off, and one half metre stands at another level at each of the three stages. Unchanged: 27 low faces on 4 pages, 0.759 m at the most over one quad (places in the line below); 28 edges over lower ground at stage 1.0; and the plant H does not bite.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 2d853e76 | **FAIL** rc=1 | 128 | 4.0 | 0 |
| test_we_water_unit | 2d853e76 | **FAIL** rc=1 | 159 | 3.8 | 0 |

**test_river_fall** @ 2d853e76 (rc=1, 128 s)
```
FAIL F 4 pages, 1 falls on them: 27 low faces across 382416 corners of water; at most 0.759 m down over one quad (20041 ms): (-86.25, -249.00) to S 17.50..17.71; ground 17.57, beyond 17.50; edge -1.15, beyond -1.15; (-77.25, -261.50) to S 18.78..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-77.50, -261.75) to W 18.85..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -1.15; (-76.75, -261.50) to S 18.77..19.05; ground 18.00, beyond 18.00; edge -0.15, beyond -0.15; (-83.50, -261.25) to E 18.84..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -4.15; (-84.00, -261.25) to
FAIL O 101201 places in the river: the pager's height is the sheet's at all but 1 (worst 0.1172 m)
SUMMARY test_river_fall: 16 checks, 2 failed
```

**test_we_water_unit** @ 2d853e76 (rc=1, 159 s)
```
FAIL P river at 0.0: 20808 half metres of water in both; only the rule 0, only the picture 0, at another level 1; edges over lower ground 0
FAIL P river at 0.5: 21644 half metres of water in both; only the rule 0, only the picture 0, at another level 1; edges over lower ground 0
FAIL P river at 1.0: 22101 half metres of water in both; only the rule 0, only the picture 0, at another level 1; edges over lower ground 28
FAIL H (fault) with a cell before her that she never asked about she slipped through at 0
```
