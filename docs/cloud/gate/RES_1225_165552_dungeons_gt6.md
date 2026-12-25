# Result 1225_165552_dungeons_gt6 (complete, by GT6)
- branch: claude/cloud-z-batch9 @ 8858bd92; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0


**THE ANSWER FOR THE OWNER'S VERSION, 17:44 UTC: THE LORD'S DOOR OF s1_site_12 OPENS, NOTHING IS SHUT FOR GOOD THERE.** On 8858bd92 with the dungeon untouched and only the bot led to level 5 once he holds the key (four lines of mine in `_pick_link`, a trial, removed again): he takes the key on level 4, goes down, works `lock:lock0`, enters L5R01, reads what lies there and takes the reward: `[PASS] PH6 s1_site_12 spire: 3 puzzles, 15 rooms, 7 min -- []`. So the red is the bot's way of finding back, not the place's; a player who takes the key back down gets in.
```
  bot hands a=43 t=335s lv=4 room=L4R00 seen=14 hp=70 deaths=0 ms=305366
   task s puzzle:pz1 path=137
  bot hands a=44 t=360s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=305545
   task point key:lock0 path=87
  bot hands a=45 t=371s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=306430
  bot hands a=46 t=379s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=310031
   task point lock:lock0 path=79
  bot hands a=47 t=389s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=310071
  bot hands a=48 t=392s lv=5 room=L5R01 seen=15 hp=70 deaths=0 ms=310735
   task s lore:lore:5 path=24
  bot hands a=49 t=400s lv=5 room=L5R01 seen=15 hp=70 deaths=0 ms=310787
   task point reward:4 path=42
  bot hands a=50 t=407s lv=5 room=L5R01 seen=15 hp=70 deaths=0 ms=310838
  bot hands a=51 t=419s lv=4 room=L4R00 seen=15 hp=70 deaths=0 ms=314823
  bot hands a=52 t=424s lv=3 room=L3R00 seen=15 hp=70 deaths=0 ms=318544
  bot hands a=53 t=430s lv=2 room=L2R00 seen=15 hp=70 deaths=0 ms=320550
  bot hands a=54 t=435s lv=1 room=L1R00 seen=15 hp=70 deaths=0 ms=323486
  bot hands a=55 t=441s lv=0 room=L0R00 seen=15 hp=70 deaths=0 ms=330661
  [PASS] PH6 s1_site_12 spire: 3 puzzles, 15 rooms, 7 min -- []  (65544 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

**Taken by GT6, 16:57 UTC, on 8858bd92: test_site_puzzles_by_hand with REALM_PZ_ONLY=s1_, s2_, s3_, s4_.** What is not named here is free: s5_ to s12_ and the six hand-made places. (Half an hour each by GT8's times.)

**FIRST ANSWER, 17:24 UTC: s1_site_12 IS a spire on 8858bd92, and it is NOT played to its end:** `[FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (63474 ms)`. The eleven other places of seed 1 are played to their end. The lines under it follow.

**Seed 2: all twelve places are played to their end.** The one FAIL of that run is the known PH1 s3_site_12 plate4 (it is told in every run, whatever ONLY says).

**Seed 3: all twelve places are played to their end** (s3_site_12 with its plates too). The one FAIL is the known PH1 plate4.

**s1_site_12 again, alone, with the lines you asked for (REALM_PZ_QUICK=1):**
```
ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
not seen: L5 L5R01 (boss)
lock lock0 kind=key open=false key=true
levels seen [0, 1, 2, 3, 4, 5]; reached points ["reward:1", "secret:sec1", "set_piece:L0R03", "trap:trap0"]
at level 0: grid rooms ["L0R01", "L0R00", "L0R02", "L0R03", "L0R04"]; peeked []; reached links ["K00", "K01", "K06"]
plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
[FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (53968 ms)
```
**He HAS the lord's key (`key=true`) when he gives up; he just never goes back down with it.** He was on level 5 before he had the key; on level 4 he works the riddle, takes the key, and then walks up through 3, 2, 1 to 0 and stops. My reading: the bot, not the place. **`delve_bot.gd:1576` asks the save for `"keys"`, and the field is called `keys_taken`** (`site_dungeon_save.gd`, `take_key` and `has_key`), so it gets an empty list always and a key he takes never counts as progress. `_work_left` (1558) then holds level 5 for finished, because "nothing was opened" since he left it, and he does not go back to the lord's door with the key in his hand. (My first text here explained it by keys gained and spent; that was wrong, this is what the code says.) A run in which that line counts the riddles solved too (`_progress()`), so that level 5 is worth another visit, is on its way: it shows whether the door opens to the key.

**Seed 4: 12 places are played to their end.** Its FAIL lines, whole:
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
```
**So GT6's four seeds are answered:** 2, 3 and 4 whole, 1 whole but for the bot's own way in the spire, which is told above.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_puzzles_by_hand (s1_) | 8858bd92 | **FAIL** rc=1 | 1628 | 4.6 | 0 |
| test_site_puzzles_by_hand (s2_) | 8858bd92 | **FAIL** rc=1 | 1496 | 4.5 | 0 |
| test_site_puzzles_by_hand (s3_) | 8858bd92 | **FAIL** rc=1 | 1616 | 4.4 | 0 |
| test_site_puzzles_by_hand (s4_) | 8858bd92 | **FAIL** rc=1 | 1340 | 4.6 | 0 |
| test_site_puzzles_by_hand (s1_site_12_why) | 8858bd92 | **FAIL** rc=1 | 311 | 4.1 | 0 |
| test_site_puzzles_by_hand (s1_site_12_bot_mended) | 8858bd92 | **FAIL** rc=-15 | 393 | 4.2 | 0 |
| test_site_puzzles_by_hand (s1_site_12_led_to_the_lock) | 8858bd92 | pass | 333 | 4.1 | 0 |

**test_site_puzzles_by_hand (s1_)** @ 8858bd92 (rc=1, 1628 s)
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (63474 ms)
SUMMARY: 33/35 PASS, 2 FAIL
```

test_site_puzzles_by_hand (s1_) @ 8858bd92, lines asked for:
```
  [PASS] PH0 150 places, 410 puzzles, 13 families -- { "mirror_beam": 41, "star_dials": 44, "bell_chime": 56, "water_channels": 30, "history_seal": 27, "counterweight_scales": 22, "ancestor_bones": 28, "statue_push": 31, "brazier_ring": 37, "sluice_pools": 27, "many_way_lock": 34, "lever_bank": 19, "pressure_plates": 14 }
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [PASS] PH2 410 old bolts give -- []
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH4 138 things of 13 families have words and a shape -- []
  [PASS] PH5 the key is for what he looks at (the bells, 119 places, 1 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 planted: with the elbow counting as before, another bell than the one he looks at rings -- 7 places
  [PASS] PH5 a blow rings the bell before him -- pz0/bell3 { &"v": [1], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a blow the other way rings nothing
  [PASS] PH5 a wrong bell begins the verse again and says so -- Emmon is called. 0 / 5 names are told in their order.
  [PASS] PH5 an arrow rings it too -- pz0/bell3
  [PASS] PH5 what the other did stands, also after the level was left -- { &"v": [2], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a save loaded in the middle has it as it was
  [PASS] PH5 the verse rung through solves it
  [PASS] PH4 planted: one bell without a prompt is found -- ["pz0/bell0"]
  [PASS] PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither -- s1_site_7
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s2_site_3 2,6;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
  [PASS] PH6 s1_site_1 cult_shrine: 2 puzzles, 13 rooms, 4 min -- []  (48280 ms)
  [PASS] PH6 s1_site_2 haunted_manor: 2 puzzles, 14 rooms, 5 min -- []  (58075 ms)
  [PASS] PH6 s1_site_3 crypt: 2 puzzles, 14 rooms, 5 min -- []  (38639 ms)
  [PASS] PH6 s1_site_4 flooded_depth: 2 puzzles, 10 rooms, 3 min -- []  (38349 ms)
  [PASS] PH6 s1_site_5 cult_shrine: 3 puzzles, 27 rooms, 10 min -- []  (111893 ms)
  [PASS] PH6 s1_site_6 delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (60576 ms)
  [PASS] PH6 s1_site_7 barrow: 4 puzzles, 23 rooms, 11 min -- []  (103393 ms)
  [PASS] PH6 s1_site_8 ice_cavern: 2 puzzles, 12 rooms, 5 min -- []  (64107 ms)
  [PASS] PH6 s1_site_9 sunken_temple: 3 puzzles, 27 rooms, 9 min -- []  (91818 ms)
  [PASS] PH6 s1_site_10 warren: 5 puzzles, 25 rooms, 9 min -- []  (120645 ms)
  [PASS] PH6 s1_site_11 cave: 4 puzzles, 23 rooms, 9 min -- []  (113991 ms)
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (63474 ms)
SUMMARY: 33/35 PASS, 2 FAIL
```

**test_site_puzzles_by_hand (s2_)** @ 8858bd92 (rc=1, 1496 s)
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

test_site_puzzles_by_hand (s2_) @ 8858bd92, lines asked for:
```
  [PASS] PH0 150 places, 410 puzzles, 13 families -- { "mirror_beam": 41, "star_dials": 44, "bell_chime": 56, "water_channels": 30, "history_seal": 27, "counterweight_scales": 22, "ancestor_bones": 28, "statue_push": 31, "brazier_ring": 37, "sluice_pools": 27, "many_way_lock": 34, "lever_bank": 19, "pressure_plates": 14 }
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [PASS] PH2 410 old bolts give -- []
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH4 138 things of 13 families have words and a shape -- []
  [PASS] PH5 the key is for what he looks at (the bells, 119 places, 1 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 planted: with the elbow counting as before, another bell than the one he looks at rings -- 7 places
  [PASS] PH5 a blow rings the bell before him -- pz0/bell3 { &"v": [1], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a blow the other way rings nothing
  [PASS] PH5 a wrong bell begins the verse again and says so -- Emmon is called. 0 / 5 names are told in their order.
  [PASS] PH5 an arrow rings it too -- pz0/bell3
  [PASS] PH5 what the other did stands, also after the level was left -- { &"v": [2], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a save loaded in the middle has it as it was
  [PASS] PH5 the verse rung through solves it
  [PASS] PH4 planted: one bell without a prompt is found -- ["pz0/bell0"]
  [PASS] PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither -- s1_site_7
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s2_site_3 2,6;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
  [PASS] PH6 s2_site_1 crypt: 2 puzzles, 14 rooms, 5 min -- []  (33883 ms)
  [PASS] PH6 s2_site_2 barrow: 4 puzzles, 24 rooms, 9 min -- []  (102405 ms)
  [PASS] PH6 s2_site_3 lair: 5 puzzles, 13 rooms, 9 min -- []  (103296 ms)
  [PASS] PH6 s2_site_4 spire: 3 puzzles, 29 rooms, 10 min -- []  (72382 ms)
  [PASS] PH6 s2_site_5 mine: 2 puzzles, 13 rooms, 6 min -- []  (55931 ms)
  [PASS] PH6 s2_site_6 sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (107249 ms)
  [PASS] PH6 s2_site_7 cult_shrine: 2 puzzles, 15 rooms, 5 min -- []  (43634 ms)
  [PASS] PH6 s2_site_8 beast_nest: 2 puzzles, 8 rooms, 4 min -- []  (23952 ms)
  [PASS] PH6 s2_site_9 sunken_temple: 2 puzzles, 13 rooms, 4 min -- []  (41613 ms)
  [PASS] PH6 s2_site_10 crypt: 1 puzzles, 4 rooms, 1 min -- []  (9286 ms)
  [PASS] PH6 s2_site_11 haunted_manor: 2 puzzles, 9 rooms, 5 min -- []  (51030 ms)
  [PASS] PH6 s2_site_12 cult_shrine: 2 puzzles, 10 rooms, 3 min -- []  (30390 ms)
SUMMARY: 34/35 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (s3_)** @ 8858bd92 (rc=1, 1616 s)
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

test_site_puzzles_by_hand (s3_) @ 8858bd92, lines asked for:
```
  [PASS] PH0 150 places, 410 puzzles, 13 families -- { "mirror_beam": 41, "star_dials": 44, "bell_chime": 56, "water_channels": 30, "history_seal": 27, "counterweight_scales": 22, "ancestor_bones": 28, "statue_push": 31, "brazier_ring": 37, "sluice_pools": 27, "many_way_lock": 34, "lever_bank": 19, "pressure_plates": 14 }
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [PASS] PH2 410 old bolts give -- []
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH4 138 things of 13 families have words and a shape -- []
  [PASS] PH5 the key is for what he looks at (the bells, 119 places, 1 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 planted: with the elbow counting as before, another bell than the one he looks at rings -- 7 places
  [PASS] PH5 a blow rings the bell before him -- pz0/bell3 { &"v": [1], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a blow the other way rings nothing
  [PASS] PH5 a wrong bell begins the verse again and says so -- Emmon is called. 0 / 5 names are told in their order.
  [PASS] PH5 an arrow rings it too -- pz0/bell3
  [PASS] PH5 what the other did stands, also after the level was left -- { &"v": [2], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a save loaded in the middle has it as it was
  [PASS] PH5 the verse rung through solves it
  [PASS] PH4 planted: one bell without a prompt is found -- ["pz0/bell0"]
  [PASS] PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither -- s1_site_7
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s2_site_3 2,6;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
  [PASS] PH6 s3_site_1 barrow: 2 puzzles, 9 rooms, 3 min -- []  (36632 ms)
  [PASS] PH6 s3_site_2 mine: 3 puzzles, 13 rooms, 6 min -- []  (40931 ms)
  [PASS] PH6 s3_site_3 lair: 2 puzzles, 7 rooms, 2 min -- []  (25380 ms)
  [PASS] PH6 s3_site_4 fey_hollow: 2 puzzles, 7 rooms, 3 min -- []  (19005 ms)
  [PASS] PH6 s3_site_5 sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (108778 ms)
  [PASS] PH6 s3_site_6 spire: 4 puzzles, 24 rooms, 10 min -- []  (75854 ms)
  [PASS] PH6 s3_site_7 crypt: 4 puzzles, 27 rooms, 10 min -- []  (128355 ms)
  [PASS] PH6 s3_site_8 ice_cavern: 3 puzzles, 26 rooms, 9 min -- []  (134190 ms)
  [PASS] PH6 s3_site_9 warren: 3 puzzles, 21 rooms, 8 min -- []  (70589 ms)
  [PASS] PH6 s3_site_10 barrow: 3 puzzles, 14 rooms, 6 min -- []  (57359 ms)
  [PASS] PH6 s3_site_11 beast_nest: 5 puzzles, 15 rooms, 8 min -- []  (67668 ms)
  [PASS] PH6 s3_site_12 barrow: 2 puzzles, 12 rooms, 5 min -- []  (40242 ms)
SUMMARY: 34/35 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (s4_)** @ 8858bd92 (rc=1, 1340 s)
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

test_site_puzzles_by_hand (s4_) @ 8858bd92, lines asked for:
```
  [PASS] PH0 150 places, 410 puzzles, 13 families -- { "mirror_beam": 41, "star_dials": 44, "bell_chime": 56, "water_channels": 30, "history_seal": 27, "counterweight_scales": 22, "ancestor_bones": 28, "statue_push": 31, "brazier_ring": 37, "sluice_pools": 27, "many_way_lock": 34, "lever_bank": 19, "pressure_plates": 14 }
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [PASS] PH2 410 old bolts give -- []
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH4 138 things of 13 families have words and a shape -- []
  [PASS] PH5 the key is for what he looks at (the bells, 119 places, 1 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 planted: with the elbow counting as before, another bell than the one he looks at rings -- 7 places
  [PASS] PH5 a blow rings the bell before him -- pz0/bell3 { &"v": [1], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a blow the other way rings nothing
  [PASS] PH5 a wrong bell begins the verse again and says so -- Emmon is called. 0 / 5 names are told in their order.
  [PASS] PH5 an arrow rings it too -- pz0/bell3
  [PASS] PH5 what the other did stands, also after the level was left -- { &"v": [2], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a save loaded in the middle has it as it was
  [PASS] PH5 the verse rung through solves it
  [PASS] PH4 planted: one bell without a prompt is found -- ["pz0/bell0"]
  [PASS] PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither -- s1_site_7
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s2_site_3 2,6;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
  [PASS] PH6 s4_site_1 crypt: 3 puzzles, 14 rooms, 6 min -- []  (76748 ms)
  [PASS] PH6 s4_site_2 barrow: 3 puzzles, 17 rooms, 7 min -- []  (63165 ms)
  [PASS] PH6 s4_site_3 fey_hollow: 2 puzzles, 7 rooms, 3 min -- []  (17633 ms)
  [PASS] PH6 s4_site_4 cave: 2 puzzles, 13 rooms, 4 min -- []  (50975 ms)
  [PASS] PH6 s4_site_5 sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (96619 ms)
  [PASS] PH6 s4_site_6 sunken_temple: 3 puzzles, 29 rooms, 9 min -- []  (127638 ms)
  [PASS] PH6 s4_site_7 smugglers_cove: 2 puzzles, 14 rooms, 4 min -- []  (35958 ms)
  [PASS] PH6 s4_site_8 cult_shrine: 4 puzzles, 21 rooms, 9 min -- []  (70533 ms)
  [PASS] PH6 s4_site_9 delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (67154 ms)
  [PASS] PH6 s4_site_10 crypt: 2 puzzles, 14 rooms, 6 min -- []  (33370 ms)
  [PASS] PH6 s4_site_11 mine: 2 puzzles, 11 rooms, 4 min -- []  (43365 ms)
  [PASS] PH6 s4_site_12 barrow: 2 puzzles, 14 rooms, 4 min -- []  (49804 ms)
SUMMARY: 34/35 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (s1_site_12_why)** @ 8858bd92 (rc=1, 311 s)
```
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (53968 ms)
SUMMARY: 20/21 PASS, 1 FAIL
```

test_site_puzzles_by_hand (s1_site_12_why) @ 8858bd92, lines asked for:
```
  [PASS] PH0 13 places, 37 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
   task point key:lock0 path=17
   task point key:lock0 path=87
    ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
      refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
      not seen: L5 L5R01 (boss)
      lock lock0 kind=key open=false key=true
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (53968 ms)
SUMMARY: 20/21 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (s1_site_12_bot_mended)** @ 8858bd92 (rc=-15, 393 s)
```
... last lines:
  bot hands a=64 t=427s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=363163 { "mount": 83249, "refresh": 30517, "flood": 9274, "tick": 215, "ticks": 1619 }
   step
  bot hands a=65 t=429s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=369896 { "mount": 88351, "refresh": 31937, "flood": 9466, "tick": 216, "ticks": 1628 }
   step
  bot hands a=66 t=431s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=373537 { "mount": 90504, "refresh": 33050, "flood": 9817, "tick": 217, "ticks": 1637 }
   step
  bot hands a=67 t=433s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=380454 { "mount": 95818, "refresh": 34437, "flood": 10012, "tick": 218, "ticks": 1646 }
   step
  bot hands a=68 t=435s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=383912 { "mount": 97921, "refresh": 35409, "flood": 10370, "tick": 220, "ticks": 1655 }
   step
  bot hands a=69 t=437s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=391614 { "mount": 103994, "refresh": 36817, "flood": 10570, "tick": 221, "ticks": 1664 }
   step
```

test_site_puzzles_by_hand (s1_site_12_bot_mended) @ 8858bd92, lines asked for:
```
  [PASS] PH0 13 places, 37 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
   task point key:lock0 path=17
   task point key:lock0 path=87
```

test_site_puzzles_by_hand (s1_site_12_led_to_the_lock) @ 8858bd92, lines asked for:
```
  [PASS] PH0 13 places, 37 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
   task point key:lock0 path=17
   task point key:lock0 path=87
   task point lock:lock0 path=79
  [PASS] PH6 s1_site_12 spire: 3 puzzles, 15 rooms, 7 min -- []  (65544 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```
