# RES 1230_141757_dungeons_gt7
- **in work, 2 to go**, GT7, 2026-12-30 15:06 UTC. claude/prod-dungeons-r29 b7c48b20f. **Taken by GT7, 14:19 UTC: test_site_composer, test_db_bosses_unit, test_last_procession; seeds 13, 14, 15; preset_check last_procession on this commit and on 7cbf20d4d.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 4 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **preset_check, your question: neither is new.** `last_procession` says the same on b7c48b20f and on 7cbf20d4d, line for line: `plan: PACK_WITHOUT_LOOP:far`, `space: L1 FIGHT_ROOM_TIGHT:L1R07:62<64`, faults=2; the same place too (digest 13d833ce43a0). walk, shortcut, view and play are ok on both. All lines of both are at the end.
- `test_site_composer`: **53 of 54** (45 on 38f788554, RES_1230_111443; the pumps can be played now). Left is made_undermining_2, `space`: L0 FIGHT_ROOM_TIGHT:L0R07 62<64.
- `test_db_bosses_unit` 42 of 42, `test_last_procession`: green.

**seed15**
```
BOT_ROW {"armoured":true,"blows_blocked":11,"blows_parried":4,"blows_taken":34,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":5,"dead_ends":0,"deaths":0,"downtime_h":3.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":18.4113,"lost":0.0311,"room":"L0R01","s":8.95,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":11,"kills":11,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":8.4,"minutes_band":[10.0,30.0],"notes":["brought flanged_mace for the dwellers' weakness","refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest"],"purse_cp":114,"puzzles":4,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":4,"retreats":0,"revisits":13,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":15,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s15_steady","size":"hold","skill":"steady","spent":{"fight":75,"look":0,"mend":16,"solve":129,"use":18,"wait":36,"walk":228},"supplies_found":10,"supplies_used":9,"swing_hits":48,"swings":48,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":99337,"weapon":"flanged_mace"}
BOT_ROW {"armoured":true,"blows_blocked":17,"blows_parried":4,"blows_taken":79,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":2,"dead_ends":0,"deaths":2,"downtime_h":21.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","falls":[{"at_s":223,"back_s":131,"before":{},"blows":["skeleton hit 13 at 195.7","skeleton hit 13 at 197.2","mummy hit 20 at 208.9","mummy hit 21 at 210.5","mummy parried 0 at 212.1","skeleton hit 13 at 215.5","skeleton hit 13 at 217.0","skeleton hit 20 at 218.5","skeleton parried 0 at 220.0","skeleton downed 10 at 223.3"],"by":["Skeleton:50%"],"kit":{"bandages":0,"healing_draught":0},"level":1,"lord":false,"lord_blows":[],"room":"L1R08","up_hp":0.85,"up_s":268.2842},{"at_s":583,"back_s":28,"before":{"at_s":544,"hp":100,"kit":{"bandages":0,"healing_draught":2}},"blows":["barrow_wight parried 0 at 554.3","barrow_wight hit 9 at 557.3","barrow_wight hit 34 at 559.4","barrow_wight blocked 2 at 561.4","barrow_wight blocked 3 at 561.5","barrow_wight blocked 2 at 563.3","barrow_wight hit 20 at 564.8","barrow_wight guard_break 0 at 567.2","barrow_wight blocked 2 at 580.7","barrow_wight downed 25 at 582.8"],"by":["Eadwulf the Barrow-King:22%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"breath":100,"busy":false,"counter":true,"dark":false,"how":"block","hp":72,"lord":true,"lost":28,"read":false,"res":"hit","shown_s":0.75,"stroke":"","t":547.0},{"breath":70,"busy":true,"counter":true,"dark":false,"how":"block","hp":43,"lord":true,"lost":29,"read":false,"res":"hit","shown_s":0.75,"stroke":"","t":548.7},{"breath":41,"busy":false,"counter":true,"dark":false,"how":"block","hp":7,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.3,"stroke":"heavy","t":550.9},{"breath":25,"busy":false,"counter":false,"dark":false,"how":"block","hp":52,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.75,"stroke":"","t":554.3},{"breath":0,"busy":true,"counter":false,"dark":false,"how":"dodge","hp":43,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":557.3},{"breath":3,"busy":false,"counter":true,"dark":false,"how":"block","hp":10,"lord":true,"lost":34,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":559.4},{"breath":40,"busy":false,"counter":false,"dark":false,"how":"block","hp":52,"lord":false,"lost":2,"read":true,"res":"blocked","shown_s":0.5,"stroke":"barrow_wight#1","t":561.4},{"breath":40,"busy":false,"counter":false,"dark":false,"how":"block","hp":49,"lord":true,"lost":3,"read":true,"res":"blocked","shown_s":0.6,"stroke":"heavy","t":561.5},{"breath":8,"busy":false,"counter":false,"dark":false,"how":"block","hp":47,"lord":false,"lost":2,"read":true,"res":"blocked","shown_s":0.7,"stroke":"barrow_wight#1","t":563.3},{"breath":0,"busy":true,"counter":false,"dark":false,"how":"block","hp":27,"lord":true,"lost":20,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":564.8},{"breath":0,"busy":true,"counter":false,"dark":true,"how":"block","hp":27,"lord":false,"lost":0,"read":true,"res":"guard_break","shown_s":0.7,"stroke":"barrow_wight#2","t":567.2},{"breath":100,"busy":false,"counter":false,"dark":false,"how":"block","hp":25,"lord":false,"lost":2,"read":true,"res":"blocked","shown_s":0.7,"stroke":"barrow_wight#1","t":580.7},{"breath":61,"busy":true,"counter":true,"dark":false,"how":"dodge","hp":0,"lord":true,"lost":25,"read":false,"res":"downed","shown_s":0.8,"stroke":"sweep","t":582.8}],"room":"L0R06","up_hp":0.85,"up_s":582.816}],"first_fight":{"boss":false,"fell":false,"from":22.5596,"lost":0.5668,"room":"L0R01","s":7.5,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":11,"kills":15,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":11.1,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest"],"purse_cp":113,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":31,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":15,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s15_careful","size":"hold","skill":"careful","spent":{"fight":149,"look":0,"mend":34,"solve":98,"use":16,"wait":24,"walk":346},"supplies_found":16,"supplies_used":21,"swing_hits":132,"swings":132,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":158647,"weapon":"rondel_dagger"}
BOT_ROW {"armoured":true,"blows_blocked":3,"blows_parried":2,"blows_taken":47,"boss_reached":false,"boss_slain":false,"cleared":false,"clues_read":1,"dead_ends":0,"deaths":5,"downtime_h":30.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":54,"back_s":3,"before":{},"blows":["skeleton hit 14 at 23.7","skeleton hit 22 at 25.2","skeleton hit 13 at 26.7","skeleton hit 21 at 51.1","skeleton hit 21 at 52.6","skeleton downed 9 at 54.1"],"by":["Skeleton:4%"],"kit":{"bandages":6,"healing_draught":2},"level":0,"lord":false,"lord_blows":[],"room":"L0R01","up_hp":0.85,"up_s":54.4073},{"at_s":182,"back_s":36,"before":{},"blows":["skeleton hit 21 at 169.7","skeleton hit 13 at 171.2","skeleton hit 13 at 172.7","skeleton hit 13 at 174.2","skeleton hit 12 at 174.5","skeleton hit 21 at 176.0","skeleton hit 12 at 177.5","skeleton hit 21 at 179.0","skeleton hit 22 at 180.5","skeleton downed 5 at 182.0"],"by":["Skeleton:21%"],"kit":{"bandages":10,"healing_draught":1},"level":1,"lord":false,"lord_blows":[],"room":"L1R04","up_hp":0.85,"up_s":226.9799},{"at_s":317,"back_s":58,"before":{},"blows":["barrow_wight parried 0 at 295.1","skeleton blocked 3 at 295.3","skeleton dodged 0 at 296.8","skeleton parried 0 at 298.3","mummy blocked 3 at 309.1","mummy hit 12 at 310.7","mummy hit 21 at 312.3","mummy hit 21 at 313.9","mummy hit 21 at 315.5","skeleton downed 10 at 317.0"],"by":["Skeleton:100%"],"kit":{"bandages":7,"healing_draught":0},"level":1,"lord":false,"lord_blows":[],"room":"L1R08","up_hp":0.85,"up_s":361.9634},{"at_s":432,"back_s":58,"before":{},"blows":["mummy hit 21 at 312.3","mummy hit 21 at 313.9","mummy hit 21 at 315.5","skeleton downed 10 at 317.0","mummy dodged 0 at 424.0","mummy hit 21 at 425.5","mummy hit 21 at 427.1","skeleton hit 20 at 428.6","skeleton hit 21 at 430.1","skeleton downed 2 at 431.6"],"by":["Mummy:20%","Skeleton:86%"],"kit":{"bandages":6,"healing_draught":0},"level":1,"lord":false,"lord_blows":[],"room":"L1R08","up_hp":0.85,"up_s":476.6444},{"at_s":549,"before":{},"blows":["skeleton hit 21 at 430.1","skeleton downed 2 at 431.6","mummy hit 13 at 538.7","mummy dodged 0 at 540.3","mummy hit 21 at 541.8","mummy hit 20 at 543.4","skeleton hit 13 at 544.9","skeleton hit 13 at 546.4","skeleton hit 21 at 547.9","skeleton downed 3 at 549.4"],"by":["Mummy:14%","Skeleton:74%"],"kit":{"bandages":4,"healing_draught":0},"level":1,"lord":false,"lord_blows":[],"room":"L1R08","up_hp":0.85,"up_s":594.4255}],"first_fight":{"boss":false,"fell":false,"from":22.3371,"lost":0.4869,"room":"L0R01","s":5.45,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":5,"kills":5,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":1,"minutes":9.9,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":[],"purse_cp":4,"puzzles":3,"puzzles_far":0,"puzzles_forced":2,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":37,"rooms":19,"rooms_seen":13,"secrets_found":0,"seed":15,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s15_novice","size":"hold","skill":"novice","spent":{"fight":55,"look":0,"mend":17,"solve":52,"use":14,"wait":0,"walk":457},"supplies_found":10,"supplies_used":11,"swing_hits":65,"swings":65,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":196445,"weapon":"rondel_dagger"}
| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
| barrow | hold | 2 | steady | yes | 8.4 | 0 | 0 | 9/10 | 0 (0) | 13/18 | 1 | 4/0/0 of 4 | yes/yes | 2 + 11 | 0 |
| barrow | hold | 2 | careful | yes | 11.1 | 2 | 0 | 21/16 | 0 (0) | 31/18 | 1 | 0/4/0 of 4 | yes/yes | 2 + 11 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 9.9 | 5 | 0 | 11/10 | 0 (0) | 37/13 | 1 | 0/2/0 of 3 | no/no | 1 + 5 | 0 |
  [FAIL] BR4 novice, seed 15: comes before the lord (gave_up), falls ["L0R01", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 15: seconds back to where he fell [3, 36, 58, 58, -1]
  [PASS] BR4 novice, seed 15: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 careful: 2 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 7/9 PASS, 2 FAIL
```

**preset_check --ids=last_procession on b7c48b20f**
```
== last_procession (seed 4242, mixed_forest): The Last Procession, 19 rooms, 2 levels, digest 13d833ce43a0
  plan: ["PACK_WITHOUT_LOOP:far"]
  built in 12184 ms, the end seen from 0 places in the first room
  steps: 32 down, 53 wide, risers 4, 64 high over them, disc 98, 133697 stands (294 off the walked floor), 0 out of his reach
  walk: ok
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R07:62<64"]
  view: ok
  play: ok
PRESET CHECK faults=2
```

**preset_check --ids=last_procession on 7cbf20d4d**
```
== last_procession (seed 4242, mixed_forest): The Last Procession, 19 rooms, 2 levels, digest 13d833ce43a0
  plan: ["PACK_WITHOUT_LOOP:far"]
  built in 12706 ms, the end seen from 0 places in the first room
  steps: 32 down, 53 wide, risers 4, 64 high over them, disc 98, 133697 stands (294 off the walked floor), 0 out of his reach
  walk: ok
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R07:62<64"]
  view: ok
  play: ok
PRESET CHECK faults=2
```

## Red
- `test_site_composer` rc 1, 296 s, 0 SCRIPT ERROR, peak 3845 MB, 1 beside at start
    - [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
    - SUMMARY: 53/54 PASS, 1 FAIL
- `preset_check_last_procession` rc 1, 115 s, 0 SCRIPT ERROR, peak 3842 MB, 1 beside at start
    - no FAIL line; last lines:
    -   walk: ok
    -   shortcut: ok
    -   space: ["L1 FIGHT_ROOM_TIGHT:L1R07:62<64"]
    -   view: ok
    -   play: ok
    - PRESET CHECK faults=2
- `preset_check_last_procession_on_7cbf20d4` rc 1, 117 s, 0 SCRIPT ERROR, peak 3842 MB, 2 beside at start
    - no FAIL line; last lines:
    -   walk: ok
    -   shortcut: ok
    -   space: ["L1 FIGHT_ROOM_TIGHT:L1R07:62<64"]
    -   view: ok
    -   play: ok
    - PRESET CHECK faults=2
- `barrow_road_seed15` rc 1, 505 s, 0 SCRIPT ERROR, peak 4376 MB, 1 beside at start
    - [FAIL] BR4 novice, seed 15: comes before the lord (gave_up), falls ["L0R01", "L1R04", "L1R08", "L1R08", "L1R08"]
    - [FAIL] BR4 novice, seed 15: seconds back to where he fell [3, 36, 58, 58, -1]
    - SUMMARY: 7/9 PASS, 2 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_db_bosses_unit | b7c48b20f | pass | 58 | 3.4 | 0 |
| test_last_procession | b7c48b20f | pass | 70 | 3.7 | 0 |
