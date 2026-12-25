# Result 1225_024650_weapons-slopesR1_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-living-waters @ f3a3ff8a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 02:52 UTC: test_far_water, test_region_callers, test_every_script_loads, test_region_pages** (seen.py: RUN, all four).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_far_water | f3a3ff8a | pass | 130 | 2.6 | 0 |
| test_region_callers | f3a3ff8a | **FAIL** rc=1 | 109 | 3.8 | 0 |
| test_every_script_loads | f3a3ff8a | pass | 173 | 2.8 | 0 |
| test_region_callers (parent) | 79bcccee | pass | 76 | 3.8 | 0 |

**test_region_callers** @ f3a3ff8a (rc=1, 109 s)
```
FAIL down Belorgard's upper channel query_water_y is the drawn surface at 10 stations from the border to the lip (9 differ): 18.95, 17.38, 15.22, 13.29, 12.71, 12.70, 12.61, 12.45, 12.30, 11.95
FAIL a foot on the bed of Belorgard's upper channel is in water to the swimmer, to footfalls and splashes (8 of 10 stations dry)
FAIL at 3641 points of Belorgard's north-west quarter: 406 lie in the reach's water and answer its surface (349 wrong; 250 of them too deep to walk now), the other 3235 answer as with the region off (0 changed)
18 checks, 3 failed
```
