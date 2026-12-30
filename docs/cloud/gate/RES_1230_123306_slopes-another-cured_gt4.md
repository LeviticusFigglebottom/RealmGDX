# Result 1230_123306_slopes-another-cured_gt4 (final)
- branch: claude/prod-slopes-falls; run on 606c77eb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**There is no test_map_knowledge**, on this commit or any other branch here. In its place GT4 runs two of the suites that hold MapKnowledge: test_known_land and test_map_wide. Others that use it: test_map_rim, test_map_stall, test_known_land_journey, test_country_rumours.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_map_knowledge | 0 files of that name | RED (exit none: 0 files of that name) | 0 | 0 | 0 | - | 606c77eb |
| test_known_land | - | PASS | 3 | 0 | 0 | - | 606c77eb |
| test_map_wide | - | PASS | 6 | 0.2 | 0 | - | 606c77eb |
| test_another_ground | - | PASS | 380 | 4.9 | 0 | - | 606c77eb |

test_map_knowledge, the failing lines:
```
0 files of that name
```
