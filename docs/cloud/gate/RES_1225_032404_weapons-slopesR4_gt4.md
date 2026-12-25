# Result 1225_032404_weapons-slopesR4_gt4 (final)
- branch: claude/prod-living-waters; run on f1009be8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_river_fall, 11 of 14 on f1009be8.** Against the tries before (f3a3ff8a, f19aa4c9, 24d707b1):

| | R1 to R3 | R4 |
|---|---|---|
| F, low faces standing in the water | 13, deepest 0.163 m | **3, deepest 0.208 m** |
| O, places where the swimmer is told another height than the sheet's | 0 of 98542 | **214 of 101564, worst 0.060 m** |
| B, edges over ground a hand lower (allowed) | 7 | 36 |

Ten of the thirteen faces are gone. The new row says where the price is paid: all 214 places lie in Belorgard's upper channel (3022 asked there), with 29 edges over lower ground. So the drawn sheet of the upper channel falls evenly now and `the pager's height` there still tells the level before; six centimetres at most.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_callers | - | PASS | 78 | 3.7 | 0 | - | f1009be8 |
| test_river_fall | - | RED (exit 1) | 96 | 3.4 | 0 | - | f1009be8 |

test_river_fall, the failing lines:
```
FAIL O in Belorgard's upper channel 3022 places, 214 of them told another height; 29 edges over lower ground
FAIL F 4 pages, 1 falls on them: 3 low faces across 381932 corners of water; at most 0.208 m down over one quad (25603 ms)
FAIL O 101564 places in the river: the pager's height is the sheet's at all but 214 (worst 0.0595 m)
SUMMARY test_river_fall: 14 checks, 3 failed
```
