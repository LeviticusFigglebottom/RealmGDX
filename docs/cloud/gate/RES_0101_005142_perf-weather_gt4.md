# Result 0101_005142_perf-weather_gt4 (FINAL)
- branch: claude/prod-perf-card-p4; run on fd582e65; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 6 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_we_open_sky | - | PASS | 60 | 3.2 | 0 | - | fd582e65 |
| test_we_settlement_sky | - | PASS | 136 | 3.6 | 0 | - | fd582e65 |
| test_we_land_snow | - | PASS | 61 | 3.2 | 0 | - | fd582e65 |
| test_we_hamlet_sky | - | PASS | 145 | 3.3 | 0 | - | fd582e65 |
| test_we_underfoot | - | PASS | 246 | 4.5 | 0 | - | fd582e65 |
| test_we_road_ahead | - | PASS | 370 | 4.6 | 0 | - | fd582e65 |
