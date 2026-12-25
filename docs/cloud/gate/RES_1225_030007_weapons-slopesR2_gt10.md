# Result 1225_030007_weapons-slopesR2_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ f19aa4c9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 03:04 UTC: test_river_fall.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | f19aa4c9 | **FAIL** rc=1 | 121 | 3.6 | 0 |

**test_river_fall** @ f19aa4c9 (rc=1, 121 s)
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (27361 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```
