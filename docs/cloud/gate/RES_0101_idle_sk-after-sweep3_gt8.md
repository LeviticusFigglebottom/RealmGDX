# Result 0101_idle_sk-after-sweep3_gt8 (part, 19 to come, 02:13 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_card_keeps_keys | PASS | 0 | 48 | 0 | 0 |
| test_db_kinds_e2e | PASS | 0 | 161 | 0 | 0 |
| test_db_mouths_walk | PASS | 0 | 282 | 0 | 0 |
| test_delve_e2e | PASS | 0 | 318 | 0 | 1 |
| test_hamlet_day_e2e | PASS | 0 | 277 | 0 | 1 |
| test_journey_experiences | PASS | 0 | 211 | 0 | 0 |
| test_n_battle_rest_e2e | PASS | 0 | 152 | 0 | 0 |
| test_n_rv_words_e2e | PASS | 0 | 499 | 0 | 1 |
| test_n_waking_e2e | PASS | 0 | 360 | 0 | 0 |
| test_n_weave_e2e | PASS | 0 | 404 | 0 | 1 |
| test_play_clock | PASS | 0 | 47 | 0 | 0 |
| test_sk_magic_bodies_keys | PASS | 0 | 76 | 0 | 0 |
| test_sk_reach_player | PASS | 0 | 196 | 0 | 2 |
| test_sk_schools_live | PASS | 0 | 294 | 0 | 1 |
| test_town_home_journey | PASS | 0 | 230 | 0 | 1 |
| test_vault_crypt_walk | PASS | 0 | 101 | 0 | 0 |
| test_w_court_live | PASS | 0 | 256 | 0 | 0 |
| test_w_lord_live | PASS | 0 | 772 | 0 | 1 |
| test_w_place_trade_live | PASS | 0 | 259 | 0 | 0 |
| test_ws3_hamlet_talk_live | PASS | 0 | 185 | 0 | 1 |
| test_ws3_valley_talk_live | **FAIL** | 1 | 132 | 0 | 2 |

**test_card_keeps_keys** (rc=0, 48 s)
```
```

**test_db_kinds_e2e** (rc=0, 161 s)
```
SUMMARY: 17/17 PASS, 0 FAIL
```

**test_db_mouths_walk** (rc=0, 282 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MW altar_ring hold 1: down to its door and out again
  [PASS] MW4 altar_ring hold 1: never held up
  [PASS] MW altar_ring delve 3: down to its door and out again
  [PASS] MW4 altar_ring delve 3: never held up
  [PASS] MW barrow_mound delve 3: down to its door and out again
  [PASS] MW4 barrow_mound delve 3: never held up
  [PASS] MW barrow_mound den 1: down to its door and out again
  [PASS] MW4 barrow_mound den 1: never held up
  [PASS] MW black_tower den 1: down to its door and out again
  [PASS] MW4 black_tower den 1: never held up
  [PASS] MW black_tower deep_delve 6: down to its door and out again
  [PASS] MW4 black_tower deep_delve 6: never held up
  [PASS] MW blight_crater deep_delve 6: down to its door and out again
  [PASS] MW4 blight_crater deep_delve 6: never held up
  [PASS] MW blight_crater hold 1: down to its door and out again
  [PASS] MW4 blight_crater hold 1: never held up
  [PASS] MW bone_chapel hold 1: down to its door and out again
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW bone_chapel delve 3: down to its door and out again
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW buried_street delve 3: down to its door and out again
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW buried_street den 1: down to its door and out again
  [PASS] MW4 buried_street den 1: never held up
  [PASS] MW cave_mouth den 1: down to its door and out again
  [PASS] MW4 cave_mouth den 1: never held up
  [PASS] MW cave_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [PASS] MW crypt_stair deep_delve 6: down to its door and out again
  [PASS] MW4 crypt_stair deep_delve 6: never held up
  [PASS] MW crypt_stair hold 1: down to its door and out again
  [PASS] MW4 crypt_stair hold 1: never held up
  [PASS] MW drowned_shaft hold 1: down to its door and out again
  [PASS] MW4 drowned_shaft hold 1: never held up
  [PASS] MW drowned_shaft delve 3: down to its door and out again
  [PASS] MW4 drowned_shaft delve 3: never held up
  [PASS] MW gaol_hatch delve 3: down to its door and out again
  [PASS] MW4 gaol_hatch delve 3: never held up
  [PASS] MW gaol_hatch den 1: down to its door and out again
  [PASS] MW4 gaol_hatch den 1: never held up
  [PASS] MW geode_mouth den 1: down to its door and out again
  [PASS] MW4 geode_mouth den 1: never held up
  [PASS] MW geode_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 geode_mouth deep_delve 6: never held up
  [PASS] MW hive_mound deep_delve 6: down to its door and out again
  [PASS] MW4 hive_mound deep_delve 6: never held up
  [PASS] MW hive_mound hold 1: down to its door and out again
  [PASS] MW4 hive_mound hold 1: never held up
  [PASS] MW hold_gate hold 1: down to its door and out again
  [PASS] MW4 hold_gate hold 1: never held up
  [PASS] MW hold_gate delve 3: down to its door and out again
  [PASS] MW4 hold_gate delve 3: never held up
  [PASS] MW ice_mouth delve 3: down to its door and out again
  [PASS] MW4 ice_mouth delve 3: never held up
  [PASS] MW ice_mouth den 1: down to its door and out again
  [PASS] MW4 ice_mouth den 1: never held up
  [PASS] MW lair_mouth den 1: down to its door and out again
  [PASS] MW4 lair_mouth den 1: never held up
  [PASS] MW lair_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 lair_mouth deep_delve 6: never held up
  [PASS] MW lava_tube_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 lava_tube_mouth deep_delve 6: never held up
  [PASS] MW lava_tube_mouth hold 1: down to its door and out again
  [PASS] MW4 lava_tube_mouth hold 1: never held up
  [PASS] MW library_door hold 1: down to its door and out again
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW library_door delve 3: down to its door and out again
  [PASS] MW4 library_door delve 3: never held up
  [PASS] MW manor_steps delve 3: down to its door and out again
  [PASS] MW4 manor_steps delve 3: never held up
  [PASS] MW manor_steps den 1: down to its door and out again
  [PASS] MW4 manor_steps den 1: never held up
  [PASS] MW mausoleum_door den 1: down to its door and out again
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW mausoleum_door deep_delve 6: down to its door and out again
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [PASS] MW mine_adit deep_delve 6: down to its door and out again
  [PASS] MW4 mine_adit deep_delve 6: never held up
  [PASS] MW mine_adit hold 1: down to its door and out again
  [PASS] MW4 mine_adit hold 1: never held up
  [PASS] MW nest_hole hold 1: down to its door and out again
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW nest_hole delve 3: down to its door and out again
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW roost_ledge delve 3: down to its door and out again
  [PASS] MW4 roost_ledge delve 3: never held up
  [PASS] MW roost_ledge den 1: down to its door and out again
  [PASS] MW4 roost_ledge den 1: never held up
  [PASS] MW root_door den 1: down to its door and out again
  [PASS] MW4 root_door den 1: never held up
  [PASS] MW root_door deep_delve 6: down to its door and out again
  [PASS] MW4 root_door deep_delve 6: never held up
  [PASS] MW ruined_stair deep_delve 6: down to its door and out again
  [PASS] MW4 ruined_stair deep_delve 6: never held up
  [PASS] MW ruined_stair hold 1: down to its door and out again
  [PASS] MW4 ruined_stair hold 1: never held up
  [PASS] MW sap_head hold 1: down to its door and out again
  [PASS] MW4 sap_head hold 1: never held up
  [PASS] MW sap_head delve 3: down to its door and out again
  [PASS] MW4 sap_head delve 3: never held up
  [PASS] MW sea_cave_mouth delve 3: down to its door and out again
  [PASS] MW4 sea_cave_mouth delve 3: never held up
  [PASS] MW sea_cave_mouth den 1: down to its door and out again
  [PASS] MW4 sea_cave_mouth den 1: never held up
  [PASS] MW sewer_grate den 1: down to its door and out again
  [PASS] MW4 sewer_grate den 1: never held up
  [PASS] MW sewer_grate deep_delve 6: down to its door and out again
  [PASS] MW4 sewer_grate deep_delve 6: never held up
  [PASS] MW shrine_porch deep_delve 6: down to its door and out again
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW shrine_porch hold 1: down to its door and out again
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW sink_pit hold 1: down to its door and out again
  [PASS] MW4 sink_pit hold 1: never held up
  [PASS] MW sink_pit delve 3: down to its door and out again
  [PASS] MW4 sink_pit delve 3: never held up
  [PASS] MW smoking_vent delve 3: down to its door and out again
  [PASS] MW4 smoking_vent delve 3: never held up
  [PASS] MW smoking_vent den 1: down to its door and out again
  [PASS] MW4 smoking_vent den 1: never held up
  [PASS] MW temple_steps den 1: down to its door and out again
  [PASS] MW4 temple_steps den 1: never held up
  [PASS] MW temple_steps deep_delve 6: down to its door and out again
  [PASS] MW4 temple_steps deep_delve 6: never held up
  [PASS] MW tower_door deep_delve 6: down to its door and out again
  [PASS] MW4 tower_door deep_delve 6: never held up
  [PASS] MW tower_door hold 1: down to its door and out again
  [PASS] MW4 tower_door hold 1: never held up
  [PASS] MW warren_hole hold 1: down to its door and out again
  [PASS] MW4 warren_hole hold 1: never held up
  [PASS] MW warren_hole delve 3: down to its door and out again
  [PASS] MW4 warren_hole delve 3: never held up
  [PASS] MW ziggurat_door delve 3: down to its door and out again
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW ziggurat_door den 1: down to its door and out again
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW7 cliff_dwellings, seed 0: across its forecourt to the mouth in it and out again
  [PASS] MW7 cliff_dwellings, seed 1: across its forecourt to the mouth in it and out again
  [PASS] MW7 cliff_dwellings, seed 2: across its forecourt to the mouth in it and out again
  [PASS] MW7 cliff_dwellings, seed 3: across its forecourt to the mouth in it and out again
  [PASS] MW7 cliff_dwellings, seed 4: across its forecourt to the mouth in it and out again
  [PASS] MW7 cliff_dwellings, seed 5: across its forecourt to the mouth in it and out again
  [PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of altar_ring is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 148/148 PASS, 0 FAIL
```

**test_delve_e2e** (rc=0, 318 s)
```
SUMMARY: 26/26 PASS, 0 FAIL
```

**test_hamlet_day_e2e** (rc=0, 277 s)
```
HAMLET_DAY_E2E_SUMMARY: passed=5 failed=0
```

**test_journey_experiences** (rc=0, 211 s)
```
```

**test_n_battle_rest_e2e** (rc=0, 152 s)
```
test_n_battle_rest_e2e: 8 passed, 0 failed
```

**test_n_rv_words_e2e** (rc=0, 499 s)
```
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 22 passed, 0 failed ==
```

**test_n_waking_e2e** (rc=0, 360 s)
```
test_n_waking_e2e: 46 passed, 0 failed
```

**test_n_weave_e2e** (rc=0, 404 s)
```
N_WEAVE_E2E_SUMMARY: passed=51 failed=0 total=51
```

**test_play_clock** (rc=0, 47 s)
```
```

**test_sk_magic_bodies_keys** (rc=0, 76 s)
```
```

**test_sk_reach_player** (rc=0, 196 s)
```
SK reach (player): 8/8 checks passed
```

**test_sk_schools_live** (rc=0, 294 s)
```
SK schools live, yard: 7/7 checks passed
```

**test_town_home_journey** (rc=0, 230 s)
```
TOWN HOME JOURNEY: 22/22 passed
```

**test_vault_crypt_walk** (rc=0, 101 s)
```
SUMMARY test_vault_crypt_walk: 3 passed, 0 failed
```

**test_w_court_live** (rc=0, 256 s)
```
W_COURT_SUMMARY: passed=22 failed=0 total=22
```

**test_w_lord_live** (rc=0, 772 s)
```
W_LORD_SUMMARY: passed=20 failed=0 total=20
```

**test_w_place_trade_live** (rc=0, 259 s)
```
test_wild_places_change: 5/5 passed
```

**test_ws3_hamlet_talk_live** (rc=0, 185 s)
```
```

**test_ws3_valley_talk_live** (rc=1, 132 s)
```
CHECK FAIL L3 a topic choice answers on the panel ["I said a prayer for whoever came next, and that\'s you.", "Would you carry a word to Matron Edyth for me?"]
TEST ws3_valley_talk_live FAIL (11 checks, 1 failed)
(tail)
CHECK FAIL L3 a topic choice answers on the panel ["I said a prayer for whoever came next, and that\'s you.", "Would you carry a word to Matron Edyth for me?"]
CHECK ok   L3 S09 in the live valley: portrait cell, vertical choices, text fits, upright, contrast >= 4.5 panel (655.0, 182.0) du, contrast 6.67
CHECK ok   L4 E while talking does nothing more 
CHECK ok   L4 the close key says farewell and the panel shuts, giving the keys back ["Mind the step. Wipe your feet when you come back."]
CHECK ok   L5 zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST ws3_valley_talk_live FAIL (11 checks, 1 failed)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 2 January 01:27 UTC, 40 suites: test_ws3_valley_talk_live, test_journey_experiences, test_card_keeps_keys, test_sk_magic_bodies_keys, test_db_mouths_walk, test_play_clock, test_vault_crypt_walk, test_hamlet_day_e2e, test_w_place_trade_live, test_n_weave_e2e, test_w_court_live, test_sk_schools_live, test_ws3_hamlet_talk_live, test_delve_e2e, test_db_kinds_e2e, test_n_battle_rest_e2e, test_n_waking_e2e, test_n_rv_words_e2e, test_w_lord_live, test_sk_reach_player, test_town_home_journey, test_first_evening, test_n_tavern_e2e, test_w_saved_for_live, test_w_travel_live, test_w_smith_order_live, test_w_word_given_live, test_w_collector_live, test_w_road_den_live, test_story_play_below, test_story_play_past, test_story_play_faith, test_story_play_crown, test_story_play_guilds, test_n_known_e2e, test_pack_errands_e2e, test_town_pride_journey, test_chroniclers_play, test_w_fix_luxury_live, test_w_one_ledger_journey.** What is not named here is free.

The third part of GT8's idle work on SK's join 070e4a28, behind every request. Played suites that no page of this join names.

**Reds, one by one:**

**test_ws3_valley_talk_live RED in one row of 11, L3 "a topic choice answers on the panel": the test's.** It presses `topic:smalltalk`, which the talk's menu has taken out on purpose (talk_menu.json: class "gone"). Cure: press a row that is offered, `menu:questions` and then the first question.

