# Result 1225_032940_weapons-slopesR5_gt4 (final)
- branch: claude/prod-living-waters; run on 89d9a222; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_river_fall, 12 of 14 on 89d9a222: row F is green for the first time: no low face stands in the river any more** (13 on R1 to R3, 3 on R4). What is left is the height told to a swimmer:

| O | R3 | R4 | R5 |
|---|---|---|---|
| places told another height than the sheet's | 0 of 98542 | 214 of 101564 | **58 of 101559** |
| the worst | 7 mm | 60 mm | **85 mm** |

All 58 are again in Belorgard's upper channel (of 3017 asked), with 30 edges over lower ground there. Fewer than before but a little deeper; the test does not print where, a line with the places would help.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_river_fall | - | RED (exit 1) | 83 | 3.4 | 0 | - | 89d9a222 |

test_river_fall, the failing lines:
```
FAIL O in Belorgard's upper channel 3017 places, 58 of them told another height; 30 edges over lower ground
FAIL O 101559 places in the river: the pager's height is the sheet's at all but 58 (worst 0.0853 m)
SUMMARY test_river_fall: 14 checks, 2 failed
```
