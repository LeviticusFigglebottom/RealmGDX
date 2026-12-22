# Result 1222_094000_lead, core part (GT2)
- branch: claude/trial-stage3, commit 295bef01bac40cf4689e02be4ed249cc29dba3e7 (contains prod-perf cd543dfb and look-voxel-crash-fix 1e6371f8: also answers the core parts of 083432_perf and 090315_look)
- base: claude/overhaul-integration ae62fb98; previous trial-stage3 core: b033b701 (RES_1222_075632_lead_core.md)
- runner: core profile, 194 rows (new row test_ruler_save), 3 parallel jobs on 4 cores, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. Sum of suite times 10774 s, wall about 65 min. Named suites of the request are GT's.

## Verdict
186/194 pass in the parallel run. After reruns alone: **1 new deterministic failure (test_config_validator_and_calendar_hud)**, 3 failures that the base has too, 2 timing failures (numbers, not verdicts), 1 flaky orphan check, 2 load-flaky. 0 SCRIPT ERROR in all 194 logs. test_door_parking (PASS) again leaks 143 ObjectDB instances at exit.

## Failures
| suite | parallel | alone, 295bef01 | base / earlier | failing lines | verdict |
|---|---|---|---|---|---|
| test_config_validator_and_calendar_hud | FAIL 5 s | FAIL 6 s | PASS on base ae62fb98 and on b033b701 | `[FAIL] G01: Live schema.json & client_prefs.json loaded cleanly via DataRoot (world_knobs=324 client_prefs=44 (per_player=38 host=6) biomes=37)`; test pins `cp_cnt == 43 and pp_cnt == 37` | **NEW**: `gameplay.directional_assist` added to data/config/client_prefs.json by de7d7fc4 (prod-weapons, merged 699c757c); bump the pins to 44/38 |
| test_crime_chain | FAIL 1 s | (same as b033b701) | FAIL on base | 4 x `CHECK FAIL [resist]/[pay] the carter facing away at the bar is not a witness` / `the rumour reached people who did not see it ["Rusk(h1,src Marta)"]` | base has it |
| test_phase_r0_ui_triage | FAIL 34 s | (same as b033b701) | FAIL on base | `[FAIL] [R0-05] NoticeToastBar ... & 5-line ArrivalDigestBanner stay compact ... max_card_h=96.0px max_digest_h=398.0px` | base has it |
| test_ai_round_three | FAIL 187 s | (same as b033b701) | FAIL on base alone | `[R3-PERF-02]` director tick p95 <= 4 ms; 4.3-5.3 ms here | timing, headless CPU: number only |
| test_valley_mounts | FAIL 163 s | FAIL 121 s | FAIL on base alone (110.0 us); PASS on b033b701 in parallel | `[FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 116.7 us, idle 6.2 us, live average 227.0 us` (parallel: ridden 128.3 us) | timing, headless CPU: number only; ~10-30 % over the 100 us budget on this container, base too |
| test_valley_site_dungeon_mount | FAIL 92 s | FAIL 3/3 (74-80 s) | base ae62fb98 PASS 2/2 alone; b033b701 PASS 1/3 alone | `[FAIL] SM8 unmounting every level leaves no site node and no orphan  (Node3D voxel_overworld.gd), Block_-2_0_1_2 (Node3D)` and `[FAIL] SM8 two planted orphans are both counted (...)` | flaky orphan check (SM8 race: a Block_* chunk node and an unnamed voxel_overworld Node3D survive unmount); fails more often on trial-stage3 than on the base; GT saw it on cloud-u-all 180d6825. Owner: dungeons/valley mount |
| test_talk_face_valley | FAIL 94 s | PASS 62 s | - | `CHECK FAIL V5 two players talk to two residents: ... others near the second: ["children_1 2.53 m (theirs 1.80 m)"]` | load-flaky |
| test_talk_face_hamlet | FAIL 190 s | PASS 150 s | - | `CHECK FAIL H1 a walking resident stops within 20 frames of the talk opening ... on frame 18, slid 0.253 m` | load-flaky |

## All suites (seconds, parallel run)
| suite | result | s |
|---|---|---|
| mouse_capture_lint check | PASS | 6.1 |
| input_lint --strict-raw | PASS | 6.5 |
| verify_release_readiness --strict | PASS | 0.2 |
| lint_player_singleton | PASS | 1.2 |
| shortcut_clash_lint check | PASS | 1.9 |
| raw_rng_lint check | PASS | 16.1 |
| test_mod_pack_multi_layer_stress | PASS | 0.5 |
| test_commands | PASS | 0.5 |
| test_step0_core | PASS | 35.8 |
| test_theme_data | PASS | 32.2 |
| test_zero_raw_rng_determinism | PASS | 3.0 |
| test_theme_fantasy_digest | PASS | 9.2 |
| test_world_grammar | PASS | 8.6 |
| test_day_clock | PASS | 4.0 |
| test_valley_ground | PASS | 53.1 |
| test_load_paths | PASS | 16.9 |
| test_valley_load_stress | PASS | 83.9 |
| test_data_packs | PASS | 133.8 |
| test_living_clock | PASS | 55.8 |
| test_landmarks_dry | PASS | 63.6 |
| test_tavern_interior | PASS | 65.9 |
| test_config_validator_and_calendar_hud | FAIL | 4.6 |
| test_config_live_people | PASS | 32.0 |
| test_config_menu_offer | PASS | 36.9 |
| test_living_clock_valley | PASS | 43.4 |
| test_config_live_combat | PASS | 2.4 |
| test_config_live_quests | PASS | 27.9 |
| test_config_live_world | PASS | 28.4 |
| test_config_seed_worlds | PASS | 27.9 |
| test_config_live_magic | PASS | 64.3 |
| test_config_chronicle_reach | PASS | 42.1 |
| test_config_live_phase_b_reach | PASS | 28.9 |
| test_config_live_wave6_reach | PASS | 29.5 |
| test_config_live_wave7a_world_systems | PASS | 13.0 |
| test_config_live_wave7b_gameplay_rules | PASS | 28.7 |
| test_config_live_wave8b_world_rules | PASS | 10.7 |
| test_config_live_wave8a_magic_history | PASS | 35.1 |
| test_config_live_wave10_culture_biomes_world | PASS | 7.1 |
| test_config_live_wave9_society_factions | PASS | 41.5 |
| test_audio_bank | PASS | 7.3 |
| test_config_live_wave12_rng_salts | PASS | 41.4 |
| test_audio_pack_146 | PASS | 3.6 |
| test_ui_skin | PASS | 4.5 |
| test_world_audio_bridge | PASS | 35.9 |
| test_ui_safe_zone | PASS | 55.8 |
| test_config_region_reach | PASS | 192.3 |
| test_hud_layout | PASS | 36.3 |
| test_hub_empty_states | PASS | 28.5 |
| test_hub_window_rule | PASS | 32.1 |
| test_panel_models | PASS | 30.9 |
| test_extended_panel_models | PASS | 29.9 |
| test_institutional_realm_hub | PASS | 20.6 |
| test_production_slice_models | PASS | 38.8 |
| test_realm_enterprise_hub | PASS | 20.1 |
| test_realm_civic_martial_hub | PASS | 19.9 |
| test_realm_artisans_hub | PASS | 17.5 |
| test_realm_agrarian_hub | PASS | 19.6 |
| test_realm_court_spectacle_hub | PASS | 19.5 |
| test_full_production_slice_skeleton_e2e | PASS | 43.6 |
| test_all_31_models_multi_theme_and_l10n | PASS | 39.0 |
| test_screen_jargon_scrub | PASS | 0.7 |
| test_realm_ledger | PASS | 55.1 |
| test_ledger_pursuits_and_mods | PASS | 39.0 |
| test_valley_extended_wiring_save | PASS | 39.8 |
| test_valley_router_purse_complete | PASS | 33.5 |
| test_valley_causal_ripples | PASS | 34.2 |
| test_pad_creator | PASS | 8.0 |
| test_m12_hub_world_ripples_e2e | PASS | 34.1 |
| test_combat_feedback_vfx | PASS | 0.6 |
| test_combat_sys | PASS | 1.1 |
| test_windup_pose_face | PASS | 20.4 |
| test_phase_r0_ui_triage | FAIL | 34.3 |
| test_pad_pages | PASS | 69.9 |
| test_release_dev_gate | PASS | 128.8 |
| test_journey_continuity | PASS | 189.1 |
| test_freed_arrow_regression | PASS | 34.8 |
| test_resident_schedules | PASS | 0.6 |
| test_release_flow_probe | PASS | 95.5 |
| test_release_readiness | PASS | 261.1 |
| test_combat_brains | PASS | 52.0 |
| test_rig | PASS | 128.6 |
| test_swing_contact | PASS | 107.3 |
| test_bow_draw_pose | PASS | 2.5 |
| test_npc_kits | PASS | 3.3 |
| test_anim_events | PASS | 4.2 |
| test_enemy_telegraph | PASS | 1.9 |
| test_figures | PASS | 4.0 |
| test_ai_round_three | FAIL | 187.0 |
| test_village | PASS | 58.5 |
| test_ws8b_ranged_spells | PASS | 18.5 |
| test_ws8_dungeon_occupants | PASS | 44.0 |
| test_ws8b_species_hooks | PASS | 17.8 |
| test_ws8c_lurk_lock | PASS | 17.3 |
| test_ws8b_barrow_save | PASS | 68.2 |
| test_m4_proof | PASS | 39.1 |
| test_valley_crime_chain | PASS | 36.0 |
| test_valley_quest_board | PASS | 69.1 |
| test_ws8c_barrow_fire_save | PASS | 134.8 |
| test_valley_deeds_live | PASS | 66.1 |
| test_bandit_captain_notice | PASS | 39.3 |
| test_valley_region_on | PASS | 30.0 |
| test_crime_chain | FAIL | 1.0 |
| test_next_day | PASS | 0.6 |
| test_opening | PASS | 0.7 |
| test_creator_rules | PASS | 7.3 |
| test_m4_proof_live_clock | PASS | 36.0 |
| test_directive_desk_live | PASS | 62.7 |
| test_creator_journey | PASS | 36.1 |
| test_valley_spell_matter | PASS | 30.4 |
| test_valley_spell_deed | PASS | 36.5 |
| test_valley_fire_crew | PASS | 34.5 |
| test_valley_spell_granary | PASS | 41.0 |
| test_valley_site_draw | PASS | 66.4 |
| test_valley_matter_perf | PASS | 112.1 |
| test_world_living_politics | PASS | 2.4 |
| test_world_living_economy | PASS | 4.5 |
| test_valley_s10_spell_wiring | PASS | 54.8 |
| test_valley_vitality | PASS | 9.4 |
| test_valley_player_words | PASS | 50.8 |
| test_ruler_war | PASS | 80.6 |
| test_ruler_save | PASS | 105.1 |
| test_takeover_anyone | PASS | 36.7 |
| test_creator_pregens | PASS | 7.8 |
| test_journey_experiences | PASS | 116.5 |
| test_valley_town_crisis | PASS | 234.6 |
| test_matter_watch_moves | PASS | 0.5 |
| test_valley_spell_hud | PASS | 31.4 |
| test_your_place | PASS | 155.6 |
| test_valley_spell_barrow | PASS | 47.4 |
| test_grounded_props | PASS | 51.2 |
| test_ws7_economy | PASS | 85.5 |
| test_ws5b_people_save | PASS | 43.7 |
| test_ws5b_granary_mesh | PASS | 80.0 |
| test_ws5b_market_price | PASS | 51.6 |
| test_ws5b_watch_pursuit | PASS | 84.6 |
| test_horse_ride | PASS | 5.1 |
| test_ride_pose | PASS | 7.1 |
| test_ws5c_one_purse | PASS | 69.3 |
| test_ws5c_granary_lights | PASS | 73.1 |
| test_flagon_door | PASS | 118.1 |
| test_valley_mounts | FAIL | 163.2 |
| test_shipped_cache | PASS | 49.7 |
| test_shipped_cache_fresh | PASS | 130.6 |
| test_door_parking | PASS | 355.4 |
| test_core_init_counts | PASS | 35.6 |
| test_world_furnished_inn | PASS | 59.8 |
| test_ws3_talk | PASS | 51.4 |
| test_ws3_dialogue_s09 | PASS | 1.5 |
| test_first_ten_minutes | PASS | 426.1 |
| test_ws3_valley_talk_live | PASS | 72.6 |
| test_orientation_line | PASS | 42.8 |
| test_first_ten_minutes_stress | PASS | 406.4 |
| test_orientation_save_and_multislot | PASS | 62.8 |
| test_ws3_hamlet_talk_live | PASS | 184.4 |
| test_talk_face_valley | FAIL | 93.6 |
| test_ws9_prop_baker | PASS | 0.3 |
| test_ws9_census_dungeon | PASS | 68.1 |
| test_orientation_live | PASS | 207.1 |
| test_ws9_census_inn | PASS | 52.4 |
| test_talk_face_hamlet | FAIL | 190.2 |
| test_ws9_census_valley | PASS | 77.7 |
| test_waystone_stones | PASS | 75.7 |
| test_prop_collision | PASS | 82.5 |
| test_ws9b_casters | PASS | 0.5 |
| test_ws9_census_hamlet | PASS | 174.1 |
| test_hamlet_people_names | PASS | 0.7 |
| test_vault_hero | PASS | 70.3 |
| test_inn_purse | PASS | 166.2 |
| test_review_spell_refusal_text | PASS | 9.1 |
| test_review_loot_rebuild | PASS | 35.5 |
| test_hamlet_resident_lod | PASS | 235.8 |
| test_review_loot_provenance_text | PASS | 1.6 |
| test_review_empty_state_refresh | PASS | 2.5 |
| test_review_props_travel | PASS | 99.8 |
| test_chronicle_sites_and_poi_events | PASS | 1.3 |
| test_review_spells_rebuild | PASS | 99.6 |
| test_region_plan | PASS | 54.8 |
| test_m_caravan_road | PASS | 36.4 |
| test_m_collectors_live | PASS | 75.4 |
| test_m_realm_watch | PASS | 45.4 |
| test_balance_telemetry | PASS | 0.5 |
| test_hardship_imprint | PASS | 1.0 |
| test_election_campaign_sim | PASS | 0.8 |
| test_four_slot_lockstep_soak | PASS | 45.8 |
| test_two_slot_valley_soak | PASS | 47.0 |
| test_save_scale_recovery_and_migration | PASS | 5.0 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 43.4 |
| test_settlement_start | PASS | 55.8 |
| test_valley_site_dungeons_live_backend | PASS | 61.7 |
| test_draw_call_count | PASS | 216.4 |
| test_m12_structure_registry_planner_coverage | PASS | 10.9 |
| test_l10n_locale_pack_override | PASS | 39.1 |
| test_valley_site_dungeon_mount | FAIL | 92.0 |
| test_m13_sdk_scaffold_roundtrip | PASS | 32.1 |
