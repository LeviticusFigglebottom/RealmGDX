# Result 1225_031044_weapons-slopesR3 (complete, by GT6)
- branch: claude/prod-living-waters @ 24d707b1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 03:11 UTC.

**test_river_fall, 12 of 13: row F is as it was on R2** (f19aa4c9, GT10): 13 low faces across 381836 corners of water, at most 0.163 m down over one quad, the same numbers. So this commit ("a rapid is no row of steps either") does not reach them. The river joins Belorgard and its pages to 0.0000 m, and the pager's height is the sheet's.

The other three suites are green: every script loads, we_water_unit, water.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 24d707b1 | **FAIL** rc=1 | 76 | 3.5 | 0 |
| test_we_water_unit | 24d707b1 | pass | 118 | 3.4 | 0 |
| test_every_script_loads | 24d707b1 | pass | 140 | 2.8 | 0 |
| test_water | 24d707b1 | pass | 46 | 3.4 | 0 |

**test_river_fall** @ 24d707b1 (rc=1, 76 s)
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (19088 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```
