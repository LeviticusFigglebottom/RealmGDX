# Result 1225_173425_dungeons_gt6 (complete, by GT6)
- branch: claude/prod-spire @ 8858bd92; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT6 whole, 17:36 UTC.** Run (2) was made already at 17:25 on 8858bd92 (your branch is that commit and the one tool); its log stands here. Run (1) follows in some minutes. **Read RES_1225_165552_dungeons_gt6 first: I believe it is the bot. `delve_bot.gd:1576` asks the save for "keys", the field is `keys_taken`.**

**(2) REALM_PZ_QUICK=1 REALM_PZ_ONLY=s1_site_12 REALM_BOTS_VERBOSE=1, 311 s, the log whole (157 lines; only the bot's own timing numbers are cut off):**
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

=== PUZZLES BY HAND ===
  [PASS] PH0 13 places, 37 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH1 888 tangles, every one has a way on -- []
  [PASS] PH2 37 old bolts give -- []
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH4 111 things of 11 families have words and a shape -- []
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
  bot hands a=1 t=0s lv=0 room=L0R02 seen=1 hp=100 deaths=0 ms=260821
   step
   task s clue:clue:sec1:plan path=1
  bot hands a=2 t=6s lv=0 room=L0R02 seen=1 hp=100 deaths=0 ms=260892
   step
   task s mark:shortcut path=15
  bot hands a=3 t=14s lv=0 room=L0R02 seen=1 hp=100 deaths=0 ms=260995
   step
  bot hands a=4 t=20s lv=0 room=L0R00 seen=2 hp=100 deaths=0 ms=261161
   step
   task point trap:trap0 path=15
  bot hands a=5 t=23s lv=0 room=L0R00 seen=2 hp=85 deaths=0 ms=261233
   step
   task point secret:sec1 path=3
  bot hands a=6 t=31s lv=0 room=L0R00 seen=2 hp=85 deaths=0 ms=261312
   step
   task s clue:clue:sec1:tell path=1
  bot hands a=7 t=37s lv=0 room=L0R00 seen=2 hp=85 deaths=0 ms=262808
   step
  bot hands a=8 t=44s lv=0 room=L0R01 seen=3 hp=85 deaths=0 ms=263107
   step
   task point reward:1 path=49
  bot hands a=9 t=51s lv=0 room=L0R01 seen=3 hp=85 deaths=0 ms=263934
   step
  bot hands a=10 t=61s lv=0 room=L0R03 seen=4 hp=85 deaths=0 ms=264225
   step
   task s lore:lore:0 path=1
  bot hands a=11 t=67s lv=0 room=L0R03 seen=4 hp=85 deaths=0 ms=264339
   step
  bot hands a=12 t=73s lv=0 room=L0R04 seen=5 hp=85 deaths=0 ms=264622
   step
   task s puzzle:pz2 path=18
  bot hands a=13 t=101s lv=0 room=L0R04 seen=5 hp=85 deaths=0 ms=265393
   step
  bot hands a=14 t=115s lv=1 room=L1R00 seen=6 hp=85 deaths=0 ms=269897
   step
   task s clue:clue:sec0:tell path=10
  bot hands a=15 t=122s lv=1 room=L1R00 seen=6 hp=85 deaths=0 ms=269938
   step
   task s lore:lore:1 path=0
  bot hands a=16 t=128s lv=1 room=L1R00 seen=6 hp=85 deaths=0 ms=269970
   step
   task point trap:trap1 path=30
  bot hands a=17 t=134s lv=1 room=L1R00 seen=6 hp=70 deaths=0 ms=269999
   step
   task point secret:sec0 path=2
  bot hands a=18 t=142s lv=1 room=L1R00 seen=6 hp=70 deaths=0 ms=270041
   step
  bot hands a=19 t=149s lv=1 room=L1R01 seen=7 hp=70 deaths=0 ms=271028
   step
   task point reward:0 path=47
  bot hands a=20 t=156s lv=1 room=L1R01 seen=7 hp=70 deaths=0 ms=271100
   step
  bot hands a=21 t=164s lv=2 room=L2R00 seen=8 hp=70 deaths=0 ms=273114
   step
   task s thing:pz0/clue0 path=13
  bot hands a=22 t=169s lv=2 room=L2R00 seen=8 hp=70 deaths=0 ms=273176
   step
   task s lore:lore:2 path=13
  bot hands a=23 t=177s lv=2 room=L2R00 seen=8 hp=70 deaths=0 ms=273252
   step
  bot hands a=24 t=183s lv=2 room=L2R01 seen=9 hp=70 deaths=0 ms=273324
   step
  bot hands a=25 t=187s lv=2 room=L2R01 seen=9 hp=70 deaths=0 ms=273427
   step
  bot hands a=26 t=196s lv=3 room=L3R00 seen=10 hp=70 deaths=0 ms=277545
   step
   task s lore:lore:3 path=37
  bot hands a=27 t=206s lv=3 room=L3R00 seen=10 hp=70 deaths=0 ms=277677
   step
  bot hands a=28 t=216s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=277845
   step
   task s own:star_glass path=11
  bot hands a=29 t=225s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=277919
   step
   task point reward:2 path=40
  bot hands a=30 t=231s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=277982
   step
   task s puzzle:pz0 path=10
  bot hands a=31 t=244s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=278127
   step
   task point reward:2 path=29
  bot hands a=32 t=249s lv=3 room=L3R01 seen=11 hp=70 deaths=0 ms=279106
   step
  bot hands a=33 t=257s lv=4 room=L4R00 seen=12 hp=70 deaths=0 ms=283529
   step
  bot hands a=34 t=268s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=283725
   step
   task s lore:lore:4 path=30
  bot hands a=35 t=277s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=283807
   step
   task point key:lock0 path=17
  bot hands a=36 t=281s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=283875
   step
   task s clue:clue:cache:4:L4R01:scrapes path=91
  bot hands a=37 t=297s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=283961
   step
   task s puzzle:pz1 path=6
  bot hands a=38 t=304s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=284049
   step
  bot hands a=39 t=304s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=284160
   step
   task s puzzle:pz1 path=0
  bot hands a=40 t=310s lv=4 room=L4R01 seen=13 hp=70 deaths=0 ms=284247
   step
  bot hands a=41 t=326s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=287364
   step
   task s thing:pz1/key0 path=12
  bot hands a=42 t=331s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=287418
   step
  bot hands a=43 t=335s lv=4 room=L4R00 seen=14 hp=70 deaths=0 ms=291314
   step
   task s puzzle:pz1 path=137
  bot hands a=44 t=360s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=291495
   step
   task point key:lock0 path=87
  bot hands a=45 t=371s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=292350
   step
  bot hands a=46 t=380s lv=3 room=L3R00 seen=14 hp=70 deaths=0 ms=296056
   step
  bot hands a=47 t=385s lv=2 room=L2R00 seen=14 hp=70 deaths=0 ms=298082
   step
  bot hands a=48 t=391s lv=1 room=L1R00 seen=14 hp=70 deaths=0 ms=301316
   step
  bot hands a=49 t=396s lv=0 room=L0R00 seen=14 hp=70 deaths=0 ms=307918
   step
    ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
      refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
      not seen: L5 L5R01 (boss)
      lock lock0 kind=key open=false key=true
      levels seen [0, 1, 2, 3, 4, 5]; reached points ["reward:1", "secret:sec1", "set_piece:L0R03", "trap:trap0"]
      at level 0: grid rooms ["L0R01", "L0R00", "L0R02", "L0R03", "L0R04"]; peeked []; reached links ["K00", "K01", "K06"]; links ["K00->{  }", "K01->{ &\"level\": 1, &\"room\": \"L1R00\", &\"link\": \"K01\" }", "K06->{  }"]
      plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (53968 ms)
SUMMARY: 20/21 PASS, 1 FAIL
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| lock_look | 8858bd92 | **FAIL** rc=-15 | 128 | 3.3 | 1 |

**lock_look** @ 8858bd92 (rc=-15, 128 s)
```
SCRIPT ERROR: Invalid access to property or key 'reached_points' on a base object of type 'Dictionary'.
```

lock_look @ 8858bd92, lines asked for:
```
S2 origin (0, 0, 0) entrance (602, 24, 130) links { "K05": (646, 48, 107), "K06": (248, 24, 147) }
S2 blocker { &"id": "lock:lock0", &"edge": "L5E00", &"kind": "door", &"lo": (355, 24, 112), &"hi": (356, 82, 164) }
S2 point lock:lock0 (364, 24, 138)
S2 point reward:4 (248, 24, 147)
S2 point mech:m_shortcut (248, 24, 147)
S2 point boss (248, 26, 147)
SCRIPT ERROR: Invalid access to property or key 'reached_points' on a base object of type 'Dictionary'.
```
