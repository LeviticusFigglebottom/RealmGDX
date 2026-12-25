# Result 1225_024650_weapons-slopesR1_gt4 (part, 02:53 UTC, 2 to come)
- branch: claude/prod-living-waters; run on f3a3ff8a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**test_river_fall, 12 of 13: the river goes down evenly but for a rest.** F: 13 low faces are left on 4 pages (1 fall on them) across 381836 corners, the deepest 0.163 m down over one quad; made from the cells' own levels it would be 1425. The other rows are green: both sheets meet at every border to 0.0000 m, the swimmer's height is the drawn one at 98542 places (worst 7 mm), no edge hangs over lower ground beyond what is allowed. The test does not print where the 13 stand; a line with their places would show whether they are at the fall or at a page's edge.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_river_fall | - | RED (exit 1) | 74 | 3.4 | 0 | - | f3a3ff8a |
| test_water | - | PASS | 46 | 3.3 | 0 | - | f3a3ff8a |
| test_water_query_wired | - | PASS | 37 | 2.6 | 0 | - | f3a3ff8a |

test_river_fall, the failing lines:
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (16169 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```

To come: test_we_water_unit, test_horse_river
