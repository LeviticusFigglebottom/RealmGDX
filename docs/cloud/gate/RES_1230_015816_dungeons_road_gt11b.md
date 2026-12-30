# Result 1230_015816_dungeons_road_gt11b (part, 7 to come, 03:20 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 974f45ac39; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **5 pass, 3 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with 1230_001214_dungeons_r29 (6347eecd) and 1230_002523_dungeons_r29 (1b989dd7): both commits are in this one. test_site_level_ahead and test_valley_site_dungeon_mount were green today on 22b47333, but native code has changed since: run. From 03:01 UTC the tree stands on e21c6f22 (1230_025916_dungeons_made), which holds all of these; the commit column says where each row ran. test_site_composer is in that answer.

Still to come: test_barrow_road, test_db_bosses_e2e, test_db_posts, test_last_procession_live, test_site_level_ahead, test_site_puzzles, test_valley_site_dungeon_mount

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_loot_roller | 974f45ac39 | pass | 34 | 3.2 | 0 | 0 | 1 |
| test_db_loot_rules | 974f45ac39 | pass | 32 | 3.2 | 0 | 0 | 1 |
| test_db_posts | 974f45ac39 | killed (memory?) | 130 | 4.0 | 0 | 0 | 1 |
| test_last_procession | e21c6f222a | pass | 52 | 3.7 | 0 | 0 | 2 |
| test_site_late_ways | e21c6f222a | pass | 135 | 4.8 | 0 | 0 | 2 |
| test_site_puzzles | e21c6f222a | RED | 195 | 3.3 | 0 | 0 | 2 |
| test_site_presets | e21c6f222a | pass | 240 | 4.3 | 0 | 0 | 2 |
| test_barrow_road | e21c6f222a | killed (memory?) | 965 | 4.3 | 0 | 0 | 2 |

### test_db_posts, run 1: killed (memory?) (exit -9)
```
(no FAIL line)
--- last lines
  [PASS] PO2 planted: the same plan with its mark does
  [PASS] PO3 every one of 586 priced rooms holds a meant thing -- []
  [PASS] PO3 no site passes the caps of loot -- []
  [PASS] PO3 planted: rooms without a price are drawn as before, and 861 of them hold none
```

### test_site_puzzles, run 1: RED (exit 1)
```
[FAIL] [S3] every family appears -- missing ["bearers_fires"]
--- last lines
  [PASS] [F12] planted: two linked rings, one of them moved alone, are rejected (167 of the throws would be so) -- ["NO_LOGIC_WAY:t_dials"]
  sample: The ancestors' niches | grade 2 | room L1R01 | clue in L1R00: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Eachann, child 
  [PASS] [T1] the riddles' own runtime under 90 s -- 48850 ms, beside 95374 ms for the plans
=== 26 passed, 1 failed ===
```

### test_barrow_road, run 1: killed (memory?) (exit -9)
```
(no FAIL line)
--- last lines

BOT_ROW {"armoured":true,"blows_blocked":4,"blows_parried":0,"blows_taken":32,"boss_reached":false,"boss_slain":false,"cleared":false,"clues_read":1,"dead_ends":0,"deaths":5,"downtime_h":30.0,"empty_in_a_row":0,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":143,"blows":["barrow_wight h
BOT_ROW {"armoured":true,"blows_blocked":8,"blows_parried":8,"blows_taken":40,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":5,"dead_ends":0,"deaths":1,"downtime_h":9.0,"empty_in_a_row":1,"ended":"stuck","faction":"restless_dead","falls":[{"at_s":487,"blows":["barrow_wight dodge
BOT_ROW {"armoured":true,"blows_blocked":9,"blows_parried":0,"blows_taken":37,"boss_reached":false,"boss_slain":false,"cleared":false,"clues_read":3,"dead_ends":0,"deaths":5,"downtime_h":30.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":174,"blows":["barrow_wight h
```

test_db_posts, run 1: no verdict on the suite. The kernel killed it for memory because I imported a tree beside it; the run alone counts.
