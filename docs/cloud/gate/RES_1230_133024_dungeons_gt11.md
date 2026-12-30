# Result 1230_133024_dungeons_gt11 (final, 14:17 UTC, by GT11)
- branch: claude/prod-dungeons-r29 @ 9f2ddb4d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **2 pass, 5 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 13:33 UTC: test_site_composer, test_db_bosses_unit, test_db_bosses_e2e, test_last_procession_live, preset_check of the two made_bearers_fire, and test_barrow_road seeds 13 and 14.** Seeds 11 and 12 are free.

**In short:** db_bosses_unit and last_procession_live green. **New on this commit: the shortcut of both made_bearers_fire cannot be reached** (site_composer CO2 and preset_check; twice). Room to fight: L1R03 has 94 of 96 places, made_undermining_2 L0R07 62 of 64. The barrow road at seed 13: the careful and the steady one come before the lord (BR1), fall 5 and 3 times in all and give up (BR2); the novice gives up before he is there (BR4). No fall came from a blow nobody told of (BR3).
- **test_db_bosses_e2e BE5: known, not this commit's.** The hoard's own line is cut because four notices wait already (valley_hud.gd `_toast_waits`; proved by GT9 in RES_1229_222413_lead-core_gt9). The cure fc8b72da of claude/cloud-z-notices makes it green; this branch does not hold it.

**preset_check, both made_bearers_fire: 6 faults** (7cbf20d4 had 1, GT11b). New: on L1 the shortcut (mech:m_shortcut, link K02 at (445, 24, 94)) cannot be reached, in both. L1R03 has 94 places where a fight wants 96. All its lines:
```
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest 8e374b4f7ba5
  plan: ok
  built in 7928 ms, the end seen from 0 places in the first room
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest e8a28f4eae47
  plan: ok
  built in 7952 ms, the end seen from 0 places in the first room
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
PRESET CHECK faults=6
```

**test_barrow_road, seed 13.** Every BOT_ROW and every PASS/FAIL line, whole:
```
BOT_ROW {"armoured":true,"blows_blocked":43,"blows_parried":28,"blows_taken":170,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":5,"dead_ends":0,"deaths":3,"downtime_h":46.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":539,"back_s":28,"blows":["barrow_wight dodged 0 at 524.8","barrow_wight blocked 2 at 526.6","barrow_wight guard_break 0 at 527.9","barrow_wight hit 23 at 529.4","barrow_wight parried 0 at 531.1","barrow_wight dodged 0 at 531.6","barrow_wight blocked 2 at 534.3","barrow_wight parried 0 at 535.9","barrow_wight hit 23 at 537.3","barrow_wight downed 21 at 538.8"],"by":["Hrodgar Under-Lord:28%","Skeleton:74%"],"kit":{"bandages":1,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":538.849},{"at_s":613,"back_s":28,"blows":["barrow_wight blocked 2 at 598.6","barrow_wight hit 24 at 600.1","barrow_wight guard_break 0 at 602.1","barrow_wight hit 14 at 603.8","barrow_wight hit 23 at 605.1","barrow_wight parried 0 at 606.6","barrow_wight blocked 2 at 608.4","barrow_wight guard_break 0 at 610.2","barrow_wight blocked 2 at 611.9","barrow_wight downed 16 at 613.3"],"by":["Hrodgar Under-Lord:18%","Skeleton:54%","Skeleton:50%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":613.3373},{"at_s":745,"blows":["barrow_wight hit 14 at 729.5","barrow_wight blocked 2 at 731.0","barrow_wight hit 34 at 732.7","barrow_wight hit 14 at 734.4","barrow_wight hit 9 at 735.9","barrow_wight blocked 2 at 737.2","barrow_wight dodged 0 at 738.7","barrow_wight hit 36 at 740.7","barrow_wight hit 36 at 743.3","barrow_wight downed 11 at 744.8"],"by":["Hrodgar Under-Lord:21%","Skeleton:50%"],"kit":{"bandages":1,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":744.8081}],"first_fight":{"boss":false,"fell":false,"from":18.4144,"lost":0.1248,"room":"L0R01","s":12.05,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":14,"kills":19,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":12.4,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest","rest"],"purse_cp":10,"puzzles":4,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":4,"restocked":2,"retreats":2,"revisits":28,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":13,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s13_steady","size":"hold","skill":"steady","spent":{"fight":256,"look":0,"mend":41,"solve":131,"use":16,"wait":68,"walk":233},"supplies_found":11,"supplies_used":25,"swing_hits":217,"swings":218,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":216794,"weapon":"rondel_dagger"}
BOT_ROW {"armoured":true,"blows_blocked":22,"blows_parried":8,"blows_taken":114,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":1,"dead_ends":0,"deaths":5,"downtime_h":45.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":238,"back_s":58,"blows":["skeleton hit 21 at 224.4","skeleton hit 13 at 225.9","skeleton hit 13 at 227.4","skeleton hit 12 at 228.9","skeleton hit 21 at 230.4","skeleton hit 13 at 231.9","skeleton hit 12 at 233.4","skeleton hit 22 at 234.9","skeleton blocked 3 at 236.5","skeleton downed 6 at 238.0"],"by":["Skeleton:4%"],"kit":{"bandages":0,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":282.9981},{"at_s":521,"back_s":28,"blows":["barrow_wight parried 0 at 504.5","barrow_wight hit 20 at 506.2","barrow_wight blocked 2 at 508.2","barrow_wight hit 14 at 509.7","barrow_wight blocked 2 at 511.7","barrow_wight guard_break 0 at 513.2","barrow_wight parried 0 at 514.7","barrow_wight guard_break 0 at 517.0","barrow_wight hit 21 at 519.7","barrow_wight downed 15 at 521.3"],"by":["Hrodgar Under-Lord:41%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":521.2964},{"at_s":576,"back_s":28,"blows":["barrow_wight dodged 0 at 562.7","barrow_wight hit 8 at 564.8","barrow_wight blocked 2 at 566.3","barrow_wight hit 34 at 568.4","barrow_wight hit 13 at 570.1","barrow_wight blocked 2 at 571.6","barrow_wight blocked 2 at 573.0","barrow_wight guard_break 0 at 573.1","barrow_wight hit 23 at 574.5","barrow_wight downed 25 at 576.4"],"by":["Hrodgar Under-Lord:30%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":576.4347},{"at_s":628,"back_s":28,"blows":["barrow_wight hit 14 at 617.0","barrow_wight guard_break 0 at 618.5","barrow_wight guard_break 0 at 620.7","barrow_wight hit 14 at 622.2","barrow_wight hit 9 at 623.7","barrow_wight hit 24 at 623.8","barrow_wight hit 9 at 623.9","barrow_wight guard_break 0 at 625.4","barrow_wight hit 13 at 626.9","barrow_wight downed 15 at 628.0"],"by":["Hrodgar Under-Lord:26%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":627.973},{"at_s":678,"blows":["barrow_wight blocked 2 at 665.0","barrow_wight blocked 2 at 666.5","barrow_wight guard_break 0 at 668.2","barrow_wight hit 23 at 668.9","barrow_wight hit 9 at 670.4","barrow_wight hit 36 at 671.5","barrow_wight hit 14 at 672.9","barrow_wight blocked 2 at 674.4","barrow_wight hit 14 at 676.6","barrow_wight downed 2 at 678.1"],"by":["Skeleton:14%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":678.1113}],"first_fight":{"boss":false,"fell":false,"from":6.8218,"lost":0.2001,"room":"L0R01","s":8.65,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":13,"kills":15,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":11.3,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest","rest","rest"],"purse_cp":11,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":35,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":13,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s13_careful","size":"hold","skill":"careful","spent":{"fight":168,"look":0,"mend":37,"solve":91,"use":16,"wait":40,"walk":327},"supplies_found":19,"supplies_used":24,"swing_hits":161,"swings":162,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":218759,"weapon":"rondel_dagger"}
BOT_ROW {"armoured":true,"blows_blocked":15,"blows_parried":3,"blows_taken":53,"boss_reached":false,"boss_slain":false,"cleared":false,"clues_read":2,"dead_ends":0,"deaths":5,"downtime_h":30.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":112,"back_s":93,"blows":["skeleton blocked 3 at 9.9","skeleton hit 21 at 11.4","skeleton hit 21 at 12.9","skeleton blocked 3 at 14.4","skeleton hit 13 at 38.4","skeleton blocked 3 at 39.9","skeleton hit 22 at 110.8","skeleton downed 13 at 112.3"],"by":["Skeleton:67%"],"kit":{"bandages":10,"healing_draught":4},"level":1,"lord":false,"room":"L1R02","up_hp":0.85,"up_s":157.3475},{"at_s":318,"back_s":35,"blows":["barrow_wight parried 0 at 282.7","skeleton parried 0 at 284.3","skeleton hit 13 at 286.2","skeleton blocked 3 at 287.7","skeleton blocked 3 at 290.1","skeleton guard_break 0 at 291.6","skeleton hit 20 at 312.9","skeleton blocked 3 at 314.9","skeleton hit 20 at 316.4","skeleton downed 1 at 317.9"],"by":["Skeleton:4%"],"kit":{"bandages":10,"healing_draught":0},"level":1,"lord":false,"room":"L1R04","up_hp":0.85,"up_s":362.9256},{"at_s":431,"back_s":58,"blows":["skeleton hit 20 at 316.4","skeleton downed 1 at 317.9","mummy hit 13 at 422.6","mummy hit 20 at 424.2","mummy hit 21 at 425.8","skeleton blocked 3 at 426.5","mummy blocked 3 at 428.0","mummy hit 13 at 429.6","mummy hit 20 at 431.2","skeleton downed 10 at 431.3"],"by":["Mummy:5%","Skeleton:100%"],"kit":{"bandages":8,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":476.3001},{"at_s":544,"back_s":58,"blows":["mummy hit 13 at 429.6","mummy hit 20 at 431.2","skeleton downed 10 at 431.3","mummy blocked 3 at 536.0","mummy hit 20 at 537.6","mummy hit 21 at 539.2","skeleton hit 22 at 539.9","mummy hit 13 at 541.5","skeleton hit 20 at 543.0","skeleton downed 5 at 544.5"],"by":["Skeleton:100%"],"kit":{"bandages":6,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":589.4746},{"at_s":657,"blows":["mummy hit 13 at 541.5","skeleton hit 20 at 543.0","skeleton downed 5 at 544.5","mummy hit 13 at 649.1","mummy blocked 3 at 650.7","mummy blocked 3 at 652.3","skeleton hit 22 at 652.9","mummy hit 21 at 654.4","skeleton hit 22 at 655.0","skeleton downed 1 at 656.5"],"by":["Skeleton:100%"],"kit":{"bandages":5,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":701.5491}],"first_fight":{"boss":false,"fell":false,"from":6.8218,"lost":0.492,"room":"L0R01","s":7.8,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":6,"kills":8,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":1,"minutes":11.7,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":[],"purse_cp":3,"puzzles":2,"puzzles_far":0,"puzzles_forced":2,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":47,"rooms":19,"rooms_seen":13,"secrets_found":0,"seed":13,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s13_novice","size":"hold","skill":"novice","spent":{"fight":80,"look":0,"mend":14,"solve":52,"use":16,"wait":0,"walk":540},"supplies_found":10,"supplies_used":10,"swing_hits":72,"swings":72,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":177189,"weapon":"rondel_dagger"}
  [FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R02", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 13: seconds back to where he fell [93, 35, 58, 58, -1]
  [PASS] BR4 novice, seed 13: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 3 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```

**test_barrow_road, seed 14.** The careful one falls five times and gives up; the steady one is within what BR2 allows; the novice gives up before the lord. Every BOT_ROW and every PASS/FAIL line, whole:
```
BOT_ROW {"armoured":true,"blows_blocked":14,"blows_parried":15,"blows_taken":83,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":3,"dead_ends":0,"deaths":0,"downtime_h":6.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":18.4086,"lost":0.6122,"room":"L0R01","s":19.0,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":11,"kills":17,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":10.0,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest"],"purse_cp":114,"puzzles":4,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":4,"retreats":0,"revisits":19,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":14,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s14_steady","size":"hold","skill":"steady","spent":{"fight":150,"look":0,"mend":30,"solve":114,"use":16,"wait":54,"walk":234},"supplies_found":12,"supplies_used":17,"swing_hits":129,"swings":130,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":91798,"weapon":"rondel_dagger"}
BOT_ROW {"armoured":true,"blows_blocked":20,"blows_parried":3,"blows_taken":102,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":3,"dead_ends":0,"deaths":5,"downtime_h":45.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":249,"back_s":139,"blows":["skeleton hit 13 at 236.8","skeleton hit 21 at 238.3","skeleton hit 13 at 239.8","skeleton hit 13 at 241.3","mummy hit 12 at 242.7","skeleton hit 13 at 244.1","skeleton hit 13 at 245.6","mummy parried 0 at 246.1","skeleton hit 22 at 247.5","skeleton downed 21 at 249.0"],"by":["Mummy:85%","Skeleton:41%"],"kit":{"bandages":0,"healing_draught":0},"level":1,"lord":false,"room":"L1R09","up_hp":0.85,"up_s":294.0209},{"at_s":573,"back_s":28,"blows":["barrow_wight dodged 0 at 552.4","barrow_wight hit 18 at 555.3","barrow_wight blocked 1 at 557.0","barrow_wight hit 36 at 559.2","barrow_wight hit 29 at 562.1","barrow_wight dodged 0 at 563.8","barrow_wight dodged 0 at 566.7","barrow_wight hit 21 at 569.5","barrow_wight hit 20 at 571.1","barrow_wight downed 36 at 573.2"],"by":["Hrodgar the Ring-Giver:43%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":573.2166},{"at_s":629,"back_s":28,"blows":["barrow_wight blocked 2 at 614.2","barrow_wight hit 34 at 615.7","barrow_wight hit 20 at 617.3","barrow_wight blocked 2 at 620.4","barrow_wight hit 36 at 622.2","barrow_wight guard_break 0 at 623.9","barrow_wight blocked 2 at 625.2","barrow_wight guard_break 0 at 626.7","barrow_wight hit 9 at 627.2","barrow_wight downed 3 at 628.7"],"by":["Skeleton:87%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":628.6549},{"at_s":671,"back_s":28,"blows":["barrow_wight downed 3 at 628.7","barrow_wight hit 9 at 659.0","barrow_wight hit 24 at 660.3","barrow_wight hit 36 at 661.8","barrow_wight hit 36 at 663.8","barrow_wight hit 14 at 665.5","barrow_wight hit 25 at 666.7","barrow_wight hit 9 at 667.1","barrow_wight hit 36 at 668.7","barrow_wight downed 2 at 670.7"],"by":["Hrodgar the Ring-Giver:25%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":670.6932},{"at_s":719,"blows":["barrow_wight hit 36 at 705.8","barrow_wight blocked 2 at 707.5","barrow_wight dodged 0 at 708.8","barrow_wight hit 24 at 710.3","barrow_wight hit 8 at 711.0","barrow_wight blocked 2 at 712.5","barrow_wight dodged 0 at 714.0","barrow_wight hit 35 at 716.2","barrow_wight hit 8 at 717.8","barrow_wight downed 5 at 719.2"],"by":["Hrodgar the Ring-Giver:24%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":719.1815}],"first_fight":{"boss":false,"fell":false,"from":10.7641,"lost":0.3776,"room":"L0R01","s":6.2,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":10,"kills":12,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":12.0,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest","rest","rest"],"purse_cp":11,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":43,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":14,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s14_careful","size":"hold","skill":"careful","spent":{"fight":138,"look":0,"mend":36,"solve":102,"use":16,"wait":40,"walk":388},"supplies_found":18,"supplies_used":23,"swing_hits":152,"swings":152,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":173753,"weapon":"rondel_dagger"}
BOT_ROW {"armoured":true,"blows_blocked":9,"blows_parried":2,"blows_taken":56,"boss_reached":false,"boss_slain":false,"cleared":false,"clues_read":0,"dead_ends":0,"deaths":5,"downtime_h":30.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":150,"back_s":50,"blows":["barrow_wight blocked 3 at 137.1","barrow_wight hit 13 at 138.8","barrow_wight hit 20 at 140.5","barrow_wight hit 21 at 142.2","barrow_wight dodged 0 at 143.9","skeleton dodged 0 at 144.0","skeleton hit 20 at 145.5","skeleton hit 12 at 147.0","skeleton hit 20 at 148.5","skeleton downed 9 at 150.0"],"by":["Skeleton:27%"],"kit":{"bandages":10,"healing_draught":1},"level":1,"lord":false,"room":"L1R07","up_hp":0.85,"up_s":195.0323},{"at_s":264,"back_s":58,"blows":["skeleton hit 13 at 254.0","skeleton hit 20 at 255.5","skeleton hit 14 at 257.0","skeleton hit 20 at 258.5","skeleton hit 12 at 260.0","mummy hit 13 at 260.4","skeleton blocked 3 at 261.2","mummy hit 21 at 262.7","skeleton hit 13 at 263.4","skeleton downed 1 at 264.1"],"by":["Skeleton:8%","Skeleton:100%"],"kit":{"bandages":9,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":309.1326},{"at_s":381,"back_s":58,"blows":["skeleton hit 12 at 367.9","skeleton hit 20 at 369.4","skeleton hit 13 at 370.9","skeleton blocked 3 at 372.4","mummy hit 20 at 373.9","skeleton hit 13 at 375.3","skeleton blocked 3 at 376.8","mummy hit 14 at 378.3","mummy hit 21 at 379.9","skeleton downed 5 at 381.1"],"by":["Skeleton:86%"],"kit":{"bandages":6,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":426.111},{"at_s":495,"back_s":58,"blows":["skeleton blocked 3 at 376.8","mummy hit 14 at 378.3","mummy hit 21 at 379.9","skeleton downed 5 at 381.1","mummy hit 20 at 488.2","mummy hit 21 at 489.8","mummy hit 20 at 491.4","mummy guard_break 0 at 493.0","skeleton hit 13 at 493.3","mummy downed 11 at 494.8"],"by":["Mummy:5%"],"kit":{"bandages":5,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":539.7853},{"at_s":613,"blows":["skeleton hit 13 at 493.3","mummy downed 11 at 494.8","mummy hit 20 at 601.9","mummy hit 21 at 603.5","mummy blocked 3 at 605.1","mummy hit 13 at 606.7","skeleton hit 13 at 608.2","skeleton hit 13 at 609.7","skeleton hit 22 at 611.2","skeleton downed 0 at 612.7"],"by":["Skeleton:54%"],"kit":{"bandages":3,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":657.6596}],"first_fight":{"boss":false,"fell":false,"from":10.8602,"lost":0.131,"room":"L0R01","s":5.1,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":6,"kills":7,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":0,"minutes":11.0,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":[],"purse_cp":0,"puzzles":2,"puzzles_far":0,"puzzles_forced":2,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":46,"rooms":19,"rooms_seen":11,"secrets_found":0,"seed":14,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s14_novice","size":"hold","skill":"novice","spent":{"fight":66,"look":0,"mend":18,"solve":40,"use":14,"wait":0,"walk":520},"supplies_found":10,"supplies_used":12,"swing_hits":79,"swings":79,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":166623,"weapon":"rondel_dagger"}
  [FAIL] BR4 novice, seed 14: comes before the lord (gave_up), falls ["L1R07", "L1R08", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 14: seconds back to where he fell [50, 58, 58, 58, -1]
  [PASS] BR4 novice, seed 14: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 6/9 PASS, 3 FAIL
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_bosses_unit | 9f2ddb4d | pass | 59 | 3.3 | 0 | 0 | 0 |
| preset_check | 9f2ddb4d | **FAIL** rc=1 | 97 | 3.7 | 0 | 0 | 1 |
| test_site_composer | 9f2ddb4d | **FAIL** rc=1 | 262 | 3.8 | 0 | 0 | 2 |
| test_last_procession_live | 9f2ddb4d | pass | 396 | 5.1 | 0 | 13 | 2 |
| test_barrow_road_seed13 | 9f2ddb4d | **FAIL** rc=1 | 655 | 4.3 | 0 | 0 | 2 |
| test_site_composer (again, alone) | 9f2ddb4d | **FAIL** rc=1 | 213 | 3.7 | 0 | 0 | 0 |
| test_db_bosses_e2e | 9f2ddb4d | **FAIL** rc=1 | 188 | 4.9 | 0 | 1 | 0 |
| test_barrow_road_seed14 | 9f2ddb4d | **FAIL** rc=1 | 476 | 4.3 | 0 | 0 | 1 |

**preset_check** @ 9f2ddb4d (rc=1, 97 s)
```
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest e8a28f4eae47
  plan: ok
  built in 7952 ms, the end seen from 0 places in the first room
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
PRESET CHECK faults=6

```

**test_site_composer** @ 9f2ddb4d (rc=1, 262 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```

**test_barrow_road_seed13** @ 9f2ddb4d (rc=1, 655 s)
```
  [FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R02", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 13: seconds back to where he fell [93, 35, 58, 58, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [FAIL] BR2 steady: 3 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
```

**test_site_composer (again, alone)** @ 9f2ddb4d (rc=1, 213 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```

**test_db_bosses_e2e** @ 9f2ddb4d (rc=1, 188 s)
```
  [FAIL] BE5 what he kept is told on the screen: "Physician Maud Harrow the Black Physician falls. You take: blight ichor."
SUMMARY: 11/12 PASS, 1 FAIL
```

**test_barrow_road_seed14** @ 9f2ddb4d (rc=1, 476 s)
```
  [FAIL] BR4 novice, seed 14: comes before the lord (gave_up), falls ["L1R07", "L1R08", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 14: seconds back to where he fell [50, 58, 58, 58, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 6/9 PASS, 3 FAIL
```
