# RES z-next4_core
- **in work, 370 to go**, GT7, 2026-12-23 12:29 UTC. claude/cloud-z-next4 bda6215b3, the core profile (456 rows; the lead's word of 06:45 ET). Left out: the 33 rows STATUS_Z names as green there (11:30 UTC). First life_law, voice_slips, war_march and small_crown, which Z wants again; last the rows that were green on next3's f8bf3087c.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **52 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 29 suites.

## Red
- `test_pad_pages` rc 1, 109 s, 0 SCRIPT ERROR, peak 3328 MB, 3 beside at start
    - no FAIL line; last lines:
    - CHECK ok   talk: B says farewell and the panel shuts 
    - CHECK ok   every page closed again; nothing left open 
    - CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
    - TEST pad_pages FAIL (72 checks, 1 failed)
    - WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
    -    at: cleanup (core/object/object.cpp:2609)
    - claude/one 022f0390: RED too (rc 1, 0 lines) 100 s

## Green (seconds)
test_voice_slips 179 (orphans/leak lines), test_life_law 489 (orphans/leak lines), test_war_march 278 (orphans/leak lines), test_small_crown 523 (orphans/leak lines), test_water 50, test_config_live_wave6_reach 42 (orphans/leak lines), test_config_live_wave7a_world_systems 42 (orphans/leak lines), test_config_live_wave7b_gameplay_rules 38 (orphans/leak lines), test_config_live_wave8b_world_rules 14 (orphans/leak lines), test_config_live_wave8a_magic_history 48 (orphans/leak lines), test_config_live_wave9_society_factions 48 (orphans/leak lines), test_config_live_wave10_culture_biomes_world 40 (orphans/leak lines), test_audio_bank 8, test_config_live_wave12_rng_salts 44 (orphans/leak lines), test_audio_pack_146 4, test_audio_buses 26, test_config_region_reach 449, test_ui_skin 6, test_world_audio_bridge 30, test_hud_layout 40, test_ui_safe_zone 56, test_hub_window_rule 38, test_hub_empty_states 38, test_panel_models 34 (orphans/leak lines), test_production_slice_models 46 (orphans/leak lines), test_config_live_look_knobs 552, test_extended_panel_models 42 (orphans/leak lines), test_full_production_slice_skeleton_e2e 48 (orphans/leak lines), test_all_31_models_multi_theme_and_l10n 46 (orphans/leak lines), test_screen_jargon_scrub 2, test_realm_ledger 50 (orphans/leak lines), test_ledger_pursuits_and_mods 44 (orphans/leak lines), test_valley_extended_wiring_save 46 (orphans/leak lines), test_world_days_follow 38, test_modkit_pack_e2e 89, test_valley_router_purse_complete 42 (orphans/leak lines), test_valley_causal_ripples 42 (orphans/leak lines), test_pad_reach_all_screens 95, test_accessibility_live_reach 97 (orphans/leak lines), test_pad_reach_in_world 137 (orphans/leak lines), test_controls_remap_page 54, test_text_fit_largest 52, test_input_prompt_words 101 (orphans/leak lines), test_controls_remap_journey 129 (orphans/leak lines), test_text_fit_in_world 87 (orphans/leak lines), test_pad_creator 10, test_pad_layout_routes 4, test_colour_not_alone 36, test_combat_feedback_vfx 2, test_windup_pose_face 22, test_combat_sys 2, test_phase_r0_ui_triage 40 (orphans/leak lines)
