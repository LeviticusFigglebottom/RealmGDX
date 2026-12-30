# Result 1230_015816_dungeons_road_gt11b (part, 8 to come, 03:08 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 974f45ac39; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **4 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with 1230_001214_dungeons_r29 (6347eecd) and 1230_002523_dungeons_r29 (1b989dd7): both commits are in this one. test_site_level_ahead and test_valley_site_dungeon_mount were green today on 22b47333, but native code has changed since: run. From 03:01 UTC the tree stands on e21c6f22 (1230_025916_dungeons_made), which holds all of these; the commit column says where each row ran. test_site_composer is in that answer.

Still to come: test_barrow_road, test_db_bosses_e2e, test_db_posts, test_last_procession_live, test_site_level_ahead, test_site_presets, test_site_puzzles, test_valley_site_dungeon_mount

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_loot_roller | 974f45ac39 | pass | 34 | 3.2 | 0 | 0 | 1 |
| test_db_loot_rules | 974f45ac39 | pass | 32 | 3.2 | 0 | 0 | 1 |
| test_db_posts | 974f45ac39 | killed (memory?) | 130 | 4.0 | 0 | 0 | 1 |
| test_last_procession | e21c6f222a | pass | 52 | 3.7 | 0 | 0 | 2 |
| test_site_late_ways | e21c6f222a | pass | 135 | 4.8 | 0 | 0 | 2 |

### test_db_posts, run 1: killed (memory?) (exit -9)
```
(no FAIL line)
--- last lines
  [PASS] PO2 planted: the same plan with its mark does
  [PASS] PO3 every one of 586 priced rooms holds a meant thing -- []
  [PASS] PO3 no site passes the caps of loot -- []
  [PASS] PO3 planted: rooms without a price are drawn as before, and 861 of them hold none
```

test_db_posts, run 1: no verdict on the suite. The kernel killed it for memory because I imported a tree beside it; the run alone counts.
