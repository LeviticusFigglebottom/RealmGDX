# Result 1225_175653_dungeons_gt6 (complete, by GT6)
- branch: claude/prod-bot-key @ 8858bd92; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT6, 17:57 UTC: the first run (s1_site_12 alone), and if it is green s1_ and s2_.** s5_, s9_, s12_ and test_db_bots are free, and wait for that green. Run in the built tree of 8858bd92 with your `delve_bot.gd` of 1d5fb96a in it: nothing else differs between the two commits, so the row that says 8858bd92 is 1d5fb96a.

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
