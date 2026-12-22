# Result 1222_100708_perf-town2, core part (GT2)
- branch: claude/prod-perf-graphics, commit ca4b03e9b9dec107cacbefd609d220c28787c23c
- base: claude/trial-stage3 b033b701 (merge-base; its core is RES_1222_075632_lead_core.md)
- runner: core profile, 193 rows, 3 parallel jobs on 4 cores, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. Sum of suite times 11004 s, wall about 62 min. Named suites are GT's.

## Verdict
188/193 pass in the parallel run. After reruns alone: **1 new deterministic failure (test_ws9_census_valley)**; 3 failures the base b033b701 has too (crime_chain, phase_r0_ui_triage, ai_round_three timing; all three fixed or unchanged on trial-stage3 d6028e77: merge it); test_valley_mounts timing under load only. 0 SCRIPT ERROR. test_door_parking leaks 143 ObjectDB instances at exit as on the base; **new: test_draw_call_count (PASS) leaks 1 ObjectDB instance at exit** (`WARNING: 1 ObjectDB instance was leaked at exit`; clean on b033b701).

## Failures
| suite | parallel | alone | base b033b701 | failing lines | verdict |
|---|---|---|---|---|---|
| test_ws9_census_valley | FAIL 78 s | FAIL 66 s | PASS 77 s | `[FAIL][estimate_worst_heading] estimate_worst_heading = 35 (budget 28)` | **NEW**: the valley census over the worst heading counts 35 against a budget of 28; likely the town houses drawn for the whole town / far forms (9bc179e7, 28ccc4dd, b639888a). Raise the budget with a reason or cut the count |
| test_crime_chain | FAIL 1 s | - | FAIL | 4 x `CHECK FAIL [resist]/[pay] ... not a witness / the rumour reached people who did not see it` | base has it; fixed on trial-stage3 (2307b8aa) |
| test_phase_r0_ui_triage | FAIL 35 s | - | FAIL | `[FAIL] [R0-05] ... max_digest_h=398.0px` | base has it; fixed on trial-stage3 (2307b8aa) |
| test_ai_round_three | FAIL 187 s | - | FAIL | `[R3-PERF-02]` director tick p95 <= 4 ms | timing, base too: number only |
| test_valley_mounts | FAIL 158 s | PASS 119 s | PASS | `[FAIL] PERF :: a ridden horse tick costs under 100 us ...` | timing under load |

## All suites (seconds, parallel run)
| suite | result | s |
|---|---|---|
| mouse_capture_lint check | PASS | 5.2 |
| input_lint --strict-raw | PASS | 6.5 |
| verify_release_readiness --strict | PASS | 0.2 |
| shortcut_clash_lint check | PASS | 1.5 |
| lint_player_singleton | PASS | 1.0 |
| raw_rng_lint check | PASS | 14.7 |
| test_mod_pack_multi_layer_stress | PASS | 0.4 |
| test_commands | PASS | 0.4 |
| test_step0_core | PASS | 29.9 |
| test_theme_data | PASS | 27.2 |
| test_theme_fantasy_digest | PASS | 8.0 |
| test_zero_raw_rng_determinism | PASS | 2.6 |
| test_world_grammar | PASS | 9.0 |
| test_day_clock | PASS | 3.5 |
| test_valley_ground | PASS | 58.4 |
| test_valley_load_stress | PASS | 88.2 |
| test_load_paths | PASS | 18.1 |
| test_data_packs | PASS | 142.1 |
| test_tavern_interior | PASS | 92.6 |
| test_landmarks_dry | PASS | 93.9 |
| test_living_clock | PASS | 80.2 |
| test_config_validator_and_calendar_hud | PASS | 5.2 |
| test_config_live_people | PASS | 39.4 |
| test_living_clock_valley | PASS | 53.1 |
| test_config_menu_offer | PASS | 53.4 |
| test_config_live_combat | PASS | 3.4 |
| test_config_live_quests | PASS | 40.8 |
| test_config_live_world | PASS | 41.6 |
| test_config_seed_worlds | PASS | 35.4 |
| test_config_chronicle_reach | PASS | 51.2 |
| test_config_live_magic | PASS | 88.4 |
| test_config_live_phase_b_reach | PASS | 29.1 |
| test_config_live_wave6_reach | PASS | 31.5 |
| test_config_live_wave7a_world_systems | PASS | 15.1 |
| test_config_live_wave7b_gameplay_rules | PASS | 33.7 |
| test_config_live_wave8b_world_rules | PASS | 12.6 |
| test_config_live_wave8a_magic_history | PASS | 37.3 |
| test_config_live_wave10_culture_biomes_world | PASS | 11.2 |
| test_config_live_wave9_society_factions | PASS | 46.8 |
| test_audio_bank | PASS | 6.6 |
| test_audio_pack_146 | PASS | 3.0 |
| test_config_live_wave12_rng_salts | PASS | 46.4 |
| test_ui_skin | PASS | 4.9 |
| test_world_audio_bridge | PASS | 34.8 |
| test_ui_safe_zone | PASS | 56.9 |
| test_config_region_reach | PASS | 205.3 |
| test_hud_layout | PASS | 34.1 |
| test_hub_window_rule | PASS | 32.5 |
| test_hub_empty_states | PASS | 30.5 |
| test_panel_models | PASS | 32.0 |
| test_institutional_realm_hub | PASS | 17.7 |
| test_extended_panel_models | PASS | 29.0 |
| test_production_slice_models | PASS | 38.2 |
| test_realm_enterprise_hub | PASS | 21.5 |
| test_realm_civic_martial_hub | PASS | 18.6 |
| test_realm_artisans_hub | PASS | 21.7 |
| test_realm_agrarian_hub | PASS | 20.1 |
| test_realm_court_spectacle_hub | PASS | 20.9 |
| test_all_31_models_multi_theme_and_l10n | PASS | 37.0 |
| test_full_production_slice_skeleton_e2e | PASS | 42.6 |
| test_screen_jargon_scrub | PASS | 0.6 |
| test_realm_ledger | PASS | 54.9 |
| test_ledger_pursuits_and_mods | PASS | 39.6 |
| test_valley_extended_wiring_save | PASS | 40.9 |
| test_valley_router_purse_complete | PASS | 33.1 |
| test_valley_causal_ripples | PASS | 31.1 |
| test_pad_creator | PASS | 7.9 |
| test_m12_hub_world_ripples_e2e | PASS | 35.7 |
| test_combat_feedback_vfx | PASS | 0.5 |
| test_combat_sys | PASS | 1.0 |
| test_windup_pose_face | PASS | 20.4 |
| test_phase_r0_ui_triage | FAIL | 34.5 |
| test_pad_pages | PASS | 68.8 |
| test_release_dev_gate | PASS | 137.8 |
| test_journey_continuity | PASS | 184.9 |
| test_freed_arrow_regression | PASS | 34.3 |
| test_resident_schedules | PASS | 1.1 |
| test_release_flow_probe | PASS | 100.0 |
| test_release_readiness | PASS | 276.2 |
| test_combat_brains | PASS | 60.6 |
| test_rig | PASS | 127.8 |
| test_swing_contact | PASS | 107.9 |
| test_bow_draw_pose | PASS | 1.9 |
| test_npc_kits | PASS | 3.0 |
| test_anim_events | PASS | 4.4 |
| test_enemy_telegraph | PASS | 1.6 |
| test_figures | PASS | 3.1 |
| test_ai_round_three | FAIL | 187.3 |
| test_ws8_dungeon_occupants | PASS | 43.5 |
| test_village | PASS | 59.2 |
| test_ws8b_ranged_spells | PASS | 17.7 |
| test_ws8b_species_hooks | PASS | 18.8 |
| test_ws8c_lurk_lock | PASS | 17.2 |
| test_m4_proof | PASS | 38.6 |
| test_ws8b_barrow_save | PASS | 69.5 |
| test_valley_crime_chain | PASS | 32.5 |
| test_valley_quest_board | PASS | 67.7 |
| test_ws8c_barrow_fire_save | PASS | 135.3 |
| test_valley_deeds_live | PASS | 72.4 |
| test_bandit_captain_notice | PASS | 44.1 |
| test_valley_region_on | PASS | 33.9 |
| test_crime_chain | FAIL | 1.3 |
| test_next_day | PASS | 0.9 |
| test_opening | PASS | 0.7 |
| test_creator_rules | PASS | 7.6 |
| test_m4_proof_live_clock | PASS | 44.3 |
| test_creator_journey | PASS | 40.5 |
| test_directive_desk_live | PASS | 72.5 |
| test_valley_spell_matter | PASS | 39.4 |
| test_valley_fire_crew | PASS | 39.5 |
| test_valley_spell_deed | PASS | 41.5 |
| test_valley_spell_granary | PASS | 38.3 |
| test_valley_site_draw | PASS | 67.1 |
| test_valley_s10_spell_wiring | PASS | 53.9 |
| test_world_living_politics | PASS | 2.1 |
| test_world_living_economy | PASS | 5.6 |
| test_valley_matter_perf | PASS | 117.7 |
| test_valley_vitality | PASS | 11.9 |
| test_valley_player_words | PASS | 55.8 |
| test_takeover_anyone | PASS | 42.4 |
| test_ruler_war | PASS | 70.3 |
| test_creator_pregens | PASS | 7.7 |
| test_journey_experiences | PASS | 110.9 |
| test_valley_spell_hud | PASS | 29.6 |
| test_matter_watch_moves | PASS | 0.5 |
| test_your_place | PASS | 150.6 |
| test_valley_town_crisis | PASS | 222.9 |
| test_valley_spell_barrow | PASS | 43.9 |
| test_grounded_props | PASS | 47.7 |
| test_ws7_economy | PASS | 76.8 |
| test_ws5b_people_save | PASS | 45.1 |
| test_ws5b_granary_mesh | PASS | 77.8 |
| test_ws5b_market_price | PASS | 58.8 |
| test_ws5b_watch_pursuit | PASS | 86.7 |
| test_horse_ride | PASS | 4.2 |
| test_ride_pose | PASS | 5.8 |
| test_ws5c_one_purse | PASS | 76.1 |
| test_ws5c_granary_lights | PASS | 74.6 |
| test_flagon_door | PASS | 94.3 |
| test_shipped_cache | PASS | 50.4 |
| test_valley_mounts | FAIL | 157.8 |
| test_shipped_cache_fresh | PASS | 163.7 |
| test_door_parking | PASS | 391.5 |
| test_core_init_counts | PASS | 33.2 |
| test_world_furnished_inn | PASS | 55.1 |
| test_ws3_talk | PASS | 40.7 |
| test_ws3_dialogue_s09 | PASS | 2.0 |
| test_first_ten_minutes | PASS | 460.2 |
| test_ws3_valley_talk_live | PASS | 74.9 |
| test_orientation_line | PASS | 41.2 |
| test_first_ten_minutes_stress | PASS | 424.0 |
| test_orientation_save_and_multislot | PASS | 57.4 |
| test_ws3_hamlet_talk_live | PASS | 174.1 |
| test_talk_face_valley | PASS | 90.7 |
| test_ws9_prop_baker | PASS | 0.3 |
| test_ws9_census_dungeon | PASS | 67.9 |
| test_orientation_live | PASS | 201.7 |
| test_ws9_census_inn | PASS | 52.9 |
| test_talk_face_hamlet | PASS | 183.3 |
| test_ws9_census_valley | FAIL | 77.5 |
| test_waystone_stones | PASS | 71.3 |
| test_prop_collision | PASS | 91.8 |
| test_ws9b_casters | PASS | 0.8 |
| test_ws9_census_hamlet | PASS | 194.5 |
| test_hamlet_people_names | PASS | 0.6 |
| test_vault_hero | PASS | 76.1 |
| test_inn_purse | PASS | 188.9 |
| test_review_spell_refusal_text | PASS | 9.9 |
| test_review_loot_rebuild | PASS | 31.9 |
| test_review_props_travel | PASS | 100.8 |
| test_review_loot_provenance_text | PASS | 0.9 |
| test_review_empty_state_refresh | PASS | 1.5 |
| test_hamlet_resident_lod | PASS | 254.9 |
| test_chronicle_sites_and_poi_events | PASS | 1.6 |
| test_review_spells_rebuild | PASS | 106.6 |
| test_region_plan | PASS | 55.0 |
| test_m_caravan_road | PASS | 36.6 |
| test_m_collectors_live | PASS | 78.2 |
| test_hardship_imprint | PASS | 0.7 |
| test_balance_telemetry | PASS | 0.4 |
| test_election_campaign_sim | PASS | 0.6 |
| test_m_realm_watch | PASS | 44.9 |
| test_two_slot_valley_soak | PASS | 39.0 |
| test_four_slot_lockstep_soak | PASS | 37.7 |
| test_save_scale_recovery_and_migration | PASS | 4.8 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 35.9 |
| test_settlement_start | PASS | 46.1 |
| test_valley_site_dungeons_live_backend | PASS | 57.4 |
| test_draw_call_count | PASS | 193.4 |
| test_l10n_locale_pack_override | PASS | 34.9 |
| test_m12_structure_registry_planner_coverage | PASS | 8.5 |
| test_valley_site_dungeon_mount | PASS | 84.0 |
| test_m13_sdk_scaffold_roundtrip | PASS | 27.4 |
