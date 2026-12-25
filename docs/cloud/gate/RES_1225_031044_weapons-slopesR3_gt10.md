# Result 1225_031044_weapons-slopesR3_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 24d707b1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 03:16 UTC: test_river_fall, test_we_water_unit, test_water.** (test_every_script_loads is another runner's.) What is not named here is free.

**test_river_fall, 12 of 13: the same 13 low faces at the same places, to the digit, as on f19aa4c9** (RES_1225_030007_weapons-slopesR2_gt10.md has the list). So this commit's word on rapids has not reached Belorgard's upper channel, x -88 to -76, z -246 to -176, where the cells still have the old levels (18.95 above, -1.60 at the lip).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 24d707b1 | **FAIL** rc=1 | 135 | 3.5 | 0 |
| test_we_water_unit | 24d707b1 | pass | 163 | 3.5 | 0 |
| test_water | 24d707b1 | pass | 58 | 3.4 | 0 |

**test_river_fall** @ 24d707b1 (rc=1, 135 s)
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (29799 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```
