# Result 1222_174225_lead, core rows 199 down to 140 (18:51 UTC, by GT3; GT4 has rows 1 to 139)
- branch: claude/trial-s4b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside
- **38 pass, 1 red on 12539b2e**; 34 of 54 rows done there; SCRIPT ERROR 0
- on 1625c8ad (6 rows): PASS test_m13_sdk_scaffold_roundtrip, test_m12_structure_registry_planner_coverage, test_l10n_locale_pack_override, test_valley_site_dungeons_live_backend, test_settlement_start; red under load test_valley_site_dungeon_mount 20/21, `SM14 the level behind the stair was built ahead of him; going down took 2956 ms on the main thread` (a timing; repeated on 12539b2e at the end)
- on 12539b2e, PASS (seconds): test_save_scale_recovery_and_migration 6, test_election_campaign_sim 2, test_balance_telemetry 2, test_hardship_imprint 2, test_four_slot_lockstep_soak 34, test_two_slot_valley_soak 34, test_qa_first_hour_and_save_fuzz_bot 38, test_m_caravan_road 34, test_chronicle_sites_and_poi_events 2, test_m_realm_watch 40, test_review_empty_state_refresh 2, test_review_loot_provenance_text 2, test_region_plan 50, test_m_collectors_live 127, test_review_spells_rebuild 153, test_review_props_travel 139, test_draw_call_count 280, test_review_spell_refusal_text 10, test_review_loot_rebuild 30, test_hamlet_people_names 2, test_vault_hero 46, test_ws9b_casters 2, test_prop_collision 81, test_waystone_stones 81, test_hamlet_resident_lod 206, test_inn_purse 210, test_ws9_census_dungeon 63, test_ws9_census_inn 73, test_ws9_census_hamlet 188, test_ws9_census_valley 123, test_ws9_prop_baker 2, test_talk_face_hamlet 238, test_orientation_save_and_multislot 61
- **RED test_talk_face_valley** rc=1 159s peak=2.5
```
CHECK FAIL V5 two players talk to two residents: each is held and faces their own player 10.4 / 0.0 deg, opened true true, holding harl_tenpenny, children_0; others near the second: ["children_1 2.53 m (theirs 1.80 m)"]
TEST talk_face_valley FAIL (15 checks, 1 failed)
```
