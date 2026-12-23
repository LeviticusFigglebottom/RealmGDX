# Result 1223_155108_look-map-b (part, 16:08 UTC)
- branch: claude/prod-ui-compass-one @ 1565df36; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 1 red; SCRIPT ERROR 0

**test_overhaul_p1_ui_detox 19 of 20: old, not this branch's.** "Vitals auto-fade cleanly (calm=0.75 -> combat=1.00 -> calm=0.75)": red with the same line on the base 6fe9ba0c (GT8, 1223_152642_look-map).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_atlas_sheet | - | PASS | 38 | 2.3 | 0 | - | 1565df36 |
| test_compass_goal | - | PASS | 79 | 3.5 | 0 | 122 | 1565df36 |
| test_at_ease | --fixed-fps 60 | PASS | 186 | 2.1 | 0 | - | 1565df36 |
| test_mouse_capture_modals | - | PASS | 86 | 3.1 | 0 | 122 | 1565df36 |
| test_controls_remap_journey | - | PASS | 114 | 3.2 | 0 | 122 | 1565df36 |
| test_overhaul_p1_ui_detox | - | RED (exit 1) | 39 | 2.1 | 0 | - | 1565df36 |
| test_playable_wave4_wiring | - | PASS | 116 | 3.2 | 0 | 122 | 1565df36 |

test_overhaul_p1_ui_detox, the failing lines:
```
ERROR:   [FAIL][HUD] Vitals auto-fade cleanly (calm=0.75 -> combat=1.00 -> calm=0.75)
  [FAIL][HUD] Vitals auto-fade cleanly (calm=0.75 -> combat=1.00 -> calm=0.75)
```

To come: test_pad_first_hour, test_player_screens, test_region_places, test_ten_screens_host, test_wave7_valley_stations, test_ws7_economy, test_z_first_hour, test_z_one_on_the_way, test_living_valley_integrated, test_map_truth, test_playable_wave5_integrated
