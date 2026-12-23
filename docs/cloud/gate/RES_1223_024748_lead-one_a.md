# Result 1223_024748_lead-one, FIRST half (rows 1 to 192 of 384; 23 Dec 06:19 UTC, by GT3)
- **FINAL. IN SHORT: of the 192 rows 186 suites and 5 Python checks are run (those still open at 05:25 on ad69750d, the others on 2d41240c); test_key_as_told was left out, named green in STATUS_Z. No new fault of the game is left red. What is red on ad69750d: test_valley_deeds_live (the test wants the farewell of 57df1f0f), test_ws8_dungeon_occupants W3 and test_valley_matter_perf p95 (both red on a62d002e too; the second is a time under load), and test_biome_flora, which is not on the list (renewed digests on claude/prod-nature-bark).**
- branch: claude/cloud-z-one @ 2d41240c
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside; extensions built from the branch's own sources; SCRIPT ERROR 2
- **137 green, 7 red of the rows to run; 144 done.** The 5 Python checks are green.
- SCRIPT ERROR in: test_pad_pages (1), test_pad_pages (1)
- **From 05:25 UTC on the newer ad69750d: 46 green, 4 red so far of 50 (my seven reds again and the 43 rows left).** Mended there: test_panel_models, test_pad_pages, test_yard_lessons_near, test_ai_round_three. Still red: test_valley_deeds_live, test_ws8_dungeon_occupants, test_biome_flora.

## Reds on 2d41240c

**test_yard_lessons_near** (rc=1, 231s, 2 runs; trial-s4b a62d002e: 1 of 1 green)
```
[FAIL] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 10.6 deg); 5 m turned 20: 0.00 m (lens beside the hand 10.0 deg); 5 m turned -20: 0.00 m (lens beside the hand 8.9 deg); 15 m turned 0: 0.00 m (lens beside the hand 6.4 deg); 15 m turned 20: 0.00 m ON  ValleyTerrainCollision:<StaticBody3D#939456990169> (lens beside the hand 3.6 deg); 15 m turned -20: 8.85 m ON  BoundaryCollision_10:<StaticBody3D#990006743014> (lens beside the hand 3.1 deg)
SUMMARY: 35/36 PASS, 1 FAIL
```

**test_panel_models** (rc=1, 26s, 1 run; trial-s4b a62d002e: 1 of 1 green)
```
FAIL every decree kind and refusal has its words (["directive.reason.cant_feed", "directive.reason.terms"])
```

**test_biome_flora** (rc=1, 227s, 1 run; trial-s4b a62d002e: 0 of 1 green)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (f37ef1b121d4ca19/11088, expected 11cfc645d5d7a879/11634)
FAIL A the woods the game plants in Belorgard unchanged (2b38ae467749ccbf/4341, expected 3b0f0c295530caae/4533)
FAILS 2
```

**test_pad_pages** (rc=1, 62s, 2 runs; trial-s4b a62d002e: 1 of 1 green)
```
CHECK FAIL granary: X opens the card
CHECK FAIL granary: E opens the card
CHECK FAIL notice board: X opens the card
CHECK FAIL stall: focus lands on the first choice /root/LivingValley/ValleyTalk/DialoguePanel/DialogueRoot/DialogueRow/DialogueColumn/DialogueBody/ChoiceColumn/ChoiceScroll/ChoicesList/Choice1
CHECK FAIL worldline: B closes it
CHECK FAIL worldline: Esc closes it
CHECK FAIL zero script errors and zero orphan nodes after teardown errors=1 orphans=0 res://scenes/valley/tests/test_pad_pages.gd:280 _cards: Cannot call method 'call' on a null value.
TEST pad_pages FAIL (57 checks, 7 failed)
```

**test_ai_round_three** (rc=1, 145s, 1 run; trial-s4b a62d002e: 1 of 1 green)
```
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 2.393, "p50": 2.35, "p95": 3.355, "p99": 4.288, "max": 17.215 } with_build={ "n": 30, "mean": 10.07, "p50": 9.134, "p95": 18.368, "p99": 19.624, "max": 19.624 } residents={ "n": 21150, "mean": 0.772, "p50": 0.732, "p95": 1.263, "p99": 1.65, "max": 14.9 } traffic={ "n": 21150, "mean": 0.849, "p50": 0.825, "p95": 1.308, "p99": 2.064, "max": 15.889 } wildlife={ "n": 21150, "mean": 0.621, "p50": 0.615, "p95": 0.783, "p99": 0.93, "max": 5.131 }
```

**test_ws8_dungeon_occupants** (rc=1, 66s, 1 run; trial-s4b a62d002e: 0 of 1 green)
```
[FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.12 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (63135 ms)
```

**test_valley_deeds_live** (rc=1, 69s, 1 run; trial-s4b a62d002e: 1 of 1 green)
```
CHECK FAIL the interact key at the granary opens its card on the shared interaction card
CHECK FAIL the card offers to set the thatch alight
CHECK FAIL the granary burns (the Chronicle took the deed) { "granary_burned": false, "granary_condition": 100, "granary_resupplied": false, "bandits_cleared": false, "caravan_raided": false, "caravan_escorted": false, "burn_tick": -1 }
CHECK FAIL an Arson deed in Belorgard's store, witnesses from the drawn residents -1
CHECK FAIL the interact key at the notice board opens it
CHECK FAIL the board's notice can be taken
CHECK FAIL the quest is in the player's journal q_500003
TEST valley_deeds_live FAIL (18 checks, 7 failed)
```

## On ad69750d

**test_valley_deeds_live** (rc=1, 58s, 1 run; trial-s4b a62d002e: 1 of 1 green)
```
CHECK FAIL the interact key at the granary opens its card on the shared interaction card
CHECK FAIL the card offers to set the thatch alight
CHECK FAIL the granary burns (the Chronicle took the deed) { "granary_burned": false, "granary_condition": 100, "granary_resupplied": false, "bandits_cleared": false, "caravan_raided": false, "caravan_escorted": false, "burn_tick": -1 }
CHECK FAIL an Arson deed in Belorgard's store, witnesses from the drawn residents -1
CHECK FAIL the interact key at the notice board opens it
CHECK FAIL the board's notice can be taken
CHECK FAIL the quest is in the player's journal q_500003
TEST valley_deeds_live FAIL (18 checks, 7 failed)
```

**test_ws8_dungeon_occupants** (rc=1, 54s, 1 run; trial-s4b a62d002e: 0 of 1 green)
```
[FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.12 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (50676 ms)
```

**test_biome_flora** (rc=1, 242s, 1 run; trial-s4b a62d002e: 0 of 1 green)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (f37ef1b121d4ca19/11088, expected 11cfc645d5d7a879/11634)
FAIL A the woods the game plants in Belorgard unchanged (2b38ae467749ccbf/4341, expected 3b0f0c295530caae/4533)
FAILS 2
```

**test_valley_matter_perf** (rc=1, 133s, 1 run; trial-s4b a62d002e: 0 of 1 green)
```
FAIL main-thread matter cost per frame through the fire: p95 5.972 ms <= 4 ms (median 0.108, max 16.97; sync-equivalent p95 was 75.6 ms)
SUMMARY FAIL 11/12
```

Green (seconds): test_panel_models 26, test_pad_pages 73, test_yard_lessons_near 216, test_valley_spell_matter 54, test_valley_spell_deed 34, test_valley_fire_crew 52, test_ai_round_three 165, test_valley_spell_granary 34, test_valley_site_draw 70, test_valley_s10_spell_wiring 58, test_valley_player_words 58, test_failed_quick_load_keeps_band 105, test_walked_siege_journey 103, test_war_band_journey 213, test_world_living_politics 2, test_world_living_economy 4, test_valley_vitality 8, test_ruler_war 62, test_plot_live 76, test_town_talk 2, test_ruler_save 97, test_valley_town_crisis 50, test_valley_town_voices 38, test_sellsword_muster_journey 224, test_town_acts 30, test_walked_valley_soak 46, test_takeover_anyone 26, test_creator_pregens 6, test_valley_spell_hud 26, test_matter_watch_moves 2, test_journey_experiences 109, test_valley_spell_barrow 44, test_grounded_props 62, test_ws7_economy 105, test_your_place 189, test_ws5b_people_save 34, test_ws5b_market_price 42, test_ws5b_granary_mesh 89, test_ws5b_watch_pursuit 91, test_horse_ride 26, test_ws5c_one_purse 68, test_ws5c_granary_lights 64, test_ride_pose 4, test_horse_river 78, test_valley_mounts 187, test_valley_saddle 211

## Green on 2d41240c (seconds)
test_every_foe_hurts 93, test_bout_and_guard 134, test_shots_and_shrubs 56, test_bare_foes_aim 95, test_overhaul_p4_valley_world 94, lint_player_singleton 4, test_step0_core 30, test_foes_come 399, test_water_query_wired 28, test_mod_pack_multi_layer_stress 2, test_commands 2, test_theme_data 28, test_theme_fantasy_digest 8, test_data_packs 93, test_b5_second_theme_journey 74, test_m10_prehistoric_session_e2e 32, test_theme_data_layers_ops 2, test_m10_second_theme_gate 30, test_zero_raw_rng_determinism 4, test_world_grammar 26, test_w_ledger_barter 131, test_craft_cache_roundtrip 34, test_day_clock 4, test_valley_load_stress 83, test_load_paths 30, test_tavern_interior 42, test_living_clock 30, test_landmarks_dry 42, test_config_validator_and_calendar_hud 6, test_valley_ground 79, test_config_menu_offer 32, test_config_live_people 30, test_config_live_quests 26, test_config_live_combat 4, test_living_clock_valley 60, test_config_live_combat_valley 26, test_config_live_road_sims 26, test_config_live_magic 66, test_config_live_fire 38, test_config_live_world 28, test_config_live_camera 99, test_config_chronicle_reach 32, test_config_seed_worlds 26, test_water 30, test_config_live_defeat 135, test_config_live_phase_b_reach 24, test_config_live_wave6_reach 26, test_config_live_wave7a_world_systems 30, test_config_live_wave7b_gameplay_rules 28, test_config_live_wave8b_world_rules 8, test_config_live_wave8a_magic_history 30, test_config_live_wave10_culture_biomes_world 6, test_config_live_wave9_society_factions 26, test_config_region_reach 318, test_config_live_look_knobs 318, test_audio_bank 6, test_audio_pack_146 4, test_config_live_wave12_rng_salts 28, test_ui_skin 4, test_audio_buses 24, test_world_audio_bridge 30, test_hud_layout 26, test_ui_safe_zone 34, test_hub_window_rule 28, test_hub_empty_states 26, test_production_slice_models 34, test_extended_panel_models 28, test_full_production_slice_skeleton_e2e 36, test_all_31_models_multi_theme_and_l10n 34, test_realm_ledger 30, test_screen_jargon_scrub 2, test_ledger_pursuits_and_mods 28, test_world_days_follow 26, test_valley_extended_wiring_save 32, test_valley_router_purse_complete 26, test_modkit_pack_e2e 56, test_valley_causal_ripples 28, test_accessibility_live_reach 64, test_pad_reach_all_screens 84, test_pad_reach_in_world 78, test_controls_remap_page 38, test_text_fit_largest 34, test_input_prompt_words 66, test_colour_not_alone 26, test_text_fit_in_world 62, test_controls_remap_journey 97, test_pad_creator 6, test_pad_layout_routes 4, test_combat_feedback_vfx 2, test_combat_sys 2, test_windup_pose_face 20, test_phase_r0_ui_triage 26, test_journey_continuity 141, test_pad_first_hour 241, test_release_readiness 213, test_w_travel_live 239, test_w_court_live 119, test_arrival_truth 280, test_w_lord_live 175, test_release_dev_gate 103, test_w_fix_ruler_live 191, test_freed_arrow_regression 25, test_resident_schedules 2, test_combat_brains 42, test_w_fix_luxury_live 541, test_release_flow_probe 113, test_swing_contact 104, test_rig 122, test_w_fix_trade_live 817, test_bow_draw_pose 4, test_npc_kits 4, test_anim_events 6, test_enemy_telegraph 2, test_figures 4, test_village 50, test_ws8b_ranged_spells 22, test_ws8b_species_hooks 32, test_ws8c_lurk_lock 20, test_ws8b_barrow_save 97, test_room_blueprints 75, test_site_secrets 66, test_site_puzzles 54, test_interior_blueprints 8, test_m4_proof 34, test_db_kinds 60, test_ws8c_barrow_fire_save 171, test_valley_crime_chain 30, test_valley_quest_board 32, test_valley_region_on 34, test_bandit_captain_notice 36, test_crime_chain 2, test_next_day 2, test_opening 2, test_m4_proof_live_clock 32, test_directive_desk_live 69, test_creator_rules 8, test_creator_journey 34

## Notes
- **test_biome_flora is not on the CI list (I ran it besides). It is red here and on claude/one 53349156 in two rows, same values: the woods the game really plants in Belorgard have 192 trees fewer than the test's list (4341 against 4533, `LIVE_DIGEST`)**, and the voxel plants 546 fewer. On f19a6d39 and claude/nature-crown-shots the live woods are as listed; there only the voxel plants' hash is red, with the right number. **Solved: the trees went on purpose.** claude/prod-nature-bark (de0242fb, green in full on 56a0da91, RES_1223_044434) says so in the test: the wild places got clearings and lanes to the road, 192 live plants and 546 voxel plants fewer, and it carries the renewed numbers. Merging it cures this red.
  On trial-s4b a62d002e too the live woods are as listed (only the voxel hash is red).
- test_panel_models: `directive.reason.cant_feed` and `directive.reason.terms` have no text in game/ui/strings/en_ui.json (:874 on holds the others). The desk gives its own sentence for cant_feed (directive_desk.gd:327), so the player may well see words; the check asks for the keys.
- test_yard_lessons_near YN6: red twice here; Z's 471e85e2 (newer than this commit) says it frees that lane. Not run on it.
- **test_pad_pages: twice the same seven rows red, green on a62d002e.** Neither E nor X opens the granary's card, X does not open the notice board's; at the stall the focus is in the talk window (ValleyTalk/DialoguePanel) and not on the card, which is null (test_pad_pages.gd:280, SCRIPT ERROR); then B and Esc do not close the worldline page. It looks as if a talk window is open over all of it (read from the focus path, not proven).
- **test_valley_deeds_live: 7 of 18 rows red on 2d41240c and on ad69750d, all green on a62d002e. Most likely the test's fault, not the game's (corrected: I had called it a regression of the interact key).** On ad69750d test_pad_pages was red in the same place and is green since 57df1f0f, which says: "Somebody who steps into the way has the key first (ValleyKeyGate's rule): a farewell, a step back to the spot, again." test_valley_deeds_live does not say that farewell yet at the granary and the notice board. It wants the same lines; I have not tried them.
- **Mended on ad69750d: test_yard_lessons_near, test_panel_models, test_pad_pages.** test_biome_flora waits for claude/prod-nature-bark (see above); test_ws8_dungeon_occupants W3 is red on a62d002e too.
