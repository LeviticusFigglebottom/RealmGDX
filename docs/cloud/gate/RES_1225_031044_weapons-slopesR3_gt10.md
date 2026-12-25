# Result 1225_031044_weapons-slopesR3_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-living-waters @ 24d707b1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 03:16 UTC: test_river_fall, test_we_water_unit, test_water.** (test_every_script_loads is another runner's.) What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 24d707b1 | **FAIL** rc=1 | 135 | 3.5 | 0 |

**test_river_fall** @ 24d707b1 (rc=1, 135 s)
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (29799 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```
