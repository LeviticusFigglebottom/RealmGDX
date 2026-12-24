# Result 1224_215139_country-map_gt4 (final)
- branch: claude/prod-ui-country-map; run on 1a506f24; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_wild_places_journey WJ11 (the den) is not this branch: GT7 found it red on the trunk too (24 Dec, 18:11 UTC), and Y has mended it on its own branch. Everything else of it is green.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_signs | - | PASS | 38 | 2.4 | 0 | - | 1a506f24 |
| test_wild_places_journey | - | RED (exit 1) | 260 | 3.8 | 0 | 371 | 1a506f24 |
| test_place_book | - | PASS | 295 | 4.0 | 0 | 371 | 1a506f24 |
| test_rumours_journey | - | PASS | 266 | 3.9 | 0 | 371 | 1a506f24 |

test_wild_places_journey, the failing lines:
```
FAIL WJ11 at the den: scout it, drive the pack off, and the roads are quiet of it  [[] |  | ]
WILD PLACES JOURNEY: 12/13 passed
```
