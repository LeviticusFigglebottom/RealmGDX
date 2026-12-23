# RES z-next4_core
- **in work, 364 to go**, GT7, 2026-12-23 12:39 UTC. claude/cloud-z-next4 bda6215b3, the core profile (456 rows; the lead's word of 06:45 ET). Left out: the 33 rows STATUS_Z names as green there (11:30 UTC). First life_law, voice_slips, war_march and small_crown, which Z wants again; last the rows that were green on next3's f8bf3087c.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **57 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 35 suites.

- `test_pad_pages` (pad and arrest): red on both trees, not at the same place. Here `open_arrest()` finds no watch for the thief the next morning at 09:00; on claude/one the arrest opens and "Down" finds no second answer. The theft itself is booked on both. Not looked into further: is it meant (W's watch, X's law), then the test wants another hour or a second theft.

## Red
- `test_pad_pages` rc 1, 109 s, 0 SCRIPT ERROR, peak 3328 MB, 3 beside at start
    - CHECK FAIL arrest: the watch comes for the thief the next morning (seed 42)
    - TEST pad_pages FAIL (72 checks, 1 failed)
    - claude/one 022f0390: RED too (rc 1): CHECK FAIL arrest: Down moves to the next answer <none> // TEST pad_pages FAIL (74 checks, 1 failed) 100 s
- `test_journey_continuity` rc -9 (killed, memory?), 117 s, 0 SCRIPT ERROR, peak 4436 MB, 3 beside at start
    - no FAIL line; last lines:
    -   [PASS] [JC08] a new journey starts at 15:00 game time (the lead, 22 December: the town still open, the evening ahead) -- tick=2875140 minute_of_day=900 date=y  5 m07
    -   [PASS] [JC09] the start date is the OPENING date: 2 days before a core holiday of the start culture -- holiday=harvest_home (Harvest Home) doy=197
    -   [PASS] [JC10] the sky clock opens in the afternoon with the Chronicle -- rig_hour=15.002
    -   [PASS] [JC18] the OPENING date comes from the journey, the 15:00 hour from the WS4 living clock (session_config start_hour) -- hour_set_by=living_clock clock=true
    -   [PASS] [JC17] the wizard asks for 15:00 through the shared `start_hour` key; the start moment follows it -- cfg start_hour=15.00, 06:30 -> tick 390, default -> tick 900
    - Dungeon: loaded from cache
- `test_journey_continuity` rc 0, 164 s, 0 SCRIPT ERROR, peak 4653 MB, alone **green this time**
    - claude/one 022f0390: still to run

## Green (seconds)
test_voice_slips 179 (orphans/leak lines), test_life_law 489 (orphans/leak lines), test_war_march 278 (orphans/leak lines), test_small_crown 523 (orphans/leak lines), test_water 50, test_config_live_wave6_reach 42 (orphans/leak lines), test_config_live_wave7a_world_systems 42 (orphans/leak lines), test_config_live_wave7b_gameplay_rules 38 (orphans/leak lines), test_config_live_wave8b_world_rules 14 (orphans/leak lines), test_config_live_wave8a_magic_history 48 (orphans/leak lines), test_config_live_wave9_society_factions 48 (orphans/leak lines), test_config_live_wave10_culture_biomes_world 40 (orphans/leak lines), test_audio_bank 8, test_config_live_wave12_rng_salts 44 (orphans/leak lines), test_audio_pack_146 4, test_audio_buses 26, test_config_region_reach 449, test_ui_skin 6, test_world_audio_bridge 30, test_hud_layout 40, test_ui_safe_zone 56, test_hub_window_rule 38, test_hub_empty_states 38, test_panel_models 34 (orphans/leak lines), test_production_slice_models 46 (orphans/leak lines), test_config_live_look_knobs 552, test_extended_panel_models 42 (orphans/leak lines), test_full_production_slice_skeleton_e2e 48 (orphans/leak lines), test_all_31_models_multi_theme_and_l10n 46 (orphans/leak lines), test_screen_jargon_scrub 2, test_realm_ledger 50 (orphans/leak lines), test_ledger_pursuits_and_mods 44 (orphans/leak lines), test_valley_extended_wiring_save 46 (orphans/leak lines), test_world_days_follow 38, test_modkit_pack_e2e 89, test_valley_router_purse_complete 42 (orphans/leak lines), test_valley_causal_ripples 42 (orphans/leak lines), test_pad_reach_all_screens 95, test_accessibility_live_reach 97 (orphans/leak lines), test_pad_reach_in_world 137 (orphans/leak lines), test_controls_remap_page 54, test_text_fit_largest 52, test_input_prompt_words 101 (orphans/leak lines), test_controls_remap_journey 129 (orphans/leak lines), test_text_fit_in_world 87 (orphans/leak lines), test_pad_creator 10, test_pad_layout_routes 4, test_colour_not_alone 36, test_combat_feedback_vfx 2, test_windup_pose_face 22, test_combat_sys 2, test_phase_r0_ui_triage 40 (orphans/leak lines), test_pad_first_hour 270 (orphans/leak lines), test_release_readiness 292 (orphans/leak lines), test_w_travel_live 282 (orphans/leak lines), test_w_court_live 159 (orphans/leak lines), test_w_lord_live 252 (orphans/leak lines)
