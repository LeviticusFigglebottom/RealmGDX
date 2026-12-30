# Result 1230_133024_dungeons_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-dungeons-r29 @ 9f2ddb4d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 2 red at the first run, 1 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

1 name(s) not on the commit asked, not run.

**Taken by GT10, 13:35 UTC: test_barrow_road seeds 11 and 12** (steady, careful, novice), each its own job. The four suites, the preset check and seeds 13 and 14 are GT11's; a suite that had begun here is finished and stands below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_composer | 9f2ddb4d | **FAIL** rc=1 | 206 | 3.9 | 0 |
| test_barrow_road -- --seeds=11 --skills=steady,careful,novice | 9f2ddb4d | **FAIL** rc=1 | 441 | 4.6 | 0 |
| test_site_composer (once more) | 9f2ddb4d | **FAIL** rc=1 | 200 | 3.9 | 0 |
| test_site_composer (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |

**test_site_composer** @ 9f2ddb4d (rc=1, 206 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```

**test_barrow_road -- --seeds=11 --skills=steady,careful,novice** @ 9f2ddb4d (rc=1, 441 s)
```
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [36, 50, 58, 10, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 7/9 PASS, 2 FAIL
```

test_barrow_road -- --seeds=11 --skills=steady,careful,novice @ 9f2ddb4d, lines asked for:
```
BOT_ROW {"armoured":true,"blows_blocked":6,"blows_parried":6,"blows_taken":29,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":5,"dead_ends":0,"deaths":0,"downtime_h":6.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":18.6723,"lost":0.0331,"room":"L0R01","s":8.45,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":11,"kills":11,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":8.5,"minutes_band":[10.0,30.0],"notes":["brought flanged_mace for the dwellers' weakness"],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest"],"purse_cp":114,"puzzles":4,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":4,"retreats":0,"revisits":15,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_steady","size":"hold","skill":"steady","spent":{"fight":75,"look":0,"mend":9,"solve":128,"use":16,"wait":44,"walk":240},"supplies_found":10,"supplies_used":5,"swing_hits":48,"swings":48,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":69643,"weapon":"flanged_mace"}
BOT_ROW {"armoured":true,"blows_blocked":26,"blows_parried":4,"blows_taken":104,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":2,"dead_ends":0,"deaths":5,"downtime_h":54.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":626,"back_s":28,"blows":["barrow_wight blocked 3 at 610.2","barrow_wight hit 18 at 613.0","barrow_wight hit 29 at 614.7","barrow_wight blocked 2 at 616.5","barrow_wight dodged 0 at 618.5","barrow_wight blocked 2 at 620.2","barrow_wight hit 22 at 621.7","barrow_wight hit 9 at 623.2","barrow_wight blocked 2 at 624.7","barrow_wight blocked 0 at 626.2"],"by":["Skeleton:40%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":626.1553},{"at_s":671,"back_s":28,"blows":["barrow_wight blocked 2 at 624.7","barrow_wight blocked 0 at 626.2","barrow_wight parried 0 at 656.7","barrow_wight hit 21 at 658.3","barrow_wight hit 14 at 660.0","barrow_wight hit 14 at 662.7","barrow_wight hit 14 at 664.2","barrow_wight hit 32 at 665.7","barrow_wight dodged 0 at 668.3","barrow_wight downed 4 at 671.2"],"by":["Hrodgar the Ring-Giver:53%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":671.1662},{"at_s":718,"back_s":28,"blows":["barrow_wight dodged 0 at 703.8","barrow_wight blocked 2 at 705.2","barrow_wight blocked 2 at 707.3","barrow_wight hit 14 at 708.8","barrow_wight hit 13 at 710.3","barrow_wight hit 9 at 712.1","barrow_wight hit 8 at 713.6","barrow_wight blocked 2 at 715.1","barrow_wight hit 21 at 716.6","barrow_wight downed 11 at 718.2"],"by":["Hrodgar the Ring-Giver:59%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":718.177},{"at_s":758,"back_s":28,"blows":["barrow_wight blocked 2 at 715.1","barrow_wight hit 21 at 716.6","barrow_wight downed 11 at 718.2","barrow_wight dodged 0 at 748.7","barrow_wight hit 14 at 750.1","barrow_wight hit 14 at 751.6","barrow_wight hit 14 at 753.1","barrow_wight hit 21 at 754.5","barrow_wight hit 34 at 756.1","barrow_wight downed 4 at 758.0"],"by":["Hrodgar the Ring-Giver:53%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":758.0379},{"at_s":800,"blows":["barrow_wight downed 4 at 758.0","barrow_wight blocked 2 at 788.5","barrow_wight hit 14 at 790.0","barrow_wight blocked 2 at 790.6","barrow_wight hit 14 at 792.0","barrow_wight blocked 2 at 793.4","barrow_wight hit 27 at 795.4","barrow_wight guard_break 0 at 797.0","barrow_wight hit 33 at 798.4","barrow_wight downed 6 at 800.0"],"by":["Hrodgar the Ring-Giver:53%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":800.0488}],"first_fight":{"boss":false,"fell":false,"from":10.8602,"lost":0.3684,"room":"L0R01","s":6.1,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":14,"kills":19,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":13.3,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest","rest","rest","rest","rest","rest"],"purse_cp":11,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":57,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_careful","size":"hold","skill":"careful","spent":{"fight":156,"look":0,"mend":27,"solve":97,"use":14,"wait":64,"walk":443},"supplies_found":12,"supplies_used":17,"swing_hits":157,"swings":157,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":161632,"weapon":"rondel_dagger"}
BOT_ROW {"armoured":true,"blows_blocked":17,"blows_parried":5,"blows_taken":79,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":0,"dead_ends":0,"deaths":5,"downtime_h":33.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":123,"back_s":36,"blows":["skeleton blocked 3 at 41.3","skeleton blocked 3 at 110.3","skeleton hit 21 at 111.8","skeleton hit 12 at 113.3","skeleton hit 22 at 114.8","skeleton hit 20 at 115.4","skeleton parried 0 at 117.0","skeleton hit 21 at 119.3","skeleton hit 21 at 121.1","skeleton downed 8 at 122.6"],"by":["Skeleton:8%"],"kit":{"bandages":10,"healing_draught":2},"level":1,"lord":false,"room":"L1R04","up_hp":0.85,"up_s":167.641},{"at_s":263,"back_s":50,"blows":["skeleton parried 0 at 207.3","skeleton blocked 3 at 231.7","skeleton guard_break 0 at 233.2","skeleton hit 21 at 234.7","barrow_wight dodged 0 at 254.9","barrow_wight blocked 3 at 256.4","barrow_wight hit 13 at 258.1","barrow_wight blocked 3 at 259.8","skeleton hit 14 at 261.2","skeleton downed 11 at 262.7"],"by":["Skeleton:87%"],"kit":{"bandages":10,"healing_draught":1},"level":1,"lord":false,"room":"L1R07","up_hp":0.85,"up_s":307.7482},{"at_s":398,"back_s":58,"blows":["mummy dodged 0 at 386.3","mummy hit 22 at 388.3","mummy hit 20 at 389.9","skeleton hit 13 at 390.1","mummy parried 0 at 391.6","skeleton blocked 3 at 391.9","skeleton hit 13 at 393.4","mummy blocked 3 at 394.9","skeleton hit 21 at 396.4","skeleton downed 1 at 397.9"],"by":["Skeleton:50%","Skeleton:67%"],"kit":{"bandages":1,"healing_draught":0},"level":1,"lord":false,"room":"L1R08","up_hp":0.85,"up_s":442.9266},{"at_s":761,"back_s":10,"blows":["barrow_wight hit 29 at 745.8","barrow_wight hit 36 at 748.0","barrow_wight dodged 0 at 750.9","barrow_wight blocked 2 at 752.6","barrow_wight hit 9 at 754.2","barrow_wight hit 36 at 756.2","barrow_wight hit 14 at 757.8","barrow_wight hit 22 at 759.3","barrow_wight blocked 2 at 760.9","barrow_wight downed 12 at 761.1"],"by":["Hrodgar the Ring-Giver:44%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":761.1134},{"at_s":787,"blows":["barrow_wight hit 22 at 759.3","barrow_wight blocked 2 at 760.9","barrow_wight downed 12 at 761.1","barrow_wight hit 9 at 774.1","barrow_wight blocked 2 at 776.9","barrow_wight hit 15 at 779.8","barrow_wight blocked 2 at 781.3","barrow_wight hit 14 at 782.8","barrow_wight hit 36 at 784.6","barrow_wight downed 7 at 787.4"],"by":["Hrodgar the Ring-Giver:51%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"room":"L0R06","up_hp":0.85,"up_s":787.4296}],"first_fight":{"boss":false,"fell":false,"from":10.8602,"lost":0.461,"room":"L0R01","s":6.2,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":10,"kills":13,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":1,"minutes":13.1,"minutes_band":[10.0,30.0],"notes":["refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest"],"purse_cp":3,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":57,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_novice","size":"hold","skill":"novice","spent":{"fight":107,"look":0,"mend":26,"solve":84,"use":20,"wait":8,"walk":542},"supplies_found":12,"supplies_used":17,"swing_hits":117,"swings":117,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":176576,"weapon":"rondel_dagger"}
  [PASS] BR4 novice, seed 11: comes before the lord (gave_up), falls ["L1R04", "L1R07", "L1R08", "L0R06", "L0R06"]
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [36, 50, 58, 10, -1]
  [PASS] BR4 novice, seed 11: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 7/9 PASS, 2 FAIL
```

**test_site_composer (once more)** @ 9f2ddb4d (rc=1, 200 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```

**test_site_composer (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```
