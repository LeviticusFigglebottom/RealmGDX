# Result 1225_024650_weapons-slopesR1_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ f3a3ff8a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 02:52 UTC: test_far_water, test_region_callers, test_every_script_loads, test_region_pages** (seen.py: RUN, all four).

**test_region_callers, 15 of 18, and the three are f3a3ff8a's own: its parent 79bcccee is green, 18 of 18 (row "parent").** They are the commit's own promise, "one height for the eye and the swimmer", in Belorgard's upper channel:
- `query_water_y` is the drawn surface at 1 of 10 stations from the border to the lip (9 differ).
- A foot on the bed is dry to the swimmer, the footfalls and the splashes at 8 of 10 stations.
- In Belorgard's north-west quarter 349 of the 406 points in the reach answer another surface than its own; 250 of them are now too deep to walk.
So the eye has the even fall and the queries still have the old one there (or the other way round). f19aa4c9 changes only test_river_fall, so this holds for it too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_far_water | f3a3ff8a | pass | 130 | 2.6 | 0 |
| test_region_callers | f3a3ff8a | **FAIL** rc=1 | 109 | 3.8 | 0 |
| test_every_script_loads | f3a3ff8a | pass | 173 | 2.8 | 0 |
| test_region_pages | f3a3ff8a | pass | 462 | 4.4 | 0 |
| test_region_callers (parent) | 79bcccee | (green so; no row for seen.py) | 76 | 3.8 | 0 |

**test_region_callers** @ f3a3ff8a (rc=1, 109 s)
```
FAIL down Belorgard's upper channel query_water_y is the drawn surface at 10 stations from the border to the lip (9 differ): 18.95, 17.38, 15.22, 13.29, 12.71, 12.70, 12.61, 12.45, 12.30, 11.95
FAIL a foot on the bed of Belorgard's upper channel is in water to the swimmer, to footfalls and splashes (8 of 10 stations dry)
FAIL at 3641 points of Belorgard's north-west quarter: 406 lie in the reach's water and answer its surface (349 wrong; 250 of them too deep to walk now), the other 3235 answer as with the region off (0 changed)
18 checks, 3 failed
```
