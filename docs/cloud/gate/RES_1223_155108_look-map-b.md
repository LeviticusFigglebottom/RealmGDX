# Result 1223_155108_look-map-b (final)
- branch: claude/prod-ui-compass-one @ 1565df36; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 16 pass, 2 red; SCRIPT ERROR 0

**Final on 1565df36: 16 of 18 green, test_ten_screens_host among them (red on 832dc3fa). Red: test_map_truth, one row, new and seen by the player (the page does not say where he stands), and test_overhaul_p1_ui_detox, one old row.**

**test_overhaul_p1_ui_detox 19 of 20: old, not this branch's.** "Vitals auto-fade cleanly (calm=0.75 -> combat=1.00 -> calm=0.75)": red with the same line on the base 6fe9ba0c (GT8, 1223_152642_look-map).

**test_map_truth 19 of 20, and this one is new and the player sees it: the opened map does not say where he stands.** MT1 "it says first where he stands": the words are right ("Belorgard. 20 paces west of The Smithy."), but **the label `WhereYouStand` is not on the page at all** (a copy of the test that looks for it finds no such label ten frames after the key).
By reading: game/ui/screens/map_screen.gd, `_notification` on becoming visible. fddb96c1 took the `_render_inspector()` after `_read_chart()` out, with the remark that the column is written by "the refresh() that opening a page ends with". But `_read_chart` reads only while the page is visible, so when that refresh comes first the chart has no hero yet, `where_words()` is "" and `_say_where` returns without a label; nothing writes the column again afterwards (`_process` only reads the chart). Putting `_render_inspector()` back there should mend it (not tried). Green on 832dc3fa (GT8).
All else in it is green: ground, roads, cottages, names, legend, pins, save.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_atlas_sheet | - | PASS | 38 | 2.3 | 0 | - | 1565df36 |
| test_compass_goal | - | PASS | 79 | 3.5 | 0 | 122 | 1565df36 |
| test_at_ease | --fixed-fps 60 | PASS | 186 | 2.1 | 0 | - | 1565df36 |
| test_mouse_capture_modals | - | PASS | 86 | 3.1 | 0 | 122 | 1565df36 |
| test_controls_remap_journey | - | PASS | 114 | 3.2 | 0 | 122 | 1565df36 |
| test_overhaul_p1_ui_detox | - | RED (exit 1) | 39 | 2.1 | 0 | - | 1565df36 |
| test_playable_wave4_wiring | - | PASS | 116 | 3.2 | 0 | 122 | 1565df36 |
| test_map_truth | - | RED (exit 1) | 205 | 3.8 | 0 | 244 | 1565df36 |
| test_living_valley_integrated | --fixed-fps 60 | PASS | 278 | 3.6 | 0 | 122 | 1565df36 |
| test_player_screens | - | PASS | 32 | 2.0 | 0 | - | 1565df36 |
| test_playable_wave5_integrated | - | PASS | 193 | 4.1 | 0 | 122 | 1565df36 |
| test_ten_screens_host | - | PASS | 49 | 2.1 | 0 | - | 1565df36 |
| test_pad_first_hour | - | PASS | 258 | 3.5 | 0 | 122 | 1565df36 |
| test_region_places | - | PASS | 292 | 3.8 | 0 | 244 | 1565df36 |
| test_wave7_valley_stations | - | PASS | 87 | 3.2 | 0 | 122 | 1565df36 |
| test_ws7_economy | - | PASS | 119 | 3.3 | 0 | 244 | 1565df36 |
| test_z_first_hour | - | PASS | 158 | 3.2 | 0 | 122 | 1565df36 |
| test_z_one_on_the_way | - | PASS | 136 | 4.0 | 0 | 122 | 1565df36 |

test_overhaul_p1_ui_detox, the failing lines:
```
ERROR:   [FAIL][HUD] Vitals auto-fade cleanly (calm=0.75 -> combat=1.00 -> calm=0.75)
  [FAIL][HUD] Vitals auto-fade cleanly (calm=0.75 -> combat=1.00 -> calm=0.75)
```

test_map_truth, the failing lines:
```
CHECK FAIL MT1: it says first where he stands Belorgard. 20 paces west of The Smithy.
```
