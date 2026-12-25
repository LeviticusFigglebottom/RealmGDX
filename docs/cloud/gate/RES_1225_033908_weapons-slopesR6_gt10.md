# Result 1225_033908_weapons-slopesR6_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-living-waters @ dea499f4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 03:40 UTC: test_river_fall, test_old_jetty.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | dea499f4 | **FAIL** rc=1 | 112 | 3.5 | 0 |

**test_river_fall** @ dea499f4 (rc=1, 112 s)
```
FAIL O in Belorgard's upper channel 3017 places, 58 of them told another height
FAIL O 101559 places in the river: the pager's height is the sheet's at all but 58 (worst 0.0853 m)
SUMMARY test_river_fall: 15 checks, 2 failed
```
