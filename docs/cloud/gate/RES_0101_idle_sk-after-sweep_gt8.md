# Result 0101_idle_sk-after-sweep_gt8 (part, 34 to come, 19:40 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_config_live_wave10_culture_biomes_world | PASS | 0 | 55 | 0 | 1 |
| test_keys_come_back_pairs_1 | PASS | 0 | 192 | 0 | 0 |
| test_keys_come_back_valley_pairs | PASS | 0 | 262 | 0 | 1 |
| test_keys_come_back_valley_rest | PASS | 0 | 214 | 0 | 0 |
| test_n_band_e2e | PASS | 0 | 386 | 0 | 1 |
| test_n_healer_e2e | PASS | 0 | 174 | 0 | 0 |
| test_n_horse_e2e | PASS | 0 | 376 | 0 | 1 |
| test_n_orders_e2e | PASS | 0 | 299 | 0 | 1 |
| test_pack_preset_e2e | PASS | 0 | 223 | 0 | 1 |
| test_save_behind_play | PASS | 0 | 1466 | 0 | 0 |
| test_story_play_below_2 | **FAIL** | 1 | 1689 | 0 | 1 |
| test_story_play_past_2 | PASS | 0 | 793 | 0 | 1 |
| test_town_election_day | **FAIL** | 1 | 279 | 0 | 0 |
| test_town_election_day_probe | **FAIL** | 1 | 167 | 0 | 1 |
| test_two_journeys | PASS | 0 | 409 | 0 | 0 |
| test_we_camp_journey | PASS | 0 | 325 | 0 | 1 |
| test_wild_evenings_journey | **FAIL** | 1 | 1098 | 0 | 1 |
| test_wild_evenings_journey_probe | **FAIL** | 1 | 302 | 0 | 1 |

**test_config_live_wave10_culture_biomes_world** (rc=0, 55 s)
```
```

**test_keys_come_back_pairs_1** (rc=0, 192 s)
```
=== test_keys_come_back, flagon, pairs 1 of 5: 50 passed, 0 failed ===
```

**test_keys_come_back_valley_pairs** (rc=0, 262 s)
```
=== test_keys_come_back, valley, pairs 1 of 1: 229 passed, 0 failed ===
```

**test_keys_come_back_valley_rest** (rc=0, 214 s)
```
=== test_keys_come_back, valley, rest 1 of 1: 78 passed, 0 failed ===
```

**test_n_band_e2e** (rc=0, 386 s)
```
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 30 passed, 0 failed ==
```

**test_n_healer_e2e** (rc=0, 174 s)
```
test_n_healer_e2e: 5 passed, 0 failed
```

**test_n_horse_e2e** (rc=0, 376 s)
```
test_n_horse_e2e: 13 passed, 0 failed
```

**test_n_orders_e2e** (rc=0, 299 s)
```
test_n_orders_e2e: 9 passed, 0 failed
```

**test_pack_preset_e2e** (rc=0, 223 s)
```
```

**test_save_behind_play** (rc=0, 1466 s)
```
```

**test_story_play_below_2** (rc=1, 1689 s)
```
  STEP 47 [d9 09:00 3502 MB] (-21,-22) sleep at the Flagon (E on the forecourt) (the goal line says when: 'The Thing Below: ask Ansel of Alenven who shut the barrow, and why, on the green, tomorrow') => HUD said '[@interact] Ask for a bed for the night'; clock +1560 min; The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (3-0). The watch pays up to hal | goal 'The Thing Below: ask Ansel of Alenven who shut the barrow, and why, on the green, tomorrow.' | prompt '[@interact] Ask for a bed for the night'
FAIL P8 the town says something of it  [[{ "who": "brannoc", "kind": "stories", "text": "Somebody should have said something. I said so at the time. Not loudly.", "day": 4 }]]
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_past_2** (rc=0, 793 s)
```
  STEP 49 [d9 07:00 3509 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (lives on, day 3 after the ending) => HUD said '[@interact] Ask for a bed for the night'; clock +960 min; The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (3-0). The watch pays up to hal | goal 'Halafell, north of here: somebody cuts the nets there, every night.' | prompt '[@interact] Look at the bed'
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_town_election_day** (rc=1, 279 s)
```
FAIL ED1p planted: at 21.2 h of the eve nobody speaks of it yet
FAIL ED2 the evening before (21.3 h, after 15 nights) the inn's card and the board name them
FAIL ED3 at 21.3 h nothing yet, at 21.4 h a table and two candidates, and the seven who vote on the square  [[], crowd 0]
TOWN ELECTION DAY: 2/5 passed
```

**test_town_election_day_probe** (rc=1, 167 s)
```
FAIL ED1p planted: at 20.2 h of the eve nobody speaks of it yet
FAIL ED2 the evening before (20.3 h, after 3 nights) the inn's card and the board name them
FAIL ED3 at 20.4 h nothing yet, at 20.4 h a table and two candidates, and the seven who vote on the square  [[], crowd 0]
TOWN ELECTION DAY: 2/5 passed
```

**test_two_journeys** (rc=0, 409 s)
```
SUMMARY test_two_journeys: 9 passed, 0 failed
```

**test_we_camp_journey** (rc=0, 325 s)
```
    TOAST [d6 09:12] Belorgard's fever has passed. Those who had it are up and about again.
    TOAST [d15 09:15] Belorgard's fever has passed. Those who had it are up and about again.
PASS KJ7 no SCRIPT ERROR; never through the floor  [0 []]
WE CAMP JOURNEY: 11/11 passed
```

**test_wild_evenings_journey** (rc=1, 1098 s)
```
PASS EJ6 old_empire: no SCRIPT ERROR  [[]]
FAIL EJ2 dark_age: the prompt names them, E opens the card with its words and answers  [[]; prompt '[@interact] Speak with the woman carrying fire']
test_wild_evenings_journey (old_empire,dark_age, seed 11): 13/14 passed
```

**test_wild_evenings_journey_probe** (rc=1, 302 s)
```
FAIL EJ2 dark_age: the prompt names them, E opens the card with its words and answers  [[]; prompt '[@interact] Speak with the woman carrying fire']
test_wild_evenings_journey (dark_age, seed 11): 3/4 passed
(tail)
GT8 step 13: clock 2875273, he (359.3106, 16.53277, 19.7821), they (362.0071, 16.31214, 21.6657) (3.3 m off in plan, -0.2 up), screen , still there false moved to 
  CARD dark_age

FAIL EJ2 dark_age: the prompt names them, E opens the card with its words and answers  [[]; prompt '[@interact] Speak with the woman carrying fire']
walk: keys 45, step 4, tp 0; 237 s
test_wild_evenings_journey (dark_age, seed 11): 3/4 passed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 18:16 UTC, 50 suites: test_save_behind_play, test_two_journeys, test_we_camp_journey, test_story_play_past_2, test_n_horse_e2e, test_n_band_e2e, test_config_live_wave10_culture_biomes_world, test_n_healer_e2e, test_town_election_day, test_keys_come_back_pairs_1, test_wild_evenings_journey, test_pack_preset_e2e, test_keys_come_back_valley_rest, test_n_orders_e2e, test_story_play_below_2, test_keys_come_back_valley_pairs, test_wild_encounters_journey, test_sk_lore_keys, test_directive_desk_live, test_w_forge_game_live, test_config_live_world, test_sk_trees_live, test_keys_come_back_pairs_3, test_keys_come_back_over_1, test_n_share_e2e, test_story_play_guilds_2, test_keys_photo, test_dg_perils_dead_e2e, test_dg_works_e2e, test_config_live_look_knobs, test_w_stray_live, test_border_walk_2, test_w_table_live, test_sk_presence_keys, test_config_live_wave8b_world_rules, test_config_live_wave9_society_factions, test_keys_come_back_valley, test_we_places_journey, test_border_walk_4, test_pack_dungeon_e2e, test_w_fix_ruler_live, test_story_play_crown_2, test_n_horse_market_e2e, test_story_play_faith_2, test_keys_photo_valley, test_town_blessing_live, test_config_live_wave8a_magic_history, test_n_mixed_week_e2e, test_n_wading_e2e, test_wild_evenings_journey_3.** What is not named here is free.

Idle work on SK's join 070e4a28, behind every request. These are played suites (live, journey, e2e, keys) that no page of this join names, and that were last run on 29 December. GT3, GT5 and GT9 have the rest of the sweep; nothing of theirs is in here.

**Reds, one by one:**

**test_town_election_day RED, 2 of 5 (ED1p, ED2, ED3), and the same three on the named head 66d7fd8655: not the join's, the test never gets to bed.** Its `_night` opens the inn's card in the evening and clicks "beds". By a probe no card opens there at all (no rows, no body, in every try), so after "15 nights" it is still the first evening and election day never comes. The Flagon is a hall of its own now and beds are had inside. Cure: pass the nights as test_life_regard does (`LJ.stand_for_rest`, E, `LJ.wait_to_night`, `LJ.answer_inn`). What election day itself does is therefore not tested on either tree.

