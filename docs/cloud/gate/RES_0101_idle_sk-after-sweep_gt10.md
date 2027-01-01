# Result 0101_idle_sk-after-sweep_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **13 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 4

For GT3: these are the last 60 of what you still name as yours (18:30 UTC). You go on from the front, I take them from the back; say so if one has begun with you and I drop it. Idle work on the batch-after tip, behind every request.
**Taken by GT10, 18:31 UTC: test_royal_armoury_integrated, test_royal_apiaries_integrated, test_road_routes, test_road_killed_wayside, test_road_killed_valley, test_road_killed, test_road_encounters_integrated, test_rng, test_ripples_headless, test_review_loot_rebuild, test_register_ops_order, test_region_valley_build, test_region_switch_released, test_region_sweep, test_region_stream_cost, test_region_site_out, test_region_readers, test_region_line, test_region_lands, test_region_landforms, test_realm_enterprise_hub, test_realm_court_spectacle_hub, test_realm_civic_martial_hub, test_realm_artisans_hub, test_realm_agrarian_hub, test_r104_materials, test_qa_first_hour_and_save_fuzz_bot, test_presenter, test_post_roads_integrated, test_post_m14_world_systems, test_polder_dykes_integrated, test_playable_wave4_wiring, test_playable_wave3_wiring, test_playable_wave2_wiring, test_playable_slice_release, test_plague_medicine_integrated, test_place_troubles_journey_2, test_place_troubles_journey, test_papermill_vellum_integrated, test_pageant_fireworks_integrated, test_pack_story_play, test_pack_rules, test_pack_preset_off_e2e, test_own_stoop, test_overhaul_p3_pbr_foliage, test_optics_integrated, test_one_money_word, test_old_jetty, test_notables_integrated, test_noble_dynasties_integrated, test_no_read_back, test_n_wishes_e2e, test_n_wishes, test_n_wish_house_e2e, test_n_quarter_hours, test_n_light_hours, test_n_household_home_e2e, test_n_household_e2e, test_n_household, test_n_hound_e2e.** What is not named here is free.
**test_pack_rules R3 and R5: red twice** (every goblin gets its turn: 1 of 2; a hero who never stops swinging is set upon: 16 blows against 16). **test_region_readers:** two rows red at the first run: the digest of the 116 animals with the region off, and the names along a ride.
**STOPPED, 1 January, 20:35 UTC, on the owner's word. Not run, free for anybody (idle work, nobody asked for it):** test_region_valley_build, test_region_stream_cost, test_region_site_out, test_region_line, test_region_lands, test_region_landforms, test_realm_enterprise_hub, test_realm_court_spectacle_hub, test_realm_civic_martial_hub, test_realm_artisans_hub, test_realm_agrarian_hub, test_r104_materials, test_qa_first_hour_and_save_fuzz_bot, test_presenter, test_post_roads_integrated, test_post_m14_world_systems, test_polder_dykes_integrated, test_playable_wave4_wiring, test_playable_wave3_wiring, test_playable_wave2_wiring, test_playable_slice_release, test_plague_medicine_integrated, test_place_troubles_journey_2, test_place_troubles_journey, test_papermill_vellum_integrated, test_pageant_fireworks_integrated, test_pack_story_play, test_pack_preset_off_e2e, test_overhaul_p3_pbr_foliage, test_optics_integrated, test_one_money_word, test_notables_integrated, test_noble_dynasties_integrated, test_no_read_back, test_n_wishes_e2e, test_n_wishes, test_n_wish_house_e2e, test_n_quarter_hours, test_n_light_hours, test_n_household_home_e2e, test_n_household_e2e, test_n_household, test_n_hound_e2e, test_royal_armoury_integrated, test_royal_apiaries_integrated. test_region_readers was red once and has no repeat.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_road_routes | 070e4a28 | pass | 2 | 0.0 | 0 |
| test_road_killed_wayside | 070e4a28 | pass | 229 | 5.6 | 0 |
| test_road_killed_valley | 070e4a28 | pass | 241 | 5.8 | 0 |
| test_road_killed | 070e4a28 | pass | 313 | 5.8 | 0 |
| test_road_encounters_integrated | 070e4a28 | pass | 74 | 3.8 | 0 |
| test_rng | 070e4a28 | pass | 2 | 0.0 | 0 |
| test_ripples_headless | 070e4a28 | pass | 2 | 0.0 | 0 |
| test_review_loot_rebuild | 070e4a28 | pass | 54 | 3.7 | 0 |
| test_register_ops_order | 070e4a28 | pass | 52 | 3.8 | 0 |
| test_region_switch_released | 070e4a28 | pass | 434 | 5.6 | 0 |
| test_region_sweep | 070e4a28 | pass | 871 | 5.2 | 0 |
| test_region_readers | 070e4a28 | **FAIL** rc=1 | 151 | 4.9 | 0 |
| test_pack_rules | 070e4a28 | **FAIL** rc=1 | 102 | 4.2 | 0 |
| test_own_stoop | 070e4a28 | pass | 130 | 3.8 | 0 |
| test_old_jetty [--fixed-fps 60] | 070e4a28 | pass | 510 | 5.8 | 0 |
| test_pack_rules (once more) | 070e4a28 | **FAIL** rc=1 | 96 | 4.2 | 0 |

**test_region_readers** @ 070e4a28 (rc=1, 151 s)
```
FAIL region off: the same 116 animals, placed at setup, and the same 300 ticks as the base code (digest 4eeb36ceaf57960c, 54 bolts)
FAIL ride (0.0, 0.0) -> (900.0, 0.0): 7 names; past the square none under 60 m between two others, no A-B-A within 100 m, no Belorgard name past the square (11 changes without the hold)
35 checks, 2 failed
```

**test_pack_rules** @ 070e4a28 (rc=1, 102 s)
```
  [FAIL] [R3] Every goblin gets its turn -- 1 of 2
  [FAIL] [R5] A hero who never stops swinging is set upon: more blows, and some together or from outside his guard -- 16 blows against 16; { "begun": 16, "outside": 1, "together": 0, "who": 1, "goblins": 2, "worst_deg": 83.0 }
SUMMARY: 7/9 PASS, 2 FAIL
```

**test_pack_rules (once more)** @ 070e4a28 (rc=1, 96 s)
```
  [FAIL] [R3] Every goblin gets its turn -- 1 of 2
  [FAIL] [R5] A hero who never stops swinging is set upon: more blows, and some together or from outside his guard -- 16 blows against 16; { "begun": 16, "outside": 1, "together": 0, "who": 1, "goblins": 2, "worst_deg": 83.0 }
SUMMARY: 7/9 PASS, 2 FAIL
```
