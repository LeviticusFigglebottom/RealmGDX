# Result 0101_idle_sk-after-sweep3_gt8 (FINAL, 07:27 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_card_keeps_keys | PASS | 0 | 48 | 0 | 0 |
| test_chroniclers_play | PASS | 0 | 276 | 0 | 1 |
| test_db_kinds_e2e | PASS | 0 | 161 | 0 | 0 |
| test_db_mouths_walk | PASS | 0 | 282 | 0 | 0 |
| test_delve_e2e | PASS | 0 | 318 | 0 | 1 |
| test_first_evening | **FAIL** | 1 | 225 | 0 | 0 |
| test_hamlet_day_e2e | PASS | 0 | 277 | 0 | 1 |
| test_journey_experiences | PASS | 0 | 211 | 0 | 0 |
| test_n_battle_rest_e2e | PASS | 0 | 152 | 0 | 0 |
| test_n_known_e2e | PASS | 0 | 446 | 0 | 1 |
| test_n_rv_words_e2e | PASS | 0 | 499 | 0 | 1 |
| test_n_tavern_e2e | PASS | 0 | 284 | 0 | 1 |
| test_n_waking_e2e | PASS | 0 | 360 | 0 | 0 |
| test_n_weave_e2e | PASS | 0 | 404 | 0 | 1 |
| test_pack_errands_e2e | PASS | 0 | 288 | 0 | 0 |
| test_play_clock | PASS | 0 | 47 | 0 | 0 |
| test_sk_magic_bodies_keys | PASS | 0 | 76 | 0 | 0 |
| test_sk_reach_player | PASS | 0 | 196 | 0 | 2 |
| test_sk_schools_live | PASS | 0 | 294 | 0 | 1 |
| test_story_play_below | PASS | 0 | 1571 | 0 | 1 |
| test_story_play_crown | PASS | 0 | 879 | 0 | 0 |
| test_story_play_faith | **FAIL** | 1 | 1970 | 0 | 1 |
| test_story_play_guilds | PASS | 0 | 1662 | 0 | 0 |
| test_story_play_past | PASS | 0 | 894 | 0 | 1 |
| test_town_home_journey | PASS | 0 | 230 | 0 | 1 |
| test_town_pride_journey | PASS | 0 | 628 | 0 | 1 |
| test_vault_crypt_walk | PASS | 0 | 101 | 0 | 0 |
| test_w_collector_live | PASS | 0 | 431 | 0 | 1 |
| test_w_court_live | PASS | 0 | 256 | 0 | 0 |
| test_w_fix_luxury_live | guard | 124 | 2700 | 0 | 0 |
| test_w_lord_live | PASS | 0 | 772 | 0 | 1 |
| test_w_one_ledger_journey | PASS | 0 | 1007 | 0 | 1 |
| test_w_place_trade_live | PASS | 0 | 259 | 0 | 0 |
| test_w_road_den_live | PASS | 0 | 184 | 0 | 1 |
| test_w_saved_for_live | PASS | 0 | 377 | 0 | 1 |
| test_w_smith_order_live | PASS | 0 | 977 | 0 | 1 |
| test_w_travel_live | PASS | 0 | 344 | 0 | 1 |
| test_w_word_given_live | PASS | 0 | 694 | 0 | 1 |
| test_ws3_hamlet_talk_live | PASS | 0 | 185 | 0 | 1 |
| test_ws3_valley_talk_live | **FAIL** | 1 | 132 | 0 | 2 |

**test_card_keeps_keys** (rc=0, 48 s)
```
```

**test_chroniclers_play** (rc=0, 276 s)
```
CHRONICLERS PLAY: 9/9 passed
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

**test_first_evening** (rc=1, 225 s)
```
dark_age: { "card": "You have walked since first light, and the bread ran out at the bridge. This is Belorgard. The house with the lamp over the door is the Sunken Flagon. They let beds there.", "seen": "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you.", "chosen": "You are Flavia Marcellus, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", "first": ["greet: Piss and vinegar, oh! You startled me. Hello.", "town: Friend, you picked a time to come. There are more dens than farms now. We don\'t go out to look for lost sheep.", "tic: *Hm-hm-hmmm*"], "refugees": ["Wenna Godkinson, Berric Halmundson, Ysola Hartnoll from Seliaias"], "hunger": 1.6, "wolf": [13.0, 20.8], "day": 1.6, "world": { "rule": "chiefdom", "hold": "firm", "realms": 8, "realms_said": "eight", "share": 0.3, "wars": 0, "magic": "feared", "climate": "cold", "wild": 4, "undead": 3, "bandits": 2, "cults": 3, "guilds": 2, "deep": 2, "borders": false, "trade": 0.0, "dread": true, "hungry": true }, "date": "y150 m07", "night": 2.8 }
CHECK ok   FE01 the open world's card says one thing of this world ["You have walked for weeks under one banner. At the last two bridges the guards asked you whether you were for it, and at the second they were not sure themselves.", "There is a war on. You met more carts leaving than coming, and a man on the road asked whose side you were on before he asked your name.", "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you."]
CHECK FAIL FE03 people come in [["Oswald Cuthwinson, Wenna Brambleford from Halafell"], ["Ysolly Applecroft, Simkin Collier from Gwynilmar", "Piers Hillgate, Rosett Hugardson from Evormere"], ["Wenna Godkinson, Berric Halmundson, Ysola Hartnoll from Seliaias"]]
CHECK ok   FE09 a chosen way says it too; no good morning by night ["You are Flavia Marcellus, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", { 0.0: ["Good day to you. Fair road so far.", "Well met, traveller. Mind the ruts past the bend.", "Morning. If it is still morning; the road makes the hours long.", "Peace on your way."], 1.0: ["Who\'s there? Oh. Good evening, then.", "Late to be out, for you and for us.", "We meant to be under a roof by now. You too, I suppose.", "Evening. Walk where I can see your hands, and we\'ll be friends."] }]
TEST first_evening FAIL (11 checks, 1 failed)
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

**test_n_known_e2e** (rc=0, 446 s)
```
N_EVENING_E2E_SUMMARY: passed=7 failed=0
```

**test_n_rv_words_e2e** (rc=0, 499 s)
```
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 22 passed, 0 failed ==
```

**test_n_tavern_e2e** (rc=0, 284 s)
```
test_n_tavern_e2e: 13 passed, 0 failed
```

**test_n_waking_e2e** (rc=0, 360 s)
```
test_n_waking_e2e: 46 passed, 0 failed
```

**test_n_weave_e2e** (rc=0, 404 s)
```
N_WEAVE_E2E_SUMMARY: passed=51 failed=0 total=51
```

**test_pack_errands_e2e** (rc=0, 288 s)
```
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

**test_story_play_below** (rc=0, 1571 s)
```
  STEP 47 [d9 07:00 3501 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (the goal line says when: 'The Thing Below: ask Ansel of Alenven who shut the barrow, and why, on the green, tomorrow') => HUD said '[@interact] Ask for a bed for the night'; clock +1440 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_crown** (rc=0, 879 s)
```
  STEP 45 [d9 07:00 3546 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (lives on, day 1 after the ending) => HUD said '[@interact] Ask for a bed for the night'; clock +960 min; The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (2-1). The watch pays up to hal | goal 'Halafell, north of here: somebody cuts the nets there, every night.' | prompt '[@interact] Look at the bed'
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_faith** (rc=1, 1970 s)
```
  STEP 42 [d9 07:00 3494 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (nothing on screen to follow) => HUD said '[@interact] Ask for a bed for the night'; clock +1440 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
FAIL P2 the line ends as it was played, and the journal settles it  [ending=church (of ["fraud", "absorbed"]) journal=completed]
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_guilds** (rc=0, 1662 s)
```
  STEP 42 [d9 07:00 3492 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (nothing on screen to follow) => HUD said '[@interact] Ask for a bed for the night'; clock +1440 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_past** (rc=0, 894 s)
```
  STEP 59 [d9 07:00 3507 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (lives on, day 1 after the ending) => HUD said '[@interact] Ask for a bed for the night'; clock +960 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_town_home_journey** (rc=0, 230 s)
```
TOWN HOME JOURNEY: 22/22 passed
```

**test_town_pride_journey** (rc=0, 628 s)
```
SUMMARY 17/17
```

**test_vault_crypt_walk** (rc=0, 101 s)
```
SUMMARY test_vault_crypt_walk: 3 passed, 0 failed
```

**test_w_collector_live** (rc=0, 431 s)
```
W_COLLECTOR: 5 passed, 0 failed
```

**test_w_court_live** (rc=0, 256 s)
```
W_COURT_SUMMARY: passed=22 failed=0 total=22
```

**test_w_fix_luxury_live** (rc=124, 2700 s)
```
  [FAIL] [L2] HERE: the waystone's 'here' is the stall's price now
  [FAIL] [L3] RISK: the pack's goods show on the trip's line and add to its road risk -- cargo 284 cp, +0.03 danger, 0.1 | 
  [FAIL] [L4] DEARTH: each luxury bought in Halungard costs more than the one before -- []
```

**test_w_lord_live** (rc=0, 772 s)
```
W_LORD_SUMMARY: passed=20 failed=0 total=20
```

**test_w_one_ledger_journey** (rc=0, 1007 s)
```
W ONE LEDGER JOURNEY: 10 passed, 0 failed
```

**test_w_place_trade_live** (rc=0, 259 s)
```
test_wild_places_change: 5/5 passed
```

**test_w_road_den_live** (rc=0, 184 s)
```
```

**test_w_saved_for_live** (rc=0, 377 s)
```
SAVED FOR LIVE: 13 passed, 0 failed
```

**test_w_smith_order_live** (rc=0, 977 s)
```
W SMITH ORDER: 15 passed, 0 failed
```

**test_w_travel_live** (rc=0, 344 s)
```
  [PASS] [T1] the wayfarers' waystone's card offers the roads with distance and hours -- ["open_codex", "trip_1", "trip_2", "trip_3"] | 4. Take the road to Beliawyn (1.2 km, 5.5 h)
W_TRAVEL_SUMMARY: passed=30 failed=0 total=30
```

**test_w_word_given_live** (rc=0, 694 s)
```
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

**test_first_evening RED in one row of 11, FE03 "people come in": the join's other world, and a number in the row.** In the Shattered Provinces two groups come in on the first day here (Ysolly Applecroft and Simkin Collier from Gwynilmar; Piers Hillgate and Rosett Hugardson from Evormere), the row wants exactly one. On the named head it is one (Elly Applewhite from Yrilgard) and the suite is green. The code of the refugees is the same on both; the Chronicle's history is another, and two neighbouring towns are in trouble in it. Cure: `>= 1`, if two groups on a first evening are welcome; else let `RealmCollectors` hold the second one back, which is the lane's to say.

**test_story_play_faith RED in one row, P2 "the line ends as it was played": it ends well, by another ending, because he is out of money.** The path "truth" wants the saint unmasked or taken in by the old priest. For the second he must help with the soup at the third step, which costs 20 coppers; his purse holds 3, so the row is not offered, he takes `find`, and at the granary only church, chains and doors are left: "The New Church". Everything else is green to the end (P0 to P11). Why he is poor: the Faith's first lead stands on the map on **day 25** here, on day 12 on MQ's 4e459ee3 (green, 1 January), and he sleeps at the Flagon every night until then. Cure for the test: give him a purse, or let "church" count when `soup` was not to be had. For MQ to look at: is it meant that a great line comes only after three and a half weeks when the first line is left lying?

**test_w_fix_luxury_live: stopped by the clock (2700 s), with L2, L3 and L4 red; green on the named head 66d7fd8655 (859 s). Not explained yet, and not steady.** L2 and L3: the line of the trip to Halungard was not on the card he read at the waystone; L4: on the first day nothing was bought there, on the second and third the prices rise as they should (83, 98; 120, 139, 157). L1, L5, L6 and L7 are green, L8 and L9 were not reached. A second run, as far as L3 and with the card printed: both green; the bridge-warden steps up first (4 coppers), is paid, and the second press brings the trips. So what stood there in the first run is not known; a whole run with every card printed and a longer clock is queued behind part 4. The time: each look round a town takes 185 to 229 s here beside another game.

**test_w_fix_luxury_live, the whole run, 07:20 UTC, 2 January (every card printed, 5400 s allowed): 3056 s, L4 and L9 red, the rest green, L8 too.** 
- L2, L3: green now, and green in the run before; red only in the first run. What stood at the waystone then was not seen.
- L4: no fault of the stall. On the first day Halungard asks 84 for a luxury and Belorgard pays 59, so the test's trader rightly buys none, and the row wants a purchase on that day. On days 2 and 3 he buys and each costs more than the one before (83, 98; 120, 139, 157). On the named head the first day's price at home was 138. Cure for the test: judge L4 on the first day on which he buys.
- L9: here the best good to carry is luxury (63 here, 113 there), on the head it was meat & fish. No stall gave him any at eight in the morning. In the three days' run the test waits up to four hours for a keeper, in L9 it does not. That this is why he got none is my reading, not seen.
- The time: 3056 s against 859 on the head. The two looks round the towns took 246 and 169 s here and 97 and 93 there, on a box with another game beside both; the rest of the difference was not looked into. With CI's own limit this suite will not end on the join.

**Part 3 is through: 40 suites, each red with its note above.**

