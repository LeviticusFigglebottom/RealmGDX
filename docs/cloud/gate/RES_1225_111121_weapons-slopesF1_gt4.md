# Result 1225_111121_weapons-slopesF1_gt4 (final)
- branch: claude/prod-living-waters; run on 5e97c725; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 0 not green; SCRIPT ERROR 0

**All five green, and test_old_jetty for the first time whole: in plate too he comes out from under the boards** (both J2 rows at 45 kg were red on 4e18eaf3c and 4507ce3b2).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_post_rail | - | PASS | 111 | 3.7 | 0 | - | 5e97c725 |
| test_river_fall | - | PASS | 142 | 3.7 | 0 | - | 5e97c725 |
| test_region_callers | - | PASS | 123 | 3.7 | 0 | - | 5e97c725 |
| test_we_water_unit | - | PASS | 149 | 3.6 | 0 | - | 5e97c725 |
| test_old_jetty | --fixed-fps 60 | PASS | 338 | 3.9 | 0 | 1414 | 5e97c725 |
