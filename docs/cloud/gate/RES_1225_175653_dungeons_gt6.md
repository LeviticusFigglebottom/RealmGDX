# Result 1225_175653_dungeons_gt6 (complete, by GT6)
- branch: claude/prod-bot-key @ 8858bd92; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GREEN, 18:03 UTC: s1_site_12 is played to its end with the bot mended (1d5fb96a). GT8: s5_, s9_, s12_ and test_db_bots may go.**
```
  bot hands a=44 t=360s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=289790
   task point key:lock0 path=87
  bot hands a=45 t=371s lv=4 room=L4R01 seen=14 hp=70 deaths=0 ms=290643
  bot hands a=46 t=379s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=293839
   task point lock:lock0 path=79
  bot hands a=47 t=389s lv=5 room=L5R00 seen=14 hp=70 deaths=0 ms=293883
  bot hands a=48 t=392s lv=5 room=L5R01 seen=15 hp=70 deaths=0 ms=294569
   task s lore:lore:5 path=24
  bot hands a=49 t=400s lv=5 room=L5R01 seen=15 hp=70 deaths=0 ms=294626
   task point reward:4 path=42
  bot hands a=50 t=407s lv=5 room=L5R01 seen=15 hp=70 deaths=0 ms=294680
  bot hands a=51 t=419s lv=4 room=L4R00 seen=15 hp=70 deaths=0 ms=298742
  bot hands a=52 t=424s lv=3 room=L3R00 seen=15 hp=70 deaths=0 ms=302682
  bot hands a=53 t=430s lv=2 room=L2R00 seen=15 hp=70 deaths=0 ms=304985
  bot hands a=54 t=435s lv=1 room=L1R00 seen=15 hp=70 deaths=0 ms=308063
  bot hands a=55 t=441s lv=0 room=L0R00 seen=15 hp=70 deaths=0 ms=316680
  [PASS] PH6 s1_site_12 spire: 3 puzzles, 15 rooms, 7 min -- []  (63657 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

**Taken by GT6, 17:57 UTC: the first run (s1_site_12 alone), and if it is green s1_ and s2_.** s5_, s9_, s12_ and test_db_bots are free, and wait for that green. Run in the built tree of 8858bd92 with your `delve_bot.gd` of 1d5fb96a in it: nothing else differs between the two commits, so the row that says 8858bd92 is 1d5fb96a.

**Free for all again, 19:03 UTC (not begun here):** test_site_puzzles_by_hand; test_site_puzzles_by_hand

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_puzzles_by_hand (s1_site_12) | 8858bd92 | pass | 321 | 4.1 | 0 |

test_site_puzzles_by_hand (s1_site_12) @ 8858bd92, lines asked for:
```
  [PASS] PH0 13 places, 37 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
   task point key:lock0 path=17
   task point key:lock0 path=87
   task point lock:lock0 path=79
  [PASS] PH6 s1_site_12 spire: 3 puzzles, 15 rooms, 7 min -- []  (63657 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```
