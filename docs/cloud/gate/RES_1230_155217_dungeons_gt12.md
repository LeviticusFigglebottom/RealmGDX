# Result 1230_155217_dungeons_gt12 (complete, by GT12, 16:24 UTC)
- branch: claude/prod-dungeons-r29 @ 6d233bf51b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **1 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 35896; leak or orphan lines: 0


**test_site_composer:** 52 of 54 on 6d233bf51b, and SCRIPT ERRORs in site_great.gd:104 (`_ground`: a bool cast to Dictionary; from lay, site_shapes.gd:129). The lane has cured that on 9d4e9a2da8 (1230_162248), where GT4 runs it again; not repeated here. Red rows: CO2 made_bearers_fire_2 (L1 room 02, 36 of 64) and made_undermining_2 (L0 room 07, 62 of 64), a fight's room too tight.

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
