# Result 1223_024748_lead-one, FIRST half (rows 1 to 192 of 384; 23 Dec 03:28 UTC, by GT3)
- branch: claude/cloud-z-one @ 2d41240c
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside; extensions built from the branch's own sources; SCRIPT ERROR 0
- **61 green, 1 red of the rows to run; 62 done.** The 5 Python checks are green.

## Reds

**test_yard_lessons_near** (rc=1, 231s, 2 runs; trial-s4b a62d002e: 1 of 1 green)
```
[FAIL] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 10.6 deg); 5 m turned 20: 0.00 m (lens beside the hand 10.0 deg); 5 m turned -20: 0.00 m (lens beside the hand 8.9 deg); 15 m turned 0: 0.00 m (lens beside the hand 6.4 deg); 15 m turned 20: 0.00 m ON  ValleyTerrainCollision:<StaticBody3D#939456990169> (lens beside the hand 3.6 deg); 15 m turned -20: 8.85 m ON  BoundaryCollision_10:<StaticBody3D#990006743014> (lens beside the hand 3.1 deg)
SUMMARY: 35/36 PASS, 1 FAIL
```

## Green (seconds)
test_every_foe_hurts 93, test_bout_and_guard 134, test_shots_and_shrubs 56, test_bare_foes_aim 95, test_overhaul_p4_valley_world 94, lint_player_singleton 4, test_step0_core 30, test_foes_come 399, test_water_query_wired 28, test_mod_pack_multi_layer_stress 2, test_commands 2, test_theme_data 28, test_theme_fantasy_digest 8, test_data_packs 93, test_b5_second_theme_journey 74, test_m10_prehistoric_session_e2e 32, test_theme_data_layers_ops 2, test_m10_second_theme_gate 30, test_zero_raw_rng_determinism 4, test_world_grammar 26, test_w_ledger_barter 131, test_craft_cache_roundtrip 34, test_day_clock 4, test_valley_load_stress 83, test_load_paths 30, test_tavern_interior 42, test_living_clock 30, test_landmarks_dry 42, test_config_validator_and_calendar_hud 6, test_valley_ground 79, test_config_menu_offer 32, test_config_live_people 30, test_config_live_quests 26, test_config_live_combat 4, test_living_clock_valley 60, test_config_live_combat_valley 26, test_config_live_road_sims 26, test_config_live_magic 66, test_config_live_fire 38, test_config_live_world 28, test_config_live_camera 99, test_config_chronicle_reach 32, test_config_seed_worlds 26, test_water 30, test_config_live_defeat 135, test_config_live_phase_b_reach 24, test_config_live_wave6_reach 26, test_config_live_wave7a_world_systems 30, test_config_live_wave7b_gameplay_rules 28, test_config_live_wave8b_world_rules 8, test_config_live_wave8a_magic_history 30, test_config_live_wave10_culture_biomes_world 6, test_config_live_wave9_society_factions 26, test_config_region_reach 318, test_config_live_look_knobs 318, test_audio_bank 6, test_audio_pack_146 4, test_config_live_wave12_rng_salts 28, test_ui_skin 4, test_audio_buses 24, test_world_audio_bridge 30
