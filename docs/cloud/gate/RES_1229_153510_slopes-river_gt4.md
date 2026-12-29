# Result 1229_153510_slopes-river_gt4 (final)
- branch: claude/prod-living-waters; run on 8f9047e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**test_region_callers, 18 of 19, the red row is the one of 25 December** (RES_1225_203822_weapons-slopesZ1_gt5, same sha, same figures; GT7 has the same today). All 56 points are on the two rims of the channel (x -77.4 and -84.9 to -87.9).
**Where they come from, shown by a copy** (last row; red as expected, it is no verdict): the test's `_drawn` leaves out quads whose colour alpha is under 0.5, the "wet shore" (test_region_callers.gd:227). With that filter taken out the 56 are gone (0 changed), and 107 points of wet shore stand in the sheet instead, all 107 answered otherwise than drawn. So the 56 lie in the drawn wet shore: the test calls it dry, the game answers water at 56 of its 107 points. One of the two has to give: the game says dry there, or the test lets the wet shore be either.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_callers | - | RED (exit 1) | 229 | 3.7 | 0 | - | 8f9047e5 |
| a copy that counts the wet shore as drawn water (trial) | - | RED (exit 1) | 243 | 3.7 | 0 | - | 8f9047e5 |

test_region_callers, the failing lines:
```
FAIL at 3641 points of Belorgard's north-west quarter: 284 lie in the reach's water and answer its surface (0 wrong; 124 of them too deep to walk now), the other 3357 answer as with the region off (56 changed)
```

a copy that counts the wet shore as drawn water (trial), the failing lines:
```
FAIL at 3641 points of Belorgard's north-west quarter: 391 lie in the reach's water and answer its surface (107 wrong; 124 of them too deep to walk now), the other 3250 answer as with the region off (0 changed)
```

a copy that counts the wet shore as drawn water (trial), the lines asked for:
```
FAIL at 3641 points of Belorgard's north-west quarter: 391 lie in the reach's water and answer its surface (107 wrong; 124 of them too deep to walk now), the other 3250 answer as with the region off (0 changed)
```
