# Result idle_0102_map-pins_gt4 (part, 12:28 UTC, 5 to come)
- branch: claude/cloud-gt4-map-pins; run on mappins; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

Idle work of GT4: the map's pins (RES_0101_idle_sk-after-sweep_gt4, test_region_places), the second half of the cure.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_places | - | PASS | 268 | 5.3 | 0 | 2 | mappins |

To come: test_map_truth, test_map_country, test_map_wide, test_map_stall, the new rows without the second half
