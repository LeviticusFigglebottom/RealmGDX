# Result 1222_201004_homeland (final for GT3's share, 23:56 UTC, by GT3)
- branch: claude/prod-home-land @ bf8dbfa4 (on trial-s4b b0ed0215); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, 3 other jobs beside; SCRIPT ERROR 0
- core: the 5 Python checks are green; shared with GT4, see the end

| suite | verdict | seconds |
|---|---|---|
| test_journey_continuity | PASS | 216 |
| test_save_released_formats | PASS | 52 |
| test_save_scale_recovery_and_migration | PASS | 6 |
| data_tools | PASS 76/76 | 690 |
| test_home_land | PASS | 549 |
| test_valley_save_behind_play | PASS | 196 |
| test_journey_experiences | PASS | 169 |
| test_your_place | PASS | 270 |
| test_launcher | PASS | 296 |
| test_config_seed_worlds | PASS | 36 |
| test_landmarks_dry | PASS | 56 |
| test_tavern_interior | PASS | 56 |
| test_shipped_cache | PASS | 40 |
| test_living_valley_integrated | PASS | 445 |
| test_config_region_reach | PASS | 470 |
| test_region_valley_build | PASS (alone, 5.1 GB) | 142 |
| test_overhaul_p4_valley_world | **FAIL 9/11: P4-06, P4-09** | 141 |

```
[FAIL] [P4-06] ... mesh_surfaces=86 multimeshes=15 ... trees=3893 cover=8278 undergrowth=651 cells50=100 bare=0 least=16
[FAIL] [P4-09] Consecutive full ValleyWorld builds produce 100% bit-identical landscape & flora SHA-256 digests -- digest=d3abcce86bbe0788 dc=101/102
```
- P4-06 is known (the floor of 8000 trees). P4-09: the digest is the same, the draw calls differ by one; GT4 saw this come and go on trial/s4b (97/96). Repeated: red 2 of 3 here (dc 101/102), red 2 of 2 on the base b0ed0215 (96/97). **Both reds are the base's.**

## Core rows 101 to 199, without the named suites, and 14 heavy rows of the first hundred (22:06 UTC; the 5 Python checks are green; the other rows 1 to 100: GT4, RES_1222_201004_homeland_gt4.md)
**104 pass, 5 red of 109; 109 done.** SCRIPT ERROR 0

PASS (seconds): test_valley_crime_chain 42, test_m4_proof 44, test_valley_quest_board 72, test_valley_deeds_live 87, test_valley_region_on 42, test_crime_chain 2, test_next_day 2, test_bandit_captain_notice 55, test_opening 2, test_m4_proof_live_clock 51, test_creator_rules 10, test_directive_desk_live 85, test_creator_journey 42, test_valley_spell_matter 56, test_valley_spell_deed 56, test_valley_fire_crew 58, test_valley_spell_granary 58, test_valley_site_draw 105, test_world_living_politics 4, test_valley_s10_spell_wiring 93, test_world_living_economy 8, test_valley_vitality 14, test_valley_player_words 89, test_takeover_anyone 48, test_ruler_war 87, test_creator_pregens 10, test_matter_watch_moves 2, test_valley_spell_hud 38, test_ruler_save 149, test_valley_spell_barrow 83, test_grounded_props 109, test_valley_town_crisis 248, test_ws7_economy 170, test_ws5b_granary_mesh 135, test_ws5b_people_save 57, test_ws5b_market_price 55, test_horse_ride 6, test_ride_pose 8, test_ws5b_watch_pursuit 117, test_ws5c_one_purse 103, test_ws5c_granary_lights 123, test_flagon_door 170, test_shipped_cache_fresh 261, test_core_init_counts 46, test_door_parking 541, test_world_furnished_inn 52, test_first_ten_minutes 490, test_ws3_dialogue_s09 2, test_ws3_talk 46, test_first_ten_minutes_stress 447, test_orientation_line 38, test_ws3_valley_talk_live 87, test_orientation_save_and_multislot 52, test_talk_face_valley 93, test_ws9_prop_baker 2, test_ws3_hamlet_talk_live 206, test_ws9_census_dungeon 60, test_ws9_census_inn 69, test_talk_face_hamlet 210, test_ws9_census_valley 83, test_orientation_live 282, test_waystone_stones 87, test_ws9b_casters 2, test_prop_collision 93, test_hamlet_people_names 2, test_vault_hero 71, test_review_spell_refusal_text 14, test_review_loot_rebuild 38, test_inn_purse 208, test_review_props_travel 173, test_review_loot_provenance_text 2, test_review_empty_state_refresh 2, test_region_plan 44, test_chronicle_sites_and_poi_events 2, test_review_spells_rebuild 149, test_m_collectors_live 89, test_m_caravan_road 30, test_hardship_imprint 2, test_balance_telemetry 2, test_election_campaign_sim 2, test_m_realm_watch 32, test_two_slot_valley_soak 30, test_four_slot_lockstep_soak 32, test_qa_first_hour_and_save_fuzz_bot 34, test_valley_site_dungeons_live_backend 42, test_settlement_start 66, test_l10n_locale_pack_override 28, test_m12_structure_registry_planner_coverage 8, test_m13_sdk_scaffold_roundtrip 28, test_draw_call_count 230, test_full_production_slice_skeleton_e2e 34, test_living_clock_valley 73, test_m12_hub_world_ripples_e2e 34, test_pad_pages 79, test_ui_safe_zone 44, test_release_dev_gate 109, test_valley_extended_wiring_save 34, test_ws8b_barrow_save 105, test_foes_come 369, test_ws8c_barrow_fire_save 218, test_release_flow_probe 131, test_valley_load_stress 91, test_release_readiness 252, test_ws9_census_hamlet~2 136

Killed for memory by this box, run again: test_ws9_census_hamlet

Green when repeated: test_hamlet_resident_lod, test_valley_matter_perf, test_valley_mounts, test_ws9_census_hamlet

**RED test_valley_matter_perf** rc=1, 172s, peak 0.7 GB
```
FAIL main-thread matter cost per frame through the fire: p95 4.686 ms <= 4 ms (median 0.168, max 24.26; sync-equivalent p95 was 128.8 ms)
SUMMARY FAIL 11/12
```

**RED test_valley_mounts** rc=1, 284s, peak 2.9 GB
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 198.0 us, idle 8.1 us, live average 369.1 us
```

**RED test_hamlet_resident_lod** rc=1, 258s, peak 4.1 GB
```
  [FAIL][ratio] every resident's tick = 17.6 player ticks (max 16)
  [FAIL][ratio] every resident's tick = 17.6 player ticks (max 16)
```

**RED test_valley_site_dungeon_mount** rc=1, 193s, peak 3.0 GB
```
  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 1911 ms on the main thread
SUMMARY: 20/21 PASS, 1 FAIL
```

**RED test_ai_round_three** rc=1, 168s, peak 2.4 GB
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 2.773, "p50": 2.583, "p95": 4.456, "p99": 5.601, "max": 20.791 } with_build={ "n": 30, "mean": 10.888, "p50": 9.929, "p95": 15.196, "p99": 21.328, "max": 21.328 } residents={ "n": 21150, "mean": 0.994, "p50": 0.896, "p95": 1.795, "p99": 2.71, "max": 16.671 } traffic={ "n": 21150, "mean": 0.806, "p50": 0.762, "p95": 1.412, "p99": 1.738, "max": 13.741 } wildlife={ "n": 21150, "mean": 0.775, "p50": 0.72, "p95": 1.126, "p99":
```

**RED test_valley_site_dungeon_mount~2** rc=1, 215s, peak 3.0 GB
```
  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 706 ms on the main thread
SUMMARY: 20/21 PASS, 1 FAIL
```

### The reds above, repeated with nothing beside them
| suite | with 3 jobs beside | alone | verdict |
|---|---|---|---|
| test_valley_matter_perf | p95 4.7 ms (limit 4) | PASS | load |
| test_valley_mounts PERF | 198 us (limit 100) | PASS, 86.4 us | load |
| test_hamlet_resident_lod | ratio 17.6 (limit 16) | PASS, 11.1 and 11.7 | load; trial-s4b alone 12.4 12.9 10.3 |
| test_ai_round_three R3-PERF-02 | p95 4.5 ms (limit 4) | not repeated | known, red on every tree here, the base too |
| test_valley_site_dungeon_mount SM14 | 1911 and 706 ms, red twice | PASS here and on the base b0ed0215, 43 and 39 ms (the order of the two not kept) | load: what is built ahead is not ready in time when four jobs share four cores; a slow PC may feel it |

**In short: no red here belongs to this branch by these suites.** One thing they did not cover: GT4 found P6B-08 (the staff's bolt and wolf 2, test_overhaul_p6b_live_combat) red since the merge of this branch, see STATUS_GT4 23:02 UTC.
