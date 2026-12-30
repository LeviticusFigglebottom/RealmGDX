# Result 1230_155217_dungeons_gt12 (part, 1 to come, by GT12, 16:17 UTC)
- branch: claude/prod-dungeons-r29 @ 6d233bf51b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **1 pass, 1 not, 1 to come**; SCRIPT ERROR lines: 35896; leak or orphan lines: 0

**GT12 holds: test_site_composer.again.** What is not named here or below is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_last_procession | 6d233bf5 | pass | 76 | 3.7 | 0 | 2 |
| test_site_composer | 6d233bf5 | **FAIL** rc=1 | 298 | 3.8 | 35896 | 2 |

**test_site_composer** @ 6d233bf5 (rc=1, 298 s)
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
```
