# Result 1222_122929_look, core + overhaul part (GT2)
- branch: claude/prod-look, commit d488a9fbd207bf70f291cf21beeaf2855e602ebf
- base: claude/trial-stage3 (merge-base a83a67a0); trial-stage3 d6028e77 passes all of the suites below (RES_1222_110734_lead_core.md)
- runner: core profile, 3 parallel jobs, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified

## Overhaul (done)
- `tools/ci/overhaul_checks_ci.sh`: pytest 69 passed; exit 0 (report-only).
- Gates, with the three headless probes run here (gear_clearance 19 s, terrain_dump 117 s, world_layout 48 s); perf and runtime UI need the PC (windowed):
  | gate | d488a9fb | trial-stage3 d6028e77 (static only) |
  |---|---|---|
  | rig_scale | PASS | PASS |
  | gear_clearance | PASS: 0 item/bone pairs clip past the limit (deepest 1.0 voxels) | NEEDS_PC |
  | ground_confetti | PASS: 0/3 worlds fail; region 1457 singles, 3528 tiny, 29 bumps; hamlet and valley 0 | NEEDS_PC |
  | road_vignettes | PASS: 0/6 roads fail, longest bare stretch 52 m, 28 vignettes / 1004 m | PASS |
  | perf_budget | NEEDS_PC | NEEDS_PC |
  | ui_layout | **FAIL (new)**: `game/ui/hud/helm_view.gd:29: _rect (ColorRect) anchored full-rect` is outside the allow list (HelmView from 98bc8053) | NEEDS_PC (0 full-rect outside the list) |

## Core verdict
187/194 pass in the parallel run (sum of suite times 11432 s, wall about 65 min). After reruns alone: **3 new deterministic failures** (test_data_packs, test_landmarks_dry, test_draw_call_count), 1 timing suite that the base has too, 3 that fail only under load (one of them a crash). 0 SCRIPT ERROR in all 194 logs; test_door_parking (PASS) again leaks 143 ObjectDB instances at exit.

| suite | parallel | alone | trial-stage3 d6028e77 | failing lines | verdict |
|---|---|---|---|---|---|
| test_data_packs | FAIL 157 s | FAIL 104 s | PASS | `test_data_packs: 549 passed, 20 failed`, all biome list parity: `FAIL [parity.no_packs.list.biomes]`, `[parity.example.list.biomes]`, ... `[parity.remove_then_add.list.biomes]` (all 20 scenarios) | **NEW**, likely 745024fc (the country's three biomes in a file of their own; lists 37 off / 40 on) |
| test_landmarks_dry | FAIL 92 s | FAIL 46 s | PASS | `[FAIL] approach watermill (-88.4, 22.5): ground -2.75 is not above the water level -1.60` | **NEW** (also at 3dbbd2ac and 5f16e72f) |
| test_draw_call_count | FAIL 225 s | FAIL 175 s | PASS | `FAIL every MultiMesh of the valley has a box (6 without)`; `FAIL: 37 passed, 1 failed` | **NEW**: six valley MultiMeshes without a custom AABB |
| test_ai_round_three | FAIL 158 s | - | FAIL (timing, base too) | `[R3-PERF-02]` director tick p95 budget 4 ms | timing: number only |
| test_flagon_door | CRASH (exit 134, 76 s) | PASS 88 s | PASS | `ERROR: /root: The caller thread can't call the function propagate_notification() on this node. Use call_deferred() ...` right after the banner, then `handle_crash: Program crashed with signal 11` | load-only engine race: a worker thread touches the tree. Matches "the engine race" in the PC handoff; worth finding the caller |
| test_talk_face_hamlet | FAIL 172 s | PASS 144 s | PASS | `CHECK FAIL H1 a walking resident stops within 20 frames ...` | load-flaky (seen on 295bef01 too) |
| test_hamlet_resident_lod | FAIL 221 s | PASS 167 s | PASS | `[FAIL][ratio] every resident's tick = 18.6 player ticks (max 16)` | load-flaky timing |

## All suites (seconds, parallel run)
| suite | result | s |
|---|---|---|
| mouse_capture_lint check | PASS | 5.8 |
| input_lint --strict-raw | PASS | 6.3 |
| verify_release_readiness --strict | PASS | 0.2 |
| shortcut_clash_lint check | PASS | 1.9 |
| lint_player_singleton | PASS | 1.2 |
| raw_rng_lint check | PASS | 15.5 |
| test_mod_pack_multi_layer_stress | PASS | 0.5 |
| test_commands | PASS | 0.5 |
| test_step0_core | PASS | 33.1 |
| test_theme_data | PASS | 32.8 |
| test_theme_fantasy_digest | PASS | 8.5 |
| test_zero_raw_rng_determinism | PASS | 2.9 |
| test_world_grammar | PASS | 8.3 |
| test_day_clock | PASS | 3.4 |
| test_valley_ground | PASS | 77.7 |
| test_load_paths | PASS | 19.7 |
| test_data_packs | FAIL | 157.4 |
| test_valley_load_stress | PASS | 115.5 |
| test_living_clock | PASS | 80.2 |
| test_tavern_interior | PASS | 90.3 |
| test_config_validator_and_calendar_hud | PASS | 7.9 |
| test_landmarks_dry | FAIL | 92.1 |
| test_config_live_people | PASS | 38.2 |
| test_config_menu_offer | PASS | 42.3 |
| test_living_clock_valley | PASS | 60.2 |
| test_config_live_combat | PASS | 2.4 |
| test_config_live_quests | PASS | 31.9 |
| test_config_live_world | PASS | 31.8 |
| test_config_live_magic | PASS | 71.8 |
| test_config_chronicle_reach | PASS | 43.6 |
| test_config_seed_worlds | PASS | 29.1 |
| test_water | PASS | 10.7 |
| test_config_live_phase_b_reach | PASS | 30.9 |
| test_config_live_wave6_reach | PASS | 31.0 |
| test_config_live_wave7a_world_systems | PASS | 14.6 |
| test_config_live_wave7b_gameplay_rules | PASS | 32.1 |
| test_config_live_wave8a_magic_history | PASS | 31.4 |
| test_config_live_wave8b_world_rules | PASS | 11.2 |
| test_config_live_wave9_society_factions | PASS | 53.8 |
| test_config_live_wave10_culture_biomes_world | PASS | 13.9 |
| test_config_region_reach | PASS | 278.5 |
| test_config_live_wave12_rng_salts | PASS | 48.7 |
| test_audio_pack_146 | PASS | 2.4 |
| test_audio_bank | PASS | 6.1 |
| test_ui_skin | PASS | 3.7 |
| test_world_audio_bridge | PASS | 29.2 |
| test_ui_safe_zone | PASS | 36.5 |
| test_hud_layout | PASS | 26.6 |
| test_hub_window_rule | PASS | 26.1 |
| test_hub_empty_states | PASS | 24.7 |
| test_panel_models | PASS | 27.8 |
| test_production_slice_models | PASS | 34.5 |
| test_extended_panel_models | PASS | 28.2 |
| test_institutional_realm_hub | PASS | 18.7 |
| test_realm_enterprise_hub | PASS | 20.8 |
| test_realm_civic_martial_hub | PASS | 18.9 |
| test_realm_artisans_hub | PASS | 17.7 |
| test_realm_agrarian_hub | PASS | 17.6 |
| test_config_live_look_knobs | PASS | 452.8 |
| test_realm_court_spectacle_hub | PASS | 14.9 |
| test_all_31_models_multi_theme_and_l10n | PASS | 34.5 |
| test_full_production_slice_skeleton_e2e | PASS | 38.0 |
| test_screen_jargon_scrub | PASS | 0.5 |
| test_realm_ledger | PASS | 49.0 |
| test_ledger_pursuits_and_mods | PASS | 33.5 |
| test_valley_extended_wiring_save | PASS | 35.8 |
| test_valley_router_purse_complete | PASS | 28.2 |
| test_valley_causal_ripples | PASS | 30.3 |
| test_m12_hub_world_ripples_e2e | PASS | 30.3 |
| test_pad_creator | PASS | 8.2 |
| test_combat_feedback_vfx | PASS | 0.4 |
| test_combat_sys | PASS | 1.1 |
| test_windup_pose_face | PASS | 19.7 |
| test_phase_r0_ui_triage | PASS | 31.6 |
| test_pad_pages | PASS | 69.7 |
| test_release_dev_gate | PASS | 120.7 |
| test_journey_continuity | PASS | 180.9 |
| test_freed_arrow_regression | PASS | 30.9 |
| test_resident_schedules | PASS | 1.0 |
| test_release_readiness | PASS | 239.8 |
| test_release_flow_probe | PASS | 100.5 |
| test_combat_brains | PASS | 44.5 |
| test_rig | PASS | 123.6 |
| test_swing_contact | PASS | 104.6 |
| test_bow_draw_pose | PASS | 1.9 |
| test_npc_kits | PASS | 2.9 |
| test_anim_events | PASS | 3.6 |
| test_enemy_telegraph | PASS | 1.7 |
| test_figures | PASS | 2.9 |
| test_ai_round_three | FAIL | 158.0 |
| test_ws8b_ranged_spells | PASS | 19.5 |
| test_village | PASS | 51.2 |
| test_ws8b_species_hooks | PASS | 22.5 |
| test_ws8_dungeon_occupants | PASS | 59.6 |
| test_ws8c_lurk_lock | PASS | 19.1 |
| test_m4_proof | PASS | 33.0 |
| test_ws8b_barrow_save | PASS | 90.6 |
| test_valley_crime_chain | PASS | 29.1 |
| test_valley_quest_board | PASS | 53.6 |
| test_valley_deeds_live | PASS | 65.0 |
| test_bandit_captain_notice | PASS | 35.7 |
| test_valley_region_on | PASS | 23.2 |
| test_ws8c_barrow_fire_save | PASS | 185.4 |
| test_crime_chain | PASS | 1.2 |
| test_next_day | PASS | 0.9 |
| test_opening | PASS | 0.8 |
| test_creator_rules | PASS | 6.5 |
| test_m4_proof_live_clock | PASS | 32.6 |
| test_directive_desk_live | PASS | 59.0 |
| test_creator_journey | PASS | 27.9 |
| test_valley_spell_matter | PASS | 24.8 |
| test_valley_spell_deed | PASS | 34.3 |
| test_valley_fire_crew | PASS | 32.0 |
| test_valley_spell_granary | PASS | 34.1 |
| test_valley_site_draw | PASS | 62.5 |
| test_valley_matter_perf | PASS | 105.2 |
| test_valley_s10_spell_wiring | PASS | 57.4 |
| test_world_living_politics | PASS | 1.9 |
| test_world_living_economy | PASS | 4.2 |
| test_valley_vitality | PASS | 7.8 |
| test_valley_player_words | PASS | 55.6 |
| test_ruler_war | PASS | 80.9 |
| test_takeover_anyone | PASS | 31.1 |
| test_ruler_save | PASS | 117.1 |
| test_creator_pregens | PASS | 6.3 |
| test_journey_experiences | PASS | 125.9 |
| test_valley_town_crisis | PASS | 218.6 |
| test_matter_watch_moves | PASS | 0.7 |
| test_valley_spell_hud | PASS | 31.0 |
| test_your_place | PASS | 186.5 |
| test_valley_spell_barrow | PASS | 58.7 |
| test_ws7_economy | PASS | 98.2 |
| test_grounded_props | PASS | 61.5 |
| test_ws5b_granary_mesh | PASS | 78.6 |
| test_ws5b_people_save | PASS | 37.0 |
| test_ws5b_market_price | PASS | 51.0 |
| test_ws5b_watch_pursuit | PASS | 96.4 |
| test_horse_ride | PASS | 4.4 |
| test_ws5c_one_purse | PASS | 78.9 |
| test_ride_pose | PASS | 6.3 |
| test_ws5c_granary_lights | PASS | 67.0 |
| test_flagon_door | CRASH | 75.8 |
| test_shipped_cache | PASS | 35.8 |
| test_valley_mounts | PASS | 166.2 |
| test_shipped_cache_fresh | PASS | 107.1 |
| test_door_parking | PASS | 340.8 |
| test_core_init_counts | PASS | 31.9 |
| test_world_furnished_inn | PASS | 69.6 |
| test_ws3_talk | PASS | 40.5 |
| test_ws3_dialogue_s09 | PASS | 1.6 |
| test_ws3_valley_talk_live | PASS | 71.8 |
| test_first_ten_minutes | PASS | 428.6 |
| test_orientation_line | PASS | 38.3 |
| test_first_ten_minutes_stress | PASS | 420.7 |
| test_orientation_save_and_multislot | PASS | 58.3 |
| test_ws3_hamlet_talk_live | PASS | 163.4 |
| test_talk_face_valley | PASS | 92.0 |
| test_ws9_prop_baker | PASS | 0.3 |
| test_ws9_census_dungeon | PASS | 68.2 |
| test_orientation_live | PASS | 225.9 |
| test_ws9_census_inn | PASS | 45.2 |
| test_talk_face_hamlet | FAIL | 171.7 |
| test_ws9_census_valley | PASS | 78.8 |
| test_waystone_stones | PASS | 88.0 |
| test_prop_collision | PASS | 95.4 |
| test_ws9b_casters | PASS | 0.5 |
| test_ws9_census_hamlet | PASS | 182.9 |
| test_hamlet_people_names | PASS | 0.8 |
| test_vault_hero | PASS | 65.7 |
| test_inn_purse | PASS | 172.9 |
| test_review_loot_rebuild | PASS | 35.8 |
| test_review_spell_refusal_text | PASS | 8.7 |
| test_hamlet_resident_lod | FAIL | 220.5 |
| test_review_loot_provenance_text | PASS | 1.1 |
| test_review_empty_state_refresh | PASS | 1.4 |
| test_review_props_travel | PASS | 114.9 |
| test_chronicle_sites_and_poi_events | PASS | 1.5 |
| test_review_spells_rebuild | PASS | 114.1 |
| test_region_plan | PASS | 57.6 |
| test_m_caravan_road | PASS | 32.0 |
| test_m_realm_watch | PASS | 42.1 |
| test_hardship_imprint | PASS | 1.1 |
| test_balance_telemetry | PASS | 0.3 |
| test_election_campaign_sim | PASS | 0.4 |
| test_m_collectors_live | PASS | 78.4 |
| test_two_slot_valley_soak | PASS | 42.4 |
| test_four_slot_lockstep_soak | PASS | 40.5 |
| test_save_scale_recovery_and_migration | PASS | 4.7 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 41.3 |
| test_settlement_start | PASS | 54.5 |
| test_valley_site_dungeons_live_backend | PASS | 57.8 |
| test_l10n_locale_pack_override | PASS | 33.4 |
| test_m12_structure_registry_planner_coverage | PASS | 8.2 |
| test_draw_call_count | FAIL | 225.3 |
| test_m13_sdk_scaffold_roundtrip | PASS | 28.4 |
| test_valley_site_dungeon_mount | PASS | 169.1 |
