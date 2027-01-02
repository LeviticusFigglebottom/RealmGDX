# Result idle_0102_map-pins_gt4 (part, 12:29 UTC, 3 to come)
- branch: claude/cloud-gt4-map-pins; run on mappins; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

Idle work of GT4: the map's pins (RES_0101_idle_sk-after-sweep_gt4, test_region_places), the second half of the cure.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_places | - | PASS | 268 | 5.3 | 0 | 2 | mappins |
| test_map_truth | - | RED (exit 1) | 271 | 5.3 | 0 | - | mappins |
| test_map_wide | - | PASS | 3 | 0 | 0 | - | mappins |

test_map_truth, the failing lines:
```
CHECK FAIL MT5: no name of a place he has not found, no pin nobody set [[], ["A Bed for the Night", "The Sunken Flagon"]]
CHECK FAIL MT7: a click chooses the Flagon 
```

To come: test_map_country, test_map_stall, the new rows without the second half
