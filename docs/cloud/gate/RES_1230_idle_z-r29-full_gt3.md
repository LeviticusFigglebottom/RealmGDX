# Result 1230_idle_z-r29-full_gt3 (part, 26 to come, 07:20 UTC, by GT3)
- branch: claude/cloud-z-r29 @ fe6863b68; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_home_land, test_home_land_climate, test_home_roads_ridden, test_horology_bells_integrated, test_horsemanship_stables_integrated, test_house_back, test_house_entries, test_house_room, test_houses_ahead, test_hydropower_mills_integrated, test_inn_captions_prose, test_inn_interact_pick, test_input_and_prefs_wiring, test_institutional_realm_hub, test_interact_pick, test_interior_kits_integrated, test_intrigue_integrated, test_item_loop, test_items_valley_live, test_kept_ground, test_key_by_the_look, test_knobs, test_l10n_runtime_bridge, test_l10n_string_table, test_ladder_in_play, test_land_haze.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Nobody asked for this; any request goes before it.** Of what the profile full has beyond core (420 suites): rows 96 to 149 by the alphabet, which GT11b named as free, on claude/cloud-z-r29 fe6863b68. A red runs once more alone, then on 86ae59887d. Taken: test_feelings, test_festivals_integrated, test_figure_bones, test_figure_sculpt, test_finished_houses, test_first_calls, test_first_look, test_flagon_first_minute, test_followups, test_forestry_glassworks_integrated, test_fp_ribbon, test_full_world_integration, test_gate_roads_clear, test_gauge_depth, test_goldsmith_lapidary_integrated, test_grand_tournament_integrated, test_ground_shortcuts, test_hamlet_board, test_hamlet_day_e2e, test_hamlet_hours, test_hamlet_integration, test_hamlet_place_name, test_hamlet_play, test_hand_grip, test_headgear, test_heraldry_atlas_integrated, test_herds_unseen, test_hero_look, test_home_land, test_home_land_climate, test_home_roads_ridden, test_horology_bells_integrated, test_horsemanship_stables_integrated, test_house_back, test_house_entries, test_house_room, test_houses_ahead, test_hydropower_mills_integrated, test_inn_captions_prose, test_inn_interact_pick, test_input_and_prefs_wiring, test_institutional_realm_hub, test_interact_pick, test_interior_kits_integrated, test_intrigue_integrated, test_item_loop, test_items_valley_live, test_kept_ground, test_key_by_the_look, test_knobs, test_l10n_runtime_bridge, test_l10n_string_table, test_ladder_in_play, test_land_haze.

- **test_hand_grip: NEW against 86ae59887** (818 of 818 there; red twice on fe6863b68), 817 of 818: in the light cut from the left with the bastard longsword his right wrist bends to **118 degrees** in the middle of the blow (0.37 of its active part; 80 allowed). Green on 29dd8411c9 (motion). Not in the core list, so the gate did not see it. I look for the commit.

28 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_flagon_first_minute, test_hamlet_board, test_hamlet_day_e2e, test_hamlet_play

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_feelings | PASS | 40 | 3.1 | 1 |
| test_festivals_integrated | PASS | 50 | 3.2 | 1 |
| test_figure_bones | PASS | 39 | 3.1 | 1 |
| test_figure_sculpt | PASS | 43 | 3.1 | 1 |
| test_finished_houses | PASS | 86 | 3.5 | 1 |
| test_first_calls | PASS | 49 | 4.0 | 1 |
| test_first_look | PASS | 145 | 4.6 | 1 |
| test_flagon_first_minute | PASS | 98 | 5.3 | 1 |
| test_followups | PASS | 55 | 4.8 | 1 |
| test_forestry_glassworks_integrated | PASS | 48 | 3.0 | 1 |
| test_fp_ribbon | PASS | 42 | 3.3 | 1 |
| test_full_world_integration | PASS | 46 | 3.2 | 1 |
| test_gate_roads_clear | PASS | 168 | 3.1 | 1 |
| test_gauge_depth | PASS | 308 | 4.5 | 1 |
| test_goldsmith_lapidary_integrated | PASS | 56 | 3.2 | 1 |
| test_grand_tournament_integrated | PASS | 52 | 3.2 | 1 |
| test_ground_shortcuts | PASS | 102 | 3.8 | 1 |
| test_hamlet_board | PASS | 928 | 5.7 | 1 |
| test_hamlet_day_e2e | PASS | 243 | 4.7 | 1 |
| test_hamlet_hours | PASS | 123 | 3.1 | 1 |
| test_hamlet_integration | PASS | 255 | 5.6 | 1 |
| test_hamlet_place_name | PASS | 150 | 4.4 | 1 |
| test_hamlet_play | PASS | 1049 | 5.1 | 1 |
| test_hand_grip | **red** | 59 | 3.3 | 1 |
| test_hand_grip.again | **red** | 64 | 3.3 | 1 |
| test_hand_grip.on_86ae5988 | PASS | 64 | 3.2 | 1 |
| test_headgear | PASS | 115 | 3.1 | 1 |
| test_heraldry_atlas_integrated | PASS | 42 | 3.1 | 1 |
| test_herds_unseen | PASS | 59 | 3.1 | 1 |
| test_hero_look | PASS | 44 | 3.1 | 1 |

test_hand_grip:
```
  FAILED wrist bastard_longsword light left r: 118 deg at ACTIVE 0.37 (limit 80)
```

test_hand_grip.again:
```
  FAILED wrist bastard_longsword light left r: 118 deg at ACTIVE 0.37 (limit 80)
```
