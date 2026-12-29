# Result 1229_153510_slopes-river_gt4 (final)
- branch: claude/prod-living-waters; run on 8f9047e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_callers | - | RED (exit 1) | 229 | 3.7 | 0 | - | 8f9047e5 |

test_region_callers, the failing lines:
```
FAIL at 3641 points of Belorgard's north-west quarter: 284 lie in the reach's water and answer its surface (0 wrong; 124 of them too deep to walk now), the other 3357 answer as with the region off (56 changed)
```
