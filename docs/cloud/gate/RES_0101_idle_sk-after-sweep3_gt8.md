# Result 0101_idle_sk-after-sweep3_gt8 (part, 34 to come, 01:34 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_card_keeps_keys | PASS | 0 | 48 | 0 | 0 |
| test_journey_experiences | PASS | 0 | 211 | 0 | 0 |
| test_play_clock | PASS | 0 | 47 | 0 | 0 |
| test_sk_magic_bodies_keys | PASS | 0 | 76 | 0 | 0 |
| test_vault_crypt_walk | PASS | 0 | 101 | 0 | 0 |
| test_ws3_valley_talk_live | **FAIL** | 1 | 132 | 0 | 2 |

**test_card_keeps_keys** (rc=0, 48 s)
```
```

**test_journey_experiences** (rc=0, 211 s)
```
```

**test_play_clock** (rc=0, 47 s)
```
```

**test_sk_magic_bodies_keys** (rc=0, 76 s)
```
```

**test_vault_crypt_walk** (rc=0, 101 s)
```
SUMMARY test_vault_crypt_walk: 3 passed, 0 failed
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

