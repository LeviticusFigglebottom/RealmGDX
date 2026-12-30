# Result 1230_015816_dungeons_road_gt11b (whole, 04:51 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 974f45ac39; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **8 pass, 4 not**; SCRIPT ERROR lines, all runs: 1

taken whole, together with 1230_001214_dungeons_r29 (6347eecd) and 1230_002523_dungeons_r29 (1b989dd7): both commits are in this one. test_site_level_ahead and test_valley_site_dungeon_mount were green today on 22b47333, but native code has changed since: run. From 03:01 UTC the tree stands on e21c6f22 (1230_025916_dungeons_made), which holds all of these; the commit column says where each row ran. test_site_composer is in that answer.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_loot_roller | 974f45ac39 | pass | 34 | 3.2 | 0 | 0 | 1 |
| test_db_loot_rules | 974f45ac39 | pass | 32 | 3.2 | 0 | 0 | 1 |
| test_db_posts | 974f45ac39 | killed (memory?) | 130 | 4.0 | 0 | 0 | 1 |
| test_db_posts (run 2, alone) | e21c6f222a | pass | 619 | 4.1 | 0 | 0 | 0 |
| test_last_procession | e21c6f222a | pass | 52 | 3.7 | 0 | 0 | 2 |
| test_site_late_ways | e21c6f222a | pass | 135 | 4.8 | 0 | 0 | 2 |
| test_site_puzzles | e21c6f222a | RED | 195 | 3.3 | 0 | 0 | 2 |
| test_site_puzzles (run 2, alone) | e21c6f222a | RED | 190 | 3.3 | 0 | 0 | 0 |
| test_site_presets | e21c6f222a | pass | 240 | 4.3 | 0 | 0 | 2 |
| test_db_bosses_e2e | e21c6f222a | pass | 193 | 4.9 | 0 | 1 | 1 |
| test_last_procession_live | e21c6f222a | pass | 309 | 5.2 | 0 | 13 | 1 |
| test_site_level_ahead | e21c6f222a | pass | 190 | 5.3 | 0 | 0 | 1 |
| test_valley_site_dungeon_mount | e21c6f222a | RED (exit 0, but SCRIPT ERROR) | 288 | 6.2 | 1 | 3 | 1 |
| test_valley_site_dungeon_mount (run 2, alone) | e21c6f222a | pass | 241 | 6.2 | 0 | 3 | 0 |
| test_barrow_road | e21c6f222a | RED | 1395 | 4.3 | 0 | 0 | 2 |
| test_barrow_road (run 2, beside 2) | e21c6f222a | RED | 1394 | 4.3 | 0 | 0 | 2 |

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

### test_site_puzzles, run 2: RED (exit 1)
```
[FAIL] [S3] every family appears -- missing ["bearers_fires"]
--- last lines
  [PASS] [F12] planted: two linked rings, one of them moved alone, are rejected (167 of the throws would be so) -- ["NO_LOGIC_WAY:t_dials"]
  sample: The ancestors' niches | grade 2 | room L1R01 | clue in L1R00: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Eachann, child 
  [PASS] [T1] the riddles' own runtime under 90 s -- 47258 ms, beside 93620 ms for the plans
=== 26 passed, 1 failed ===
```

### test_valley_site_dungeon_mount, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Cannot call method 'get_script' on a null value.
at: _new_loose (res://scenes/valley/tests/test_valley_site_dungeon_mount.gd:573)
SUMMARY: 25/25 PASS, 0 FAIL
--- last lines
  [PASS] SM9 no site levels with the region off; the barrow stands
SUMMARY: 25/25 PASS, 0 FAIL
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_barrow_road, run 1: RED (exit 1)
```
[FAIL] BR1 novice: 0 of 3 came before the lord (["gave_up", "gave_up", "gave_up"])
[FAIL] BR2 novice: 15 falls in 3 journeys
[FAIL] BR2 steady: 2 falls in 3 journeys
SUMMARY: 3/6 PASS, 3 FAIL
--- last lines
  [PASS] BR1 steady: 3 of 3 came before the lord (["stuck", "stuck", "stuck"])
  [FAIL] BR2 steady: 2 falls in 3 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 3/6 PASS, 3 FAIL
```

### test_barrow_road, run 2: RED (exit 1)
```
[FAIL] BR1 novice: 0 of 3 came before the lord (["gave_up", "gave_up", "gave_up"])
[FAIL] BR2 novice: 15 falls in 3 journeys
[FAIL] BR2 steady: 2 falls in 3 journeys
SUMMARY: 3/6 PASS, 3 FAIL
--- last lines
  [PASS] BR1 steady: 3 of 3 came before the lord (["stuck", "stuck", "stuck"])
  [FAIL] BR2 steady: 2 falls in 3 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 3/6 PASS, 3 FAIL
```

test_db_posts, run 1: no verdict; the kernel killed it for memory because I imported a tree beside it. The run alone counts.

test_site_puzzles S3 is the test's own fault: 6347eecd gave the family bearers_fires the mark `by_hand`, and the planner's list (site_puzzles.gd:236) leaves such families out on purpose, but S3 still asks that every family of the table appears. It should ask only for those the planner may draw.

test_valley_site_dungeon_mount, run 1: every check passes; the one SCRIPT ERROR is in the test's own _new_loose (line 573): a node on the list of loose ones was freed before it was looked up.

test_barrow_road: the bots play fixed journeys (seeds 11 to 13), so load does not change it. What the rows say: a beginner never comes before the lord, all three journeys end after 5 falls each (gave_up; 13 of 19 rooms in the one read); a steady player comes before him every time, but stands 'stuck' there and never slays him, with 2 falls in 3 journeys (BR2 wants at most one).
