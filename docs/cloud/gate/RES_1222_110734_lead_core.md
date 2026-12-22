# Result 1222_110734_lead, core part (GT2)
- branch: claude/trial-stage3, commit d6028e772ee362dca4b978f66c13a5aa75b9027b
- base: claude/overhaul-integration ae62fb98; earlier trial-stage3 cores: b033b701 (RES_1222_075632_lead_core), 295bef01 (RES_1222_094000_lead_core)
- runner: core profile, 194 rows, 3 parallel jobs on 4 cores, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. Sum of suite times 11374 s, wall about 65 min. Named suites of the request are GT's.

## Verdict
**192/194 pass; no logic failure.** The two failures are timing budgets on this headless 4-core container (numbers, not verdicts), both fail on the base ae62fb98 too. 0 SCRIPT ERROR in all 194 logs. The 295bef01 failures test_config_validator_and_calendar_hud, test_crime_chain and test_phase_r0_ui_triage now PASS; test_valley_site_dungeon_mount and both talk_face suites passed this time even under load. Only leak note: test_door_parking (PASS) still prints `WARNING: 143 ObjectDB instances were leaked at exit`.

## Failures
| suite | parallel | alone | base | failing lines |
|---|---|---|---|---|
| test_ai_round_three | FAIL 192 s | FAIL 189 s | FAIL alone | `[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build ...`; steady p95/p99 = 5.55/6.56 ms (parallel), 5.79/6.66 ms (alone); base alone 5.05/6.34 ms. Timing: needs the Windows number |
| test_valley_mounts | FAIL 175 s | PASS 139 s | FAIL alone on base (110.0 us) | `[FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 110.1 us, idle 5.6 us, live average 405.4 us` (parallel). Timing, at the budget edge here |

## All suites (seconds, parallel run)
| suite | result | s |
|---|---|---|
| mouse_capture_lint check | PASS | 6.8 |
| input_lint --strict-raw | PASS | 8.4 |
| verify_release_readiness --strict | PASS | 0.2 |
| shortcut_clash_lint check | PASS | 2.3 |
| lint_player_singleton | PASS | 1.6 |
| raw_rng_lint check | PASS | 18.2 |
| test_mod_pack_multi_layer_stress | PASS | 0.5 |
| test_commands | PASS | 0.4 |
| test_step0_core | PASS | 34.8 |
| test_theme_data | PASS | 32.5 |
| test_theme_fantasy_digest | PASS | 10.2 |
| test_zero_raw_rng_determinism | PASS | 3.2 |
| test_world_grammar | PASS | 9.3 |
| test_day_clock | PASS | 4.1 |
| test_valley_ground | PASS | 63.4 |
| test_load_paths | PASS | 21.5 |
| test_data_packs | PASS | 149.5 |
| test_valley_load_stress | PASS | 113.7 |
| test_tavern_interior | PASS | 61.5 |
| test_landmarks_dry | PASS | 59.9 |
| test_living_clock | PASS | 53.2 |
| test_config_validator_and_calendar_hud | PASS | 5.8 |
| test_config_live_people | PASS | 36.5 |
| test_config_menu_offer | PASS | 43.7 |
| test_living_clock_valley | PASS | 59.4 |
| test_config_live_combat | PASS | 2.1 |
| test_config_live_quests | PASS | 37.3 |
| test_config_live_world | PASS | 36.9 |
| test_config_live_magic | PASS | 78.2 |
| test_config_seed_worlds | PASS | 33.9 |
| test_config_chronicle_reach | PASS | 48.9 |
| test_config_live_phase_b_reach | PASS | 32.5 |
| test_config_live_wave6_reach | PASS | 36.6 |
| test_config_live_wave7a_world_systems | PASS | 17.1 |
| test_config_live_wave7b_gameplay_rules | PASS | 30.5 |
| test_config_live_wave8b_world_rules | PASS | 12.3 |
| test_config_live_wave8a_magic_history | PASS | 40.3 |
| test_config_live_wave10_culture_biomes_world | PASS | 11.0 |
| test_config_live_wave9_society_factions | PASS | 40.8 |
| test_audio_bank | PASS | 6.3 |
| test_audio_pack_146 | PASS | 2.5 |
| test_config_live_wave12_rng_salts | PASS | 45.5 |
| test_ui_skin | PASS | 6.2 |
| test_world_audio_bridge | PASS | 36.2 |
| test_hud_layout | PASS | 36.6 |
| test_config_region_reach | PASS | 207.6 |
| test_ui_safe_zone | PASS | 54.1 |
| test_panel_models | PASS | 28.1 |
| test_hub_empty_states | PASS | 30.8 |
| test_hub_window_rule | PASS | 35.7 |
| test_institutional_realm_hub | PASS | 18.5 |
| test_extended_panel_models | PASS | 35.2 |
| test_production_slice_models | PASS | 40.5 |
| test_realm_enterprise_hub | PASS | 22.2 |
| test_realm_civic_martial_hub | PASS | 21.5 |
| test_realm_artisans_hub | PASS | 18.4 |
| test_realm_agrarian_hub | PASS | 18.4 |
| test_realm_court_spectacle_hub | PASS | 17.9 |
| test_all_31_models_multi_theme_and_l10n | PASS | 41.3 |
| test_full_production_slice_skeleton_e2e | PASS | 46.2 |
| test_screen_jargon_scrub | PASS | 0.6 |
| test_realm_ledger | PASS | 51.2 |
| test_ledger_pursuits_and_mods | PASS | 36.9 |
| test_valley_extended_wiring_save | PASS | 40.0 |
| test_valley_router_purse_complete | PASS | 30.8 |
| test_valley_causal_ripples | PASS | 34.4 |
| test_m12_hub_world_ripples_e2e | PASS | 38.1 |
| test_pad_creator | PASS | 7.9 |
| test_combat_feedback_vfx | PASS | 0.5 |
| test_combat_sys | PASS | 0.9 |
| test_windup_pose_face | PASS | 20.1 |
| test_phase_r0_ui_triage | PASS | 36.4 |
| test_pad_pages | PASS | 79.1 |
| test_release_dev_gate | PASS | 154.9 |
| test_journey_continuity | PASS | 217.2 |
| test_freed_arrow_regression | PASS | 39.5 |
| test_resident_schedules | PASS | 0.8 |
| test_release_readiness | PASS | 280.9 |
| test_release_flow_probe | PASS | 112.1 |
| test_combat_brains | PASS | 53.0 |
| test_rig | PASS | 128.1 |
| test_swing_contact | PASS | 106.5 |
| test_bow_draw_pose | PASS | 2.7 |
| test_npc_kits | PASS | 3.0 |
| test_anim_events | PASS | 4.8 |
| test_enemy_telegraph | PASS | 2.2 |
| test_figures | PASS | 4.6 |
| test_ai_round_three | FAIL | 192.2 |
| test_village | PASS | 59.6 |
| test_ws8b_ranged_spells | PASS | 27.1 |
| test_ws8_dungeon_occupants | PASS | 75.6 |
| test_ws8b_species_hooks | PASS | 32.3 |
| test_ws8c_lurk_lock | PASS | 25.6 |
| test_m4_proof | PASS | 37.5 |
| test_ws8b_barrow_save | PASS | 117.7 |
| test_valley_crime_chain | PASS | 32.0 |
| test_valley_quest_board | PASS | 67.9 |
| test_valley_deeds_live | PASS | 68.2 |
| test_bandit_captain_notice | PASS | 36.2 |
| test_valley_region_on | PASS | 27.8 |
| test_m4_proof_live_clock | PASS | 38.8 |
| test_crime_chain | PASS | 1.5 |
| test_next_day | PASS | 0.8 |
| test_opening | PASS | 0.9 |
| test_ws8c_barrow_fire_save | PASS | 235.0 |
| test_creator_rules | PASS | 7.4 |
| test_directive_desk_live | PASS | 69.2 |
| test_valley_spell_matter | PASS | 30.3 |
| test_creator_journey | PASS | 32.5 |
| test_valley_spell_deed | PASS | 41.0 |
| test_valley_fire_crew | PASS | 35.5 |
| test_valley_spell_granary | PASS | 37.3 |
| test_valley_site_draw | PASS | 64.4 |
| test_valley_matter_perf | PASS | 117.9 |
| test_world_living_politics | PASS | 2.2 |
| test_valley_s10_spell_wiring | PASS | 66.2 |
| test_world_living_economy | PASS | 5.8 |
| test_valley_vitality | PASS | 8.7 |
| test_valley_player_words | PASS | 62.2 |
| test_ruler_war | PASS | 88.9 |
| test_takeover_anyone | PASS | 35.0 |
| test_ruler_save | PASS | 122.1 |
| test_creator_pregens | PASS | 7.7 |
| test_journey_experiences | PASS | 123.5 |
| test_valley_town_crisis | PASS | 227.6 |
| test_matter_watch_moves | PASS | 0.6 |
| test_valley_spell_hud | PASS | 33.9 |
| test_your_place | PASS | 188.7 |
| test_valley_spell_barrow | PASS | 63.9 |
| test_ws7_economy | PASS | 108.7 |
| test_grounded_props | PASS | 66.9 |
| test_ws5b_granary_mesh | PASS | 80.4 |
| test_ws5b_people_save | PASS | 43.0 |
| test_ws5b_market_price | PASS | 48.3 |
| test_ws5b_watch_pursuit | PASS | 83.8 |
| test_horse_ride | PASS | 4.6 |
| test_ride_pose | PASS | 5.9 |
| test_ws5c_one_purse | PASS | 77.0 |
| test_ws5c_granary_lights | PASS | 69.5 |
| test_flagon_door | PASS | 109.0 |
| test_shipped_cache | PASS | 37.8 |
| test_valley_mounts | FAIL | 175.1 |
| test_shipped_cache_fresh | PASS | 117.4 |
| test_door_parking | PASS | 369.0 |
| test_core_init_counts | PASS | 35.9 |
| test_world_furnished_inn | PASS | 60.4 |
| test_ws3_talk | PASS | 39.9 |
| test_ws3_dialogue_s09 | PASS | 1.3 |
| test_first_ten_minutes | PASS | 426.9 |
| test_ws3_valley_talk_live | PASS | 70.9 |
| test_orientation_line | PASS | 37.1 |
| test_first_ten_minutes_stress | PASS | 405.9 |
| test_orientation_save_and_multislot | PASS | 61.8 |
| test_ws3_hamlet_talk_live | PASS | 170.8 |
| test_talk_face_valley | PASS | 90.8 |
| test_ws9_prop_baker | PASS | 0.3 |
| test_ws9_census_dungeon | PASS | 59.7 |
| test_ws9_census_inn | PASS | 52.5 |
| test_orientation_live | PASS | 228.0 |
| test_talk_face_hamlet | PASS | 171.4 |
| test_ws9_census_valley | PASS | 87.7 |
| test_waystone_stones | PASS | 88.4 |
| test_prop_collision | PASS | 74.0 |
| test_ws9b_casters | PASS | 0.8 |
| test_ws9_census_hamlet | PASS | 163.6 |
| test_hamlet_people_names | PASS | 0.7 |
| test_vault_hero | PASS | 49.4 |
| test_review_loot_rebuild | PASS | 43.8 |
| test_review_spell_refusal_text | PASS | 9.4 |
| test_inn_purse | PASS | 170.6 |
| test_review_props_travel | PASS | 115.8 |
| test_review_loot_provenance_text | PASS | 0.8 |
| test_review_empty_state_refresh | PASS | 1.5 |
| test_hamlet_resident_lod | PASS | 234.3 |
| test_review_spells_rebuild | PASS | 115.3 |
| test_chronicle_sites_and_poi_events | PASS | 1.2 |
| test_m_caravan_road | PASS | 33.9 |
| test_region_plan | PASS | 46.7 |
| test_m_realm_watch | PASS | 41.3 |
| test_hardship_imprint | PASS | 0.7 |
| test_balance_telemetry | PASS | 0.3 |
| test_election_campaign_sim | PASS | 1.0 |
| test_m_collectors_live | PASS | 83.0 |
| test_two_slot_valley_soak | PASS | 41.2 |
| test_four_slot_lockstep_soak | PASS | 40.3 |
| test_save_scale_recovery_and_migration | PASS | 4.7 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 39.5 |
| test_settlement_start | PASS | 52.8 |
| test_valley_site_dungeons_live_backend | PASS | 55.9 |
| test_draw_call_count | PASS | 189.6 |
| test_m12_structure_registry_planner_coverage | PASS | 5.9 |
| test_l10n_locale_pack_override | PASS | 29.3 |
| test_m13_sdk_scaffold_roundtrip | PASS | 31.8 |
| test_valley_site_dungeon_mount | PASS | 143.5 |
