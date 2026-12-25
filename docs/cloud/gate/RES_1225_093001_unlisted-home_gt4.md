# Result 1225_093001_unlisted-home_gt4 (part, 09:45 UTC, 5 to come)
- branch: claude/cloud-z-batch9; run on e6a20152; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_home_roads_ridden | - | PASS | 109 | 3.6 | 0 | - | e6a20152 |
| test_home_plants | - | RED (exit 1) | 507 | 4.8 | 0 | 14140 | e6a20152 |

test_home_plants, the failing lines:
```
FAIL playtest-2026-12-23_slopes_f3: none in the way of anything (6011 looked at)
FAIL playtest-2026-12-23_slopes_f3, the thing in the tree: none in the way of anything (6010 looked at)
```

To come: test_home_land_climate, test_two_journeys, test_settlement_reasons, test_over_the_way, test_known_land_journey
