# Result 1225_024650_weapons-slopesR1_gt4 (final)
- branch: claude/prod-living-waters; run on f3a3ff8a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 2 not green; SCRIPT ERROR 0

**test_river_fall, 12 of 13: the river goes down evenly but for a rest.** F: 13 low faces are left on 4 pages (1 fall on them) across 381836 corners, the deepest 0.163 m down over one quad; made from the cells' own levels it would be 1425. The other rows are green: both sheets meet at every border to 0.0000 m, the swimmer's height is the drawn one at 98542 places (worst 7 mm), no edge hangs over lower ground beyond what is allowed. The test does not print where the 13 stand; a line with their places would show whether they are at the fall or at a page's edge.

**test_we_water_unit: three rows P are new with this branch; the older red H (a way in for her at 1.0) is green here.** P at 0.0, 0.5 and 1.0: the rule and the picture agree at some 21000 half metres each but for the same 2, which they put at another level; at 1.0 the sheet has 31 edges over lower ground besides (none at 0.0 and 0.5). So the even fall leaves two spots where the rule still tells the old step, and at high water the sheet hangs over in places.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_river_fall | - | RED (exit 1) | 74 | 3.4 | 0 | - | f3a3ff8a |
| test_water | - | PASS | 46 | 3.3 | 0 | - | f3a3ff8a |
| test_water_query_wired | - | PASS | 37 | 2.6 | 0 | - | f3a3ff8a |
| test_we_water_unit | - | RED (exit 1) | 110 | 3.3 | 0 | - | f3a3ff8a |
| test_horse_river | - | PASS | 82 | 3.8 | 0 | 1414 | f3a3ff8a |

test_river_fall, the failing lines:
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (16169 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```

test_we_water_unit, the failing lines:
```
FAIL P river at 0.0: 20817 half metres of water in both; only the rule 0, only the picture 0, at another level 2; edges over lower ground 0
FAIL P river at 0.5: 21579 half metres of water in both; only the rule 0, only the picture 0, at another level 2; edges over lower ground 0
FAIL P river at 1.0: 21948 half metres of water in both; only the rule 0, only the picture 0, at another level 2; edges over lower ground 31
```
