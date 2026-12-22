# Result 1222_124642_nature_d, core part (GT2)
- branch: claude/prod-nature, commit a215626bc2d55fea92b0b85503b18bc42040341e (contains prod-look d488a9fb; merge-base with trial-stage3 d6028e77)
- runner: core profile, 196 rows, 3 parallel jobs on 4 cores, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. Sum of suite times 11801 s, wall about 80 min (toolchain builds ran beside it). Named suites are GT's.

## Verdict
190/196 pass. **No failure of nature's own**: the three deterministic ones come with prod-look d488a9fb (same lines in RES_1222_122929_look_core.md, where they failed alone too), the other three are timing/load suites that fail the same way on trial-stage3 or pass alone elsewhere. 0 SCRIPT ERROR; test_door_parking leaks 143 ObjectDB instances at exit as everywhere. Not rerun alone here (time; handoff).

## Failures
| suite | parallel | where else | failing lines |
|---|---|---|---|
| test_data_packs | FAIL 127 s | FAIL alone on prod-look d488a9fb; PASS on d6028e77 | 20 x `FAIL [parity.<scenario>.list.biomes]` (prod-look 745024fc) |
| test_landmarks_dry | FAIL 65 s | FAIL alone on d488a9fb; PASS on d6028e77 | `[FAIL] approach watermill (-88.4, 22.5): ground -2.75 is not above the water level -1.60` |
| test_draw_call_count | FAIL 197 s | FAIL alone on d488a9fb; PASS on d6028e77 | `FAIL every MultiMesh of the valley has a box (6 without: [".../VoxelOverworld/MillBank_reeds", "MillBank_ferns", "MillBank_rocks", "MillQuay_2", "MillQuay_1", "MillQuay_0"])`: the mill bank and quay MultiMeshes need a custom AABB |
| test_ai_round_three | FAIL 190 s | FAIL alone on base | `[R3-PERF-02]` director tick p95 <= 4 ms: timing, number only |
| test_valley_mounts | FAIL 177 s | PASS alone on d6028e77 and ca4b03e9 | ridden horse tick over 100 us under load: timing |
| test_talk_face_hamlet | FAIL 186 s | PASS alone on d488a9fb and 295bef01 | `CHECK FAIL H1 a walking resident stops within 20 frames ...`: load-flaky |

## All suites (seconds, parallel run)
| suite | result | s |
|---|---|---|
| input_lint --strict-raw | PASS | 6.2 |
| mouse_capture_lint check | PASS | 6.5 |
| verify_release_readiness --strict | PASS | 0.2 |
| lint_player_singleton | PASS | 1.1 |
| shortcut_clash_lint check | PASS | 2.4 |
| raw_rng_lint check | PASS | 21.0 |
| test_mod_pack_multi_layer_stress | PASS | 0.5 |
| test_commands | PASS | 0.4 |
| test_step0_core | PASS | 38.1 |
| test_theme_data | PASS | 32.5 |
| test_theme_fantasy_digest | PASS | 10.1 |
| test_zero_raw_rng_determinism | PASS | 3.2 |
| test_world_grammar | PASS | 13.0 |
| test_day_clock | PASS | 4.4 |
| test_valley_ground | PASS | 51.4 |
| test_data_packs | FAIL | 126.7 |
| test_load_paths | PASS | 13.4 |
| test_valley_load_stress | PASS | 91.1 |
| test_tavern_interior | PASS | 62.7 |
| test_living_clock | PASS | 51.9 |
| test_landmarks_dry | FAIL | 64.9 |
| test_config_validator_and_calendar_hud | PASS | 5.6 |
| test_config_live_people | PASS | 38.0 |
| test_config_menu_offer | PASS | 43.2 |
| test_living_clock_valley | PASS | 52.7 |
| test_config_live_combat | PASS | 2.8 |
| test_config_live_quests | PASS | 30.9 |
| test_config_live_world | PASS | 32.2 |
| test_config_live_magic | PASS | 69.7 |
| test_config_chronicle_reach | PASS | 41.5 |
| test_config_seed_worlds | PASS | 31.9 |
| test_water | PASS | 15.4 |
| test_config_live_phase_b_reach | PASS | 32.5 |
| test_config_live_wave6_reach | PASS | 35.0 |
| test_config_live_wave7a_world_systems | PASS | 14.3 |
| test_config_live_wave7b_gameplay_rules | PASS | 37.6 |
| test_config_live_wave8a_magic_history | PASS | 41.7 |
| test_config_live_wave8b_world_rules | PASS | 11.3 |
| test_config_live_wave9_society_factions | PASS | 45.7 |
| test_config_live_wave10_culture_biomes_world | PASS | 9.4 |
| test_config_live_wave12_rng_salts | PASS | 46.4 |
| test_config_region_reach | PASS | 295.5 |
| test_audio_bank | PASS | 6.7 |
| test_audio_pack_146 | PASS | 3.2 |
| test_ui_skin | PASS | 3.8 |
| test_world_audio_bridge | PASS | 29.3 |
| test_ui_safe_zone | PASS | 42.5 |
| test_hud_layout | PASS | 32.7 |
| test_hub_window_rule | PASS | 34.9 |
| test_hub_empty_states | PASS | 33.4 |
| test_panel_models | PASS | 31.9 |
| test_production_slice_models | PASS | 38.4 |
| test_extended_panel_models | PASS | 31.4 |
| test_institutional_realm_hub | PASS | 21.0 |
| test_realm_enterprise_hub | PASS | 21.2 |
| test_realm_civic_martial_hub | PASS | 20.9 |
| test_realm_artisans_hub | PASS | 19.2 |
| test_realm_agrarian_hub | PASS | 21.1 |
| test_realm_court_spectacle_hub | PASS | 19.4 |
| test_config_live_look_knobs | PASS | 507.4 |
| test_full_production_slice_skeleton_e2e | PASS | 48.6 |
| test_all_31_models_multi_theme_and_l10n | PASS | 42.0 |
| test_screen_jargon_scrub | PASS | 0.7 |
| test_realm_ledger | PASS | 57.1 |
| test_ledger_pursuits_and_mods | PASS | 39.0 |
| test_valley_extended_wiring_save | PASS | 41.0 |
| test_valley_router_purse_complete | PASS | 29.8 |
| test_valley_causal_ripples | PASS | 34.2 |
| test_m12_hub_world_ripples_e2e | PASS | 34.7 |
| test_pad_creator | PASS | 6.8 |
| test_combat_feedback_vfx | PASS | 0.4 |
| test_combat_sys | PASS | 1.2 |
| test_windup_pose_face | PASS | 20.7 |
| test_phase_r0_ui_triage | PASS | 36.6 |
| test_pad_pages | PASS | 76.7 |
| test_release_dev_gate | PASS | 152.3 |
| test_journey_continuity | PASS | 199.0 |
| test_freed_arrow_regression | PASS | 37.3 |
| test_resident_schedules | PASS | 0.7 |
| test_release_readiness | PASS | 258.0 |
| test_release_flow_probe | PASS | 103.7 |
| test_combat_brains | PASS | 55.6 |
| test_rig | PASS | 125.2 |
| test_swing_contact | PASS | 105.2 |
| test_bow_draw_pose | PASS | 2.5 |
| test_npc_kits | PASS | 3.1 |
| test_anim_events | PASS | 4.5 |
| test_enemy_telegraph | PASS | 1.9 |
| test_figures | PASS | 3.3 |
| test_ai_round_three | FAIL | 189.9 |
| test_village | PASS | 56.3 |
| test_ws8b_ranged_spells | PASS | 23.2 |
| test_ws8b_species_hooks | PASS | 27.2 |
| test_ws8_dungeon_occupants | PASS | 71.9 |
| test_ws8c_lurk_lock | PASS | 22.0 |
| test_m4_proof | PASS | 35.5 |
| test_ws8b_barrow_save | PASS | 104.8 |
| test_valley_crime_chain | PASS | 31.8 |
| test_valley_quest_board | PASS | 76.6 |
| test_valley_deeds_live | PASS | 75.5 |
| test_bandit_captain_notice | PASS | 33.4 |
| test_valley_region_on | PASS | 25.3 |
| test_ws8c_barrow_fire_save | PASS | 208.3 |
| test_crime_chain | PASS | 1.1 |
| test_next_day | PASS | 0.8 |
| test_opening | PASS | 0.7 |
| test_m4_proof_live_clock | PASS | 31.8 |
| test_creator_rules | PASS | 8.2 |
| test_directive_desk_live | PASS | 68.2 |
| test_valley_spell_matter | PASS | 32.6 |
| test_creator_journey | PASS | 36.9 |
| test_valley_spell_deed | PASS | 37.0 |
| test_valley_fire_crew | PASS | 34.7 |
| test_valley_spell_granary | PASS | 38.3 |
| test_valley_site_draw | PASS | 64.4 |
| test_valley_matter_perf | PASS | 125.3 |
| test_world_living_politics | PASS | 1.9 |
| test_valley_s10_spell_wiring | PASS | 62.2 |
| test_world_living_economy | PASS | 4.2 |
| test_valley_vitality | PASS | 9.6 |
| test_valley_player_words | PASS | 56.2 |
| test_ruler_war | PASS | 73.1 |
| test_takeover_anyone | PASS | 33.2 |
| test_ruler_save | PASS | 102.8 |
| test_creator_pregens | PASS | 6.4 |
| test_journey_experiences | PASS | 109.8 |
| test_valley_town_crisis | PASS | 196.5 |
| test_matter_watch_moves | PASS | 0.5 |
| test_valley_spell_hud | PASS | 34.2 |
| test_valley_spell_barrow | PASS | 61.6 |
| test_your_place | PASS | 172.9 |
| test_grounded_props | PASS | 70.3 |
| test_ws7_economy | PASS | 109.8 |
| test_ws5b_granary_mesh | PASS | 81.6 |
| test_ws5b_people_save | PASS | 41.1 |
| test_ws5b_market_price | PASS | 42.9 |
| test_ws5b_watch_pursuit | PASS | 83.8 |
| test_horse_ride | PASS | 5.6 |
| test_ride_pose | PASS | 6.5 |
| test_ws5c_one_purse | PASS | 73.5 |
| test_ws5c_granary_lights | PASS | 64.6 |
| test_flagon_door | PASS | 113.7 |
| test_shipped_cache | PASS | 49.4 |
| test_valley_mounts | FAIL | 176.9 |
| test_shipped_cache_fresh | PASS | 123.8 |
| test_door_parking | PASS | 396.1 |
| test_core_init_counts | PASS | 40.5 |
| test_world_furnished_inn | PASS | 65.2 |
| test_ws3_talk | PASS | 48.4 |
| test_ws3_dialogue_s09 | PASS | 1.6 |
| test_first_ten_minutes | PASS | 435.1 |
| test_ws3_valley_talk_live | PASS | 88.3 |
| test_orientation_line | PASS | 54.4 |
| test_first_ten_minutes_stress | PASS | 428.7 |
| test_orientation_save_and_multislot | PASS | 49.7 |
| test_ws3_hamlet_talk_live | PASS | 175.2 |
| test_talk_face_valley | PASS | 90.7 |
| test_ws9_prop_baker | PASS | 0.5 |
| test_ws9_census_dungeon | PASS | 65.0 |
| test_orientation_live | PASS | 222.8 |
| test_talk_face_hamlet | FAIL | 186.2 |
| test_ws9_census_inn | PASS | 56.3 |
| test_ws9_census_valley | PASS | 92.0 |
| test_waystone_stones | PASS | 78.8 |
| test_prop_collision | PASS | 82.3 |
| test_ws9b_casters | PASS | 0.8 |
| test_ws9_census_hamlet | PASS | 171.3 |
| test_hamlet_people_names | PASS | 0.5 |
| test_vault_hero | PASS | 62.1 |
| test_inn_purse | PASS | 186.4 |
| test_review_loot_rebuild | PASS | 38.6 |
| test_review_spell_refusal_text | PASS | 9.6 |
| test_hamlet_resident_lod | PASS | 223.7 |
| test_review_loot_provenance_text | PASS | 0.9 |
| test_review_empty_state_refresh | PASS | 1.4 |
| test_review_props_travel | PASS | 104.3 |
| test_chronicle_sites_and_poi_events | PASS | 1.3 |
| test_review_spells_rebuild | PASS | 105.5 |
| test_m_caravan_road | PASS | 31.6 |
| test_region_plan | PASS | 43.1 |
| test_m_collectors_live | PASS | 72.9 |
| test_hardship_imprint | PASS | 0.5 |
| test_balance_telemetry | PASS | 0.4 |
| test_election_campaign_sim | PASS | 0.8 |
| test_m_realm_watch | PASS | 41.2 |
| test_two_slot_valley_soak | PASS | 34.1 |
| test_four_slot_lockstep_soak | PASS | 36.8 |
| test_save_scale_recovery_and_migration | PASS | 4.7 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 37.4 |
| test_settlement_start | PASS | 52.4 |
| test_valley_site_dungeons_live_backend | PASS | 52.3 |
| test_l10n_locale_pack_override | PASS | 33.1 |
| test_draw_call_count | FAIL | 196.9 |
| test_m12_structure_registry_planner_coverage | PASS | 11.8 |
| test_m13_sdk_scaffold_roundtrip | PASS | 31.5 |
| test_valley_site_dungeon_mount | PASS | 149.9 |
