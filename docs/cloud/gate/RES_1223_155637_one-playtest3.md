# RES 1223_155637_one-playtest3
- **in work, 175 to go**, GT7, 2026-12-23 16:26 UTC. claude/pc-playtest3 b39e1a4d5, the core profile, **rows 1 to 228** (GT3 has 229 to 457 in its own file).
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **52 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 19 suites.

- GT3's share, rows 229 to 457 (test_sk_might to the end), is in its own answer; `test_fix_companions` runs there first of all.
- **`test_config_validator_and_calendar_hud` G01 is a count in the test, not a fault of the game:** the compass (1d333c48f) brought the setting `gameplay.quest_marks`, so there are 45 client prefs, 39 per player; the test wants 44 and 38. Green on the trunk. The rest of the suite passes.

## Red
- `test_config_validator_and_calendar_hud` rc 1, 8 s, 0 SCRIPT ERROR, peak 350 MB, 3 beside at start
    - [FAIL] G01: Live schema.json & client_prefs.json loaded cleanly via DataRoot (world_knobs=335 client_prefs=45 (per_player=39 host=6) biomes=37)
    - claude/one 818bd4e47: green 6 s

## Green (seconds)
input_lint 8, raw_rng_lint 18, mouse_capture_lint 8, shortcut_clash_lint 2, verify_release_readiness 2, test_every_script_loads 106, test_bout_and_guard 147 (orphans/leak lines), test_every_foe_hurts 92 (orphans/leak lines), test_yard_lessons_near 271 (orphans/leak lines), test_foes_come 302 (orphans/leak lines), lint_player_singleton 2, test_bare_foes_aim 109 (orphans/leak lines), test_shots_and_shrubs 68 (orphans/leak lines), test_step0_core 32, test_water_query_wired 30, test_mod_pack_multi_layer_stress 2 (orphans/leak lines), test_overhaul_p4_valley_world 95 (orphans/leak lines), test_commands 2, test_theme_fantasy_digest 8, test_theme_data 32, test_data_packs 123, test_m10_prehistoric_session_e2e 38 (orphans/leak lines), test_theme_data_layers_ops 2, test_b5_second_theme_journey 105 (orphans/leak lines), test_zero_raw_rng_determinism 4 (orphans/leak lines), test_m10_second_theme_gate 42, test_world_grammar 42, test_w_ledger_barter 171 (orphans/leak lines), test_day_clock 6 (orphans/leak lines), test_craft_cache_roundtrip 42, test_valley_load_stress 88 (orphans/leak lines), test_load_paths 44, test_tavern_interior 66, test_landmarks_dry 60, test_living_clock 52 (orphans/leak lines), test_valley_ground 119, test_living_clock_valley 76 (orphans/leak lines), test_config_menu_offer 46, test_config_live_people 40, test_config_live_combat 4, test_config_live_quests 32, test_config_live_magic 76, test_config_live_combat_valley 40, test_config_live_road_sims 34, test_config_live_camera 127 (orphans/leak lines), test_preset_rules_reach 74, test_preset_rules_by_rule 115, test_config_live_world 40, test_config_live_fire 54, test_config_chronicle_reach 44, test_config_seed_worlds 36, test_config_live_defeat 179 (orphans/leak lines)
