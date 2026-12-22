# Result 1222_075632_lead, core part (GT2)
- branch: claude/trial-stage3
- commit: b033b70120201df45ccd723ee357809834cd3b8d (tip at 08:50 UTC, per CLOUD_BRIEF_GT2; the request named c950405d, which is two merges older)
- base: claude/overhaul-integration ae62fb98 (merge-base)
- runner: core profile of run_godot_headless_ci.ps1 (193 rows: 6 Python + 187 Godot), 3 parallel jobs on 4 cores, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. Sum of suite times 10019 s, wall about 62 min.
- the named suites of this request are GT's (RES_1222_075632_lead.md)

## Verdict
188/193 pass in the parallel run. After rerunning each failure alone: **3 real failures, all also on the base ae62fb98** (not caused by trial-stage3), **2 load-flaky** (fail at 3 jobs, pass alone, on the branch and on the base).
- SCRIPT ERROR: 0 in all 193 logs.
- orphans: 0 failed orphan checks in the passing suites. test_door_parking (PASS, 261 s) prints `WARNING: 143 ObjectDB instances were leaked at exit`: an engine-level leak at quit, not an orphan-node check; worth a look by its owner.

## Failures
| suite | parallel | alone (branch) | alone (base ae62fb98) | failing lines |
|---|---|---|---|---|
| test_crime_chain | FAIL 1 s | FAIL 1 s | FAIL 1 s (same 4 checks) | `CHECK FAIL [resist] the carter facing away at the bar is not a witness`; `CHECK FAIL [resist] the rumour reached people who did not see it ["Rusk(h1,src Marta)"]`; the same two for [pay]; `TEST crime_chain FAIL (50 checks, 4 failed)` |
| test_phase_r0_ui_triage | FAIL 35 s | FAIL 32 s | FAIL 33 s | `[FAIL] [R0-05] NoticeToastBar multi-sentence cards (<=140px) & 5-line ArrivalDigestBanner stay compact and inside safe bounds across 4 viewports -- max_card_h=96.0px max_digest_h=398.0px`; `NoticeToastBar FAIL at (1280, 720): ... digest=[P: (413.0, 159.0), S: (454.0, 393.0)]`, same at (1600, 900) |
| test_ai_round_three | FAIL 191 s | FAIL 166 s | FAIL 171 s | timing, headless CPU, give the number not a verdict: `[FAIL] [R3-PERF-02] ... p95 <= 4 ms and p99 <= 8 ms without a rig build`; steady p95/p99 = 5.31/6.47 ms (parallel), 4.27/5.13 ms (alone, branch), 5.05/6.34 ms (alone, base); with_build p95 16.1 ms (parallel). Budget is tight for this container. |
| test_rig | FAIL 128 s | PASS 124 s | PASS 125 s | load-flaky: `FAILED fp_view: a cut crosses the view centre briefly (0 of 31 swing frames)` under 3 jobs only |
| test_valley_site_dungeon_mount | FAIL 85 s | PASS 71 s | PASS 71 s | load-flaky: `[FAIL] SM8 unmounting every level leaves no site node and no orphan Block_-1_0_0_1 (Node3D),  (Node3D voxel_overworld.gd)` and `[FAIL] SM8 two planted orphans are both counted (...)` under load only. GT saw SM8 fail on cloud-u-all 180d6825 too: the unmount check seems to race streaming/frees. |

## All suites (seconds, parallel run)
| suite | result | s |
|---|---|---|
| mouse_capture_lint check | PASS | 4.5 |
| input_lint --strict-raw | PASS | 4.7 |
| verify_release_readiness --strict | PASS | 0.1 |
| lint_player_singleton | PASS | 1.1 |
| shortcut_clash_lint check | PASS | 1.6 |
| raw_rng_lint check | PASS | 18.2 |
| test_mod_pack_multi_layer_stress | PASS | 0.4 |
| test_commands | PASS | 0.4 |
| test_step0_core | PASS | 25.8 |
| test_theme_fantasy_digest | PASS | 7.5 |
| test_zero_raw_rng_determinism | PASS | 2.5 |
| test_theme_data | PASS | 26.3 |
| test_world_grammar | PASS | 6.5 |
| test_day_clock | PASS | 2.9 |
| test_valley_ground | PASS | 54.7 |
| test_valley_load_stress | PASS | 77.4 |
| test_load_paths | PASS | 16.9 |
| test_data_packs | PASS | 120.4 |
| test_living_clock | PASS | 45.6 |
| test_landmarks_dry | PASS | 55.0 |
| test_tavern_interior | PASS | 60.3 |
| test_config_validator_and_calendar_hud | PASS | 5.7 |
| test_config_live_people | PASS | 34.3 |
| test_living_clock_valley | PASS | 47.7 |
| test_config_menu_offer | PASS | 37.8 |
| test_config_live_combat | PASS | 2.6 |
| test_config_live_quests | PASS | 32.2 |
| test_config_live_world | PASS | 34.9 |
| test_config_seed_worlds | PASS | 35.1 |
| test_config_chronicle_reach | PASS | 56.8 |
| test_config_live_magic | PASS | 91.0 |
| test_config_live_phase_b_reach | PASS | 54.5 |
| test_config_live_wave6_reach | PASS | 55.8 |
| test_config_live_wave7a_world_systems | PASS | 24.3 |
| test_config_live_wave7b_gameplay_rules | PASS | 36.2 |
| test_config_live_wave8b_world_rules | PASS | 15.7 |
| test_config_live_wave8a_magic_history | PASS | 44.7 |
| test_config_live_wave10_culture_biomes_world | PASS | 7.6 |
| test_config_live_wave9_society_factions | PASS | 43.0 |
| test_audio_bank | PASS | 7.2 |
| test_audio_pack_146 | PASS | 2.8 |
| test_config_live_wave12_rng_salts | PASS | 45.0 |
| test_ui_skin | PASS | 3.8 |
| test_world_audio_bridge | PASS | 36.2 |
| test_config_region_reach | PASS | 248.9 |
| test_ui_safe_zone | PASS | 55.4 |
| test_hud_layout | PASS | 35.4 |
| test_panel_models | PASS | 26.3 |
| test_hub_window_rule | PASS | 27.8 |
| test_hub_empty_states | PASS | 28.8 |
| test_institutional_realm_hub | PASS | 18.2 |
| test_extended_panel_models | PASS | 28.8 |
| test_production_slice_models | PASS | 36.0 |
| test_realm_enterprise_hub | PASS | 19.0 |
| test_realm_civic_martial_hub | PASS | 20.0 |
| test_realm_artisans_hub | PASS | 17.1 |
| test_realm_agrarian_hub | PASS | 18.4 |
| test_realm_court_spectacle_hub | PASS | 16.2 |
| test_all_31_models_multi_theme_and_l10n | PASS | 35.4 |
| test_full_production_slice_skeleton_e2e | PASS | 42.2 |
| test_screen_jargon_scrub | PASS | 0.7 |
| test_realm_ledger | PASS | 49.1 |
| test_ledger_pursuits_and_mods | PASS | 31.6 |
| test_valley_extended_wiring_save | PASS | 36.4 |
| test_valley_router_purse_complete | PASS | 30.0 |
| test_valley_causal_ripples | PASS | 32.2 |
| test_pad_creator | PASS | 8.0 |
| test_m12_hub_world_ripples_e2e | PASS | 33.1 |
| test_combat_feedback_vfx | PASS | 0.5 |
| test_combat_sys | PASS | 1.2 |
| test_windup_pose_face | PASS | 20.5 |
| test_phase_r0_ui_triage | FAIL | 35.2 |
| test_pad_pages | PASS | 70.6 |
| test_release_dev_gate | PASS | 130.1 |
| test_journey_continuity | PASS | 187.2 |
| test_freed_arrow_regression | PASS | 31.1 |
| test_resident_schedules | PASS | 0.7 |
| test_release_flow_probe | PASS | 99.3 |
| test_release_readiness | PASS | 274.7 |
| test_combat_brains | PASS | 57.4 |
| test_swing_contact | PASS | 107.1 |
| test_rig | FAIL | 128.1 |
| test_bow_draw_pose | PASS | 2.1 |
| test_npc_kits | PASS | 3.2 |
| test_anim_events | PASS | 4.5 |
| test_enemy_telegraph | PASS | 2.1 |
| test_figures | PASS | 4.1 |
| test_ai_round_three | FAIL | 191.0 |
| test_ws8_dungeon_occupants | PASS | 42.3 |
| test_village | PASS | 62.1 |
| test_ws8b_ranged_spells | PASS | 16.6 |
| test_ws8c_lurk_lock | PASS | 15.1 |
| test_ws8b_species_hooks | PASS | 19.1 |
| test_m4_proof | PASS | 41.6 |
| test_ws8b_barrow_save | PASS | 75.2 |
| test_valley_crime_chain | PASS | 35.4 |
| test_valley_quest_board | PASS | 66.7 |
| test_ws8c_barrow_fire_save | PASS | 135.6 |
| test_valley_deeds_live | PASS | 63.4 |
| test_bandit_captain_notice | PASS | 37.1 |
| test_valley_region_on | PASS | 26.7 |
| test_crime_chain | FAIL | 1.4 |
| test_next_day | PASS | 0.9 |
| test_opening | PASS | 0.7 |
| test_creator_rules | PASS | 9.1 |
| test_m4_proof_live_clock | PASS | 40.2 |
| test_directive_desk_live | PASS | 64.7 |
| test_creator_journey | PASS | 37.0 |
| test_valley_spell_matter | PASS | 33.5 |
| test_valley_spell_deed | PASS | 39.3 |
| test_valley_fire_crew | PASS | 38.7 |
| test_valley_spell_granary | PASS | 36.7 |
| test_valley_site_draw | PASS | 63.5 |
| test_valley_s10_spell_wiring | PASS | 53.1 |
| test_world_living_politics | PASS | 2.4 |
| test_world_living_economy | PASS | 5.0 |
| test_valley_matter_perf | PASS | 116.1 |
| test_valley_vitality | PASS | 13.6 |
| test_valley_player_words | PASS | 51.1 |
| test_takeover_anyone | PASS | 36.2 |
| test_ruler_war | PASS | 62.4 |
| test_creator_pregens | PASS | 7.6 |
| test_journey_experiences | PASS | 98.4 |
| test_valley_spell_hud | PASS | 27.1 |
| test_matter_watch_moves | PASS | 0.5 |
| test_your_place | PASS | 136.4 |
| test_valley_town_crisis | PASS | 202.6 |
| test_valley_spell_barrow | PASS | 39.2 |
| test_grounded_props | PASS | 49.4 |
| test_ws7_economy | PASS | 75.9 |
| test_ws5b_granary_mesh | PASS | 71.4 |
| test_ws5b_people_save | PASS | 35.6 |
| test_ws5b_market_price | PASS | 43.7 |
| test_ws5c_one_purse | PASS | 66.0 |
| test_ws5b_watch_pursuit | PASS | 81.2 |
| test_horse_ride | PASS | 4.0 |
| test_ride_pose | PASS | 5.4 |
| test_ws5c_granary_lights | PASS | 59.3 |
| test_flagon_door | PASS | 80.7 |
| test_shipped_cache | PASS | 34.5 |
| test_valley_mounts | PASS | 128.7 |
| test_shipped_cache_fresh | PASS | 99.8 |
| test_door_parking | PASS | 261.3 |
| test_core_init_counts | PASS | 26.3 |
| test_world_furnished_inn | PASS | 46.9 |
| test_ws3_talk | PASS | 34.7 |
| test_ws3_dialogue_s09 | PASS | 1.2 |
| test_ws3_valley_talk_live | PASS | 53.0 |
| test_first_ten_minutes | PASS | 389.9 |
| test_orientation_line | PASS | 29.9 |
| test_orientation_save_and_multislot | PASS | 40.2 |
| test_ws3_hamlet_talk_live | PASS | 138.5 |
| test_first_ten_minutes_stress | PASS | 375.9 |
| test_talk_face_valley | PASS | 100.1 |
| test_ws9_prop_baker | PASS | 0.6 |
| test_ws9_census_dungeon | PASS | 63.4 |
| test_orientation_live | PASS | 212.2 |
| test_talk_face_hamlet | PASS | 205.9 |
| test_ws9_census_inn | PASS | 49.1 |
| test_waystone_stones | PASS | 60.6 |
| test_ws9_census_valley | PASS | 76.8 |
| test_prop_collision | PASS | 68.3 |
| test_ws9b_casters | PASS | 0.5 |
| test_ws9_census_hamlet | PASS | 155.0 |
| test_hamlet_people_names | PASS | 0.6 |
| test_vault_hero | PASS | 47.8 |
| test_inn_purse | PASS | 142.1 |
| test_review_spell_refusal_text | PASS | 10.2 |
| test_review_loot_rebuild | PASS | 33.5 |
| test_review_props_travel | PASS | 82.9 |
| test_review_loot_provenance_text | PASS | 0.9 |
| test_review_empty_state_refresh | PASS | 1.3 |
| test_review_spells_rebuild | PASS | 84.0 |
| test_chronicle_sites_and_poi_events | PASS | 1.7 |
| test_hamlet_resident_lod | PASS | 214.9 |
| test_region_plan | PASS | 50.3 |
| test_m_caravan_road | PASS | 38.6 |
| test_m_collectors_live | PASS | 73.2 |
| test_hardship_imprint | PASS | 0.6 |
| test_balance_telemetry | PASS | 0.3 |
| test_election_campaign_sim | PASS | 0.6 |
| test_m_realm_watch | PASS | 39.2 |
| test_two_slot_valley_soak | PASS | 37.2 |
| test_four_slot_lockstep_soak | PASS | 40.7 |
| test_save_scale_recovery_and_migration | PASS | 5.5 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 40.4 |
| test_settlement_start | PASS | 51.3 |
| test_valley_site_dungeons_live_backend | PASS | 53.5 |
| test_l10n_locale_pack_override | PASS | 33.1 |
| test_m12_structure_registry_planner_coverage | PASS | 10.0 |
| test_draw_call_count | PASS | 195.8 |
| test_valley_site_dungeon_mount | FAIL | 84.6 |
| test_m13_sdk_scaffold_roundtrip | PASS | 30.8 |
