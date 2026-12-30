# Result 1230_190854_dungeons-king_gt4 (final)
- branch: claude/prod-dungeons-king-k; run on 5d45365d, e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 8 not green; SCRIPT ERROR 14080

**The measure cannot see the king's new number, at any seed: whoever has seeds 14, 18, 19 or 20 may stop.**

- test_barrow_road plays `last_procession` unless told otherwise. `plain_k` 0.75 stands in the barrow king's hall "ship" (bosses.json), and that hall is laid only where the plan has the ship. Asked of both plans on 5d45365d: last_procession has no ship, its king has no event, plain_k none; made_bearers_fire_1 has the ship, the hall is laid, plain_k 0.75.
- Seed 11 shows it: on 5d45365d and e92107fb2a the two rows (steady cleared in 8.4 min, careful gave up after 5 falls) are the same in every field but wall_ms, and his plain blow costs 30, 29 and 33 on both.
- GT11b's pairs on seeds 14 and 18 are the same in the same way (blows taken 55 and 55, 100 and 100, 68 and 68, 93 and 93).
- **GT4 runs the measure where the number is: the same suite with `--id=made_bearers_fire_1`,** skills steady and careful, on both shas, seeds 11, 12, 14 and 18, on this one machine. Say so if you want other seeds, or none.

**In the howe (`--id=made_bearers_fire_1`), where the number applies:** seeds 12, 14, 18 to come.

| seed | skill | sha | ended | min | falls (at the lord) | blows taken | supplies used |
|---|---|---|---|---|---|---|---|
| 11 | steady | e92107fb | cleared | 5.1 | 0 (0) | 18 | 5 |
| 11 | steady | 5d45365d (plain blow 0.75) | cleared | 5.1 | 0 (0) | 18 | 4 |
| 11 | careful | e92107fb | cleared | 6.0 | 0 (0) | 33 | 10 |
| 11 | careful | 5d45365d (plain blow 0.75) | cleared | 6.0 | 0 (0) | 35 | 9 |

- **A fault of the proof bot's, on both shas and still on the preview's branch (373f2e84e9):** delve_bot.gd line 615, `for f in hall.falls`, where `hall` is `bl.event.pieces`. The ship's hall has none, so it is null: about 1,400 SCRIPT ERROR a run. The step is dropped and he fights on, on both shas alike, so the pairs compare; but he answers nothing of the hall (the mast among it).

made_bearers_fire_1, seed 11 on e92107fb (1332 SCRIPT ERROR, all the bot's):
```
BOT_ROW {"armoured":true,"blows_blocked":1,"blows_parried":5,"blows_taken":18,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":2,"dead_ends":0,"deaths":0,"downtime_h":3.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":13.2812,"lost":0.1322,"room":"L0R00","s":7.8,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":6,"kills":6,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":5.1,"minutes_band":[10.0,30.0],"notes":["brought flanged_mace for the dwellers' weakness","refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"own_used":0,"packs":["guard:skeleton","guard:mummy","guard:skeleton","guard:skeleton","guard:restless_ghost","boss:barrow_wight"],"posts":["rest"],"purse_cp":107,"puzzles":3,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":3,"retreats":0,"revisits":5,"rooms":15,"rooms_seen":13,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_steady","size":"hold","skill":"steady","spent":{"fight":55,"look":0,"mend":9,"solve":78,"use":14,"wait":28,"walk":123},"supplies_found":10,"supplies_used":5,"swing_hits":36,"swings":36,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":97205,"weapon":"flanged_mace"}
BOT_ROW {"armoured":true,"blows_blocked":2,"blows_parried":8,"blows_taken":33,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":1,"dead_ends":0,"deaths":0,"downtime_h":6.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":2.543,"lost":0.1268,"room":"L0R00","s":6.55,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":6,"kills":9,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":3,"minutes":6.0,"minutes_band":[10.0,30.0],"notes":["refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"own_used":0,"packs":["guard:skeleton","guard:mummy","guard:skeleton","guard:skeleton","guard:restless_ghost","boss:barrow_wight"],"posts":["rest","rest"],"purse_cp":118,"puzzles":3,"puzzles_far":0,"puzzles_forced":3,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":12,"rooms":15,"rooms_seen":14,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_careful","size":"hold","skill":"careful","spent":{"fight":83,"look":0,"mend":17,"solve":70,"use":16,"wait":16,"walk":157},"supplies_found":10,"supplies_used":10,"swing_hits":85,"swings":85,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":85428,"weapon":"rondel_dagger"}
```

made_bearers_fire_1, seed 11 on 5d45365d (1429 SCRIPT ERROR, all the bot's):
```
BOT_ROW {"armoured":true,"blows_blocked":1,"blows_parried":5,"blows_taken":18,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":2,"dead_ends":0,"deaths":0,"downtime_h":3.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":13.2812,"lost":0.1322,"room":"L0R00","s":7.8,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":6,"kills":6,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":5.1,"minutes_band":[10.0,30.0],"notes":["brought flanged_mace for the dwellers' weakness","refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"own_used":0,"packs":["guard:skeleton","guard:mummy","guard:skeleton","guard:skeleton","guard:restless_ghost","boss:barrow_wight"],"posts":["rest"],"purse_cp":107,"puzzles":3,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":3,"retreats":0,"revisits":5,"rooms":15,"rooms_seen":13,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_steady","size":"hold","skill":"steady","spent":{"fight":55,"look":0,"mend":7,"solve":78,"use":14,"wait":28,"walk":123},"supplies_found":10,"supplies_used":4,"swing_hits":36,"swings":36,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":105529,"weapon":"flanged_mace"}
BOT_ROW {"armoured":true,"blows_blocked":3,"blows_parried":8,"blows_taken":35,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":1,"dead_ends":0,"deaths":0,"downtime_h":6.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":2.543,"lost":0.1268,"room":"L0R00","s":6.55,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":6,"kills":9,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":3,"minutes":6.0,"minutes_band":[10.0,30.0],"notes":["refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"own_used":0,"packs":["guard:skeleton","guard:mummy","guard:skeleton","guard:skeleton","guard:restless_ghost","boss:barrow_wight"],"posts":["rest","rest"],"purse_cp":118,"puzzles":3,"puzzles_far":0,"puzzles_forced":3,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":12,"rooms":15,"rooms_seen":14,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_careful","size":"hold","skill":"careful","spent":{"fight":88,"look":0,"mend":16,"solve":70,"use":16,"wait":16,"walk":157},"supplies_found":10,"supplies_used":9,"swing_hits":85,"swings":85,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":74828,"weapon":"rondel_dagger"}
```

last_procession, seed 11 on e92107fb:
```
BOT_ROW {"armoured":true,"blows_blocked":3,"blows_parried":6,"blows_taken":29,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":5,"dead_ends":0,"deaths":0,"downtime_h":6.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":18.6723,"lost":0.1322,"room":"L0R01","s":7.8,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":10,"kills":10,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":8.4,"minutes_band":[10.0,30.0],"notes":["brought flanged_mace for the dwellers' weakness"],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest"],"purse_cp":114,"puzzles":4,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":4,"retreats":0,"revisits":15,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_steady","size":"hold","skill":"steady","spent":{"fight":71,"look":0,"mend":16,"solve":128,"use":16,"wait":44,"walk":229},"supplies_found":10,"supplies_used":9,"swing_hits":48,"swings":48,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":115967,"weapon":"flanged_mace"}
BOT_ROW {"armoured":true,"blows_blocked":2,"blows_parried":18,"blows_taken":85,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":2,"dead_ends":0,"deaths":5,"downtime_h":42.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":165,"back_s":30,"before":{},"blows":["skeleton hit 13 at 12.1","skeleton parried 0 at 13.6","skeleton hit 21 at 38.5","skeleton dodged 0 at 40.0","skeleton hit 13 at 159.1","skeleton hit 21 at 160.6","skeleton hit 13 at 162.3","skeleton hit 13 at 163.8","skeleton downed 6 at 165.3"],"by":["Skeleton:100%"],"kit":{"bandages":10,"healing_draught":4},"level":1,"lord":false,"lord_blows":[],"room":"L1R02","up_hp":0.85,"up_s":210.2703},{"at_s":256,"back_s":36,"before":{},"blows":["skeleton hit 21 at 160.6","skeleton hit 13 at 162.3","skeleton hit 13 at 163.8","skeleton downed 6 at 165.3","skeleton hit 13 at 246.8","skeleton hit 20 at 248.3","skeleton hit 13 at 249.8","skeleton hit 21 at 251.5","skeleton hit 12 at 254.3","skeleton downed 5 at 255.8"],"by":["Skeleton:8%"],"kit":{"bandages":10,"healing_draught":3},"level":1,"lord":false,"lord_blows":[],"room":"L1R04","up_hp":0.85,"up_s":300.7736},{"at_s":618,"back_s":28,"before":{"at_s":574,"hp":100,"kit":{"bandages":5,"healing_draught":2}},"blows":["barrow_wight hit 8 at 598.1","barrow_wight hit 33 at 600.6","barrow_wight parried 0 at 602.2","barrow_wight dodged 0 at 604.4","barrow_wight parried 0 at 607.7","barrow_wight hit 9 at 609.4","barrow_wight hit 14 at 610.9","barrow_wight hit 36 at 614.1","barrow_wight hit 9 at 616.4","barrow_wight downed 21 at 618.2"],"by":["Hrodgar the Ring-Giver:28%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"bot_s":0.75,"breath":100,"busy":false,"counter":true,"dark":false,"how":"block","hp":70,"lord":true,"lost":30,"read":false,"res":"hit","shown_s":0.75,"stroke":"","t":576.3},{"bot_s":0.75,"breath":70,"busy":true,"counter":true,"dark":false,"how":"block","hp":42,"lord":true,"lost":29,"read":false,"res":"hit","shown_s":0.75,"stroke":"","t":578.0},{"bot_s":1.3,"breath":41,"busy":false,"counter":true,"dark":false,"how":"dodge","hp":6,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.3,"stroke":"heavy","t":580.3},{"bot_s":0.75,"breath":50,"busy":false,"counter":false,"dark":false,"how":"block","hp":51,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.75,"stroke":"","t":583.6},{"bot_s":0.7,"breath":28,"busy":false,"counter":true,"dark":false,"how":"block","hp":36,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":585.5},{"bot_s":0.7,"breath":26,"busy":true,"counter":true,"dark":false,"how":"block","hp":22,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":587.0},{"bot_s":0.0,"breath":-1,"busy":false,"counter":false,"dark":false,"how":"","hp":13,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":588.5},{"bot_s":0.0,"breath":-1,"busy":false,"counter":false,"dark":false,"how":"","hp":58,"lord":false,"lost":0,"read":false,"res":"dodged","shown_s":0.95,"stroke":"barrow_wight#1","t":590.6},{"bot_s":0.7,"breath":32,"busy":false,"counter":true,"dark":false,"how":"block","hp":44,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":592.1},{"bot_s":0.7,"breath":26,"busy":true,"counter":true,"dark":false,"how":"block","hp":30,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":593.6},{"bot_s":0.7,"breath":100,"busy":false,"counter":false,"dark":false,"how":"block","hp":42,"lord":false,"lost":8,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":598.1},{"bot_s":0.7,"breath":92,"busy":false,"counter":true,"dark":false,"how":"block","hp":9,"lord":true,"lost":33,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":600.6},{"bot_s":0.7,"breath":100,"busy":false,"counter":false,"dark":false,"how":"block","hp":29,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":602.2},{"bot_s":1.05,"breath":72,"busy":true,"counter":false,"dark":false,"how":"dodge","hp":49,"lord":true,"lost":0,"read":true,"res":"dodged","shown_s":1.05,"stroke":"sweep","t":604.4},{"bot_s":0.7,"breath":35,"busy":false,"counter":false,"dark":false,"how":"block","hp":49,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":607.7},{"bot_s":0.7,"breath":32,"busy":false,"counter":false,"dark":true,"how":"block","hp":40,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":609.4},{"bot_s":0.7,"breath":27,"busy":true,"counter":true,"dark":true,"how":"block","hp":26,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":610.9},{"bot_s":0.7,"breath":90,"busy":false,"counter":true,"dark":true,"how":"block","hp":10,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":614.1},{"bot_s":0.7,"breath":100,"busy":false,"counter":false,"dark":true,"how":"block","hp":21,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":616.4},{"bot_s":1.0,"breath":90,"busy":true,"counter":true,"dark":true,"how":"block","hp":0,"lord":true,"lost":21,"read":false,"res":"downed","shown_s":1.0,"stroke":"heavy","t":618.2}],"room":"L0R06","up_hp":0.85,"up_s":618.1938},{"at_s":675,"back_s":28,"before":{"at_s":646,"hp":100,"kit":{"bandages":0,"healing_draught":2}},"blows":["barrow_wight parried 0 at 653.4","barrow_wight dodged 0 at 655.6","barrow_wight parried 0 at 659.8","barrow_wight hit 23 at 661.7","barrow_wight hit 36 at 663.6","barrow_wight dodged 0 at 667.5","barrow_wight parried 0 at 669.1","barrow_wight hit 36 at 671.6","barrow_wight hit 9 at 673.4","barrow_wight downed 21 at 674.9"],"by":["Hrodgar the Ring-Giver:17%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"bot_s":0.7,"breath":100,"busy":false,"counter":true,"dark":true,"how":"dodge","hp":86,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":648.4},{"bot_s":0.7,"breath":70,"busy":true,"counter":true,"dark":true,"how":"block","hp":50,"lord":true,"lost":36,"read":true,"res":"hit","shown_s":0.7,"stroke":"","t":649.9},{"bot_s":0.7,"breath":60,"busy":true,"counter":true,"dark":true,"how":"dodge","hp":36,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":651.3},{"bot_s":0.9,"breath":37,"busy":true,"counter":false,"dark":true,"how":"block","hp":36,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.9,"stroke":"","t":653.4},{"bot_s":1.0,"breath":22,"busy":true,"counter":false,"dark":true,"how":"block","hp":36,"lord":true,"lost":0,"read":true,"res":"dodged","shown_s":1.0,"stroke":"heavy","t":655.6},{"bot_s":0.7,"breath":33,"busy":false,"counter":false,"dark":true,"how":"block","hp":36,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":659.8},{"bot_s":0.7,"breath":36,"busy":false,"counter":false,"dark":true,"how":"block","hp":12,"lord":true,"lost":23,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":661.7},{"bot_s":1.0,"breath":73,"busy":false,"counter":true,"dark":true,"how":"block","hp":21,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.0,"stroke":"heavy","t":663.6},{"bot_s":0.85,"breath":45,"busy":true,"counter":false,"dark":true,"how":"block","hp":66,"lord":true,"lost":0,"read":false,"res":"dodged","shown_s":0.85,"stroke":"","t":667.5},{"bot_s":0.7,"breath":26,"busy":true,"counter":false,"dark":true,"how":"block","hp":66,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":669.1},{"bot_s":1.0,"breath":26,"busy":true,"counter":true,"dark":true,"how":"block","hp":30,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.0,"stroke":"heavy","t":671.6},{"bot_s":0.7,"breath":32,"busy":false,"counter":false,"dark":true,"how":"block","hp":21,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":673.4},{"bot_s":0.7,"breath":27,"busy":true,"counter":true,"dark":true,"how":"block","hp":0,"lord":true,"lost":21,"read":true,"res":"downed","shown_s":0.7,"stroke":"","t":674.9}],"room":"L0R06","up_hp":0.85,"up_s":674.9393},{"at_s":732,"before":{"at_s":703,"hp":100,"kit":{"bandages":0,"healing_draught":2}},"blows":["barrow_wight hit 23 at 710.2","barrow_wight blocked 3 at 712.1","barrow_wight hit 22 at 715.4","barrow_wight parried 0 at 717.0","barrow_wight parried 0 at 720.1","barrow_wight parried 0 at 723.1","barrow_wight hit 36 at 724.6","barrow_wight hit 24 at 726.2","barrow_wight blocked 3 at 728.1","barrow_wight downed 14 at 731.8"],"by":["Hrodgar the Ring-Giver:18%","Skeleton:50%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"bot_s":0.7,"breath":100,"busy":false,"counter":true,"dark":true,"how":"block","hp":86,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":705.2},{"bot_s":0.7,"breath":70,"busy":true,"counter":true,"dark":true,"how":"block","hp":50,"lord":true,"lost":36,"read":true,"res":"hit","shown_s":0.7,"stroke":"","t":706.7},{"bot_s":0.7,"breath":60,"busy":true,"counter":true,"dark":true,"how":"block","hp":36,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":708.1},{"bot_s":0.9,"breath":37,"busy":true,"counter":false,"dark":true,"how":"dodge","hp":12,"lord":true,"lost":23,"read":false,"res":"hit","shown_s":0.9,"stroke":"","t":710.2},{"bot_s":1.0,"breath":75,"busy":false,"counter":false,"dark":true,"how":"block","hp":54,"lord":true,"lost":3,"read":true,"res":"blocked","shown_s":1.0,"stroke":"heavy","t":712.1},{"bot_s":0.7,"breath":27,"busy":true,"counter":false,"dark":true,"how":"block","hp":32,"lord":true,"lost":22,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":715.4},{"bot_s":0.7,"breath":79,"busy":false,"counter":false,"dark":true,"how":"block","hp":77,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":717.0},{"bot_s":1.0,"breath":44,"busy":true,"counter":false,"dark":true,"how":"block","hp":77,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":1.0,"stroke":"heavy","t":720.1},{"bot_s":0.7,"breath":30,"busy":false,"counter":false,"dark":true,"how":"block","hp":77,"lord":false,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"barrow_wight#2","t":723.1},{"bot_s":0.7,"breath":30,"busy":true,"counter":true,"dark":true,"how":"block","hp":41,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":724.6},{"bot_s":0.7,"breath":26,"busy":true,"counter":false,"dark":true,"how":"block","hp":17,"lord":true,"lost":24,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":726.2},{"bot_s":1.0,"breath":36,"busy":false,"counter":false,"dark":true,"how":"block","hp":14,"lord":true,"lost":3,"read":true,"res":"blocked","shown_s":1.0,"stroke":"heavy","t":728.1},{"bot_s":0.85,"breath":30,"busy":true,"counter":true,"dark":true,"how":"dodge","hp":0,"lord":true,"lost":14,"read":false,"res":"downed","shown_s":0.85,"stroke":"","t":731.8}],"room":"L0R06","up_hp":0.85,"up_s":731.8348}],"first_fight":{"boss":false,"fell":false,"from":10.8602,"lost":0.1278,"room":"L0R01","s":4.7,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":10,"kills":14,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":12.2,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest","rest"],"purse_cp":11,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":41,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_careful","size":"hold","skill":"careful","spent":{"fight":159,"look":0,"mend":31,"solve":98,"use":18,"wait":32,"walk":395},"supplies_found":15,"supplies_used":20,"swing_hits":178,"swings":179,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":325956,"weapon":"rondel_dagger"}
```

last_procession, seed 11 on 5d45365d:
```
BOT_ROW {"armoured":true,"blows_blocked":3,"blows_parried":6,"blows_taken":29,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":5,"dead_ends":0,"deaths":0,"downtime_h":6.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":18.6723,"lost":0.1322,"room":"L0R01","s":7.8,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":10,"kills":10,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":8.4,"minutes_band":[10.0,30.0],"notes":["brought flanged_mace for the dwellers' weakness"],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest"],"purse_cp":114,"puzzles":4,"puzzles_far":0,"puzzles_forced":0,"puzzles_skipped":0,"puzzles_solved":4,"retreats":0,"revisits":15,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_steady","size":"hold","skill":"steady","spent":{"fight":71,"look":0,"mend":16,"solve":128,"use":16,"wait":44,"walk":229},"supplies_found":10,"supplies_used":9,"swing_hits":48,"swings":48,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":129061,"weapon":"flanged_mace"}
BOT_ROW {"armoured":true,"blows_blocked":2,"blows_parried":18,"blows_taken":85,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":2,"dead_ends":0,"deaths":5,"downtime_h":42.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":165,"back_s":30,"before":{},"blows":["skeleton hit 13 at 12.1","skeleton parried 0 at 13.6","skeleton hit 21 at 38.5","skeleton dodged 0 at 40.0","skeleton hit 13 at 159.1","skeleton hit 21 at 160.6","skeleton hit 13 at 162.3","skeleton hit 13 at 163.8","skeleton downed 6 at 165.3"],"by":["Skeleton:100%"],"kit":{"bandages":10,"healing_draught":4},"level":1,"lord":false,"lord_blows":[],"room":"L1R02","up_hp":0.85,"up_s":210.2703},{"at_s":256,"back_s":36,"before":{},"blows":["skeleton hit 21 at 160.6","skeleton hit 13 at 162.3","skeleton hit 13 at 163.8","skeleton downed 6 at 165.3","skeleton hit 13 at 246.8","skeleton hit 20 at 248.3","skeleton hit 13 at 249.8","skeleton hit 21 at 251.5","skeleton hit 12 at 254.3","skeleton downed 5 at 255.8"],"by":["Skeleton:8%"],"kit":{"bandages":10,"healing_draught":3},"level":1,"lord":false,"lord_blows":[],"room":"L1R04","up_hp":0.85,"up_s":300.7736},{"at_s":618,"back_s":28,"before":{"at_s":574,"hp":100,"kit":{"bandages":5,"healing_draught":2}},"blows":["barrow_wight hit 8 at 598.1","barrow_wight hit 33 at 600.6","barrow_wight parried 0 at 602.2","barrow_wight dodged 0 at 604.4","barrow_wight parried 0 at 607.7","barrow_wight hit 9 at 609.4","barrow_wight hit 14 at 610.9","barrow_wight hit 36 at 614.1","barrow_wight hit 9 at 616.4","barrow_wight downed 21 at 618.2"],"by":["Hrodgar the Ring-Giver:28%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"bot_s":0.75,"breath":100,"busy":false,"counter":true,"dark":false,"how":"block","hp":70,"lord":true,"lost":30,"read":false,"res":"hit","shown_s":0.75,"stroke":"","t":576.3},{"bot_s":0.75,"breath":70,"busy":true,"counter":true,"dark":false,"how":"block","hp":42,"lord":true,"lost":29,"read":false,"res":"hit","shown_s":0.75,"stroke":"","t":578.0},{"bot_s":1.3,"breath":41,"busy":false,"counter":true,"dark":false,"how":"dodge","hp":6,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.3,"stroke":"heavy","t":580.3},{"bot_s":0.75,"breath":50,"busy":false,"counter":false,"dark":false,"how":"block","hp":51,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.75,"stroke":"","t":583.6},{"bot_s":0.7,"breath":28,"busy":false,"counter":true,"dark":false,"how":"block","hp":36,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":585.5},{"bot_s":0.7,"breath":26,"busy":true,"counter":true,"dark":false,"how":"block","hp":22,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":587.0},{"bot_s":0.0,"breath":-1,"busy":false,"counter":false,"dark":false,"how":"","hp":13,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":588.5},{"bot_s":0.0,"breath":-1,"busy":false,"counter":false,"dark":false,"how":"","hp":58,"lord":false,"lost":0,"read":false,"res":"dodged","shown_s":0.95,"stroke":"barrow_wight#1","t":590.6},{"bot_s":0.7,"breath":32,"busy":false,"counter":true,"dark":false,"how":"block","hp":44,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":592.1},{"bot_s":0.7,"breath":26,"busy":true,"counter":true,"dark":false,"how":"block","hp":30,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":593.6},{"bot_s":0.7,"breath":100,"busy":false,"counter":false,"dark":false,"how":"block","hp":42,"lord":false,"lost":8,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":598.1},{"bot_s":0.7,"breath":92,"busy":false,"counter":true,"dark":false,"how":"block","hp":9,"lord":true,"lost":33,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":600.6},{"bot_s":0.7,"breath":100,"busy":false,"counter":false,"dark":false,"how":"block","hp":29,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":602.2},{"bot_s":1.05,"breath":72,"busy":true,"counter":false,"dark":false,"how":"dodge","hp":49,"lord":true,"lost":0,"read":true,"res":"dodged","shown_s":1.05,"stroke":"sweep","t":604.4},{"bot_s":0.7,"breath":35,"busy":false,"counter":false,"dark":false,"how":"block","hp":49,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":607.7},{"bot_s":0.7,"breath":32,"busy":false,"counter":false,"dark":true,"how":"block","hp":40,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":609.4},{"bot_s":0.7,"breath":27,"busy":true,"counter":true,"dark":true,"how":"block","hp":26,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":610.9},{"bot_s":0.7,"breath":90,"busy":false,"counter":true,"dark":true,"how":"block","hp":10,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":614.1},{"bot_s":0.7,"breath":100,"busy":false,"counter":false,"dark":true,"how":"block","hp":21,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":616.4},{"bot_s":1.0,"breath":90,"busy":true,"counter":true,"dark":true,"how":"block","hp":0,"lord":true,"lost":21,"read":false,"res":"downed","shown_s":1.0,"stroke":"heavy","t":618.2}],"room":"L0R06","up_hp":0.85,"up_s":618.1938},{"at_s":675,"back_s":28,"before":{"at_s":646,"hp":100,"kit":{"bandages":0,"healing_draught":2}},"blows":["barrow_wight parried 0 at 653.4","barrow_wight dodged 0 at 655.6","barrow_wight parried 0 at 659.8","barrow_wight hit 23 at 661.7","barrow_wight hit 36 at 663.6","barrow_wight dodged 0 at 667.5","barrow_wight parried 0 at 669.1","barrow_wight hit 36 at 671.6","barrow_wight hit 9 at 673.4","barrow_wight downed 21 at 674.9"],"by":["Hrodgar the Ring-Giver:17%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"bot_s":0.7,"breath":100,"busy":false,"counter":true,"dark":true,"how":"dodge","hp":86,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":648.4},{"bot_s":0.7,"breath":70,"busy":true,"counter":true,"dark":true,"how":"block","hp":50,"lord":true,"lost":36,"read":true,"res":"hit","shown_s":0.7,"stroke":"","t":649.9},{"bot_s":0.7,"breath":60,"busy":true,"counter":true,"dark":true,"how":"dodge","hp":36,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":651.3},{"bot_s":0.9,"breath":37,"busy":true,"counter":false,"dark":true,"how":"block","hp":36,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.9,"stroke":"","t":653.4},{"bot_s":1.0,"breath":22,"busy":true,"counter":false,"dark":true,"how":"block","hp":36,"lord":true,"lost":0,"read":true,"res":"dodged","shown_s":1.0,"stroke":"heavy","t":655.6},{"bot_s":0.7,"breath":33,"busy":false,"counter":false,"dark":true,"how":"block","hp":36,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":659.8},{"bot_s":0.7,"breath":36,"busy":false,"counter":false,"dark":true,"how":"block","hp":12,"lord":true,"lost":23,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":661.7},{"bot_s":1.0,"breath":73,"busy":false,"counter":true,"dark":true,"how":"block","hp":21,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.0,"stroke":"heavy","t":663.6},{"bot_s":0.85,"breath":45,"busy":true,"counter":false,"dark":true,"how":"block","hp":66,"lord":true,"lost":0,"read":false,"res":"dodged","shown_s":0.85,"stroke":"","t":667.5},{"bot_s":0.7,"breath":26,"busy":true,"counter":false,"dark":true,"how":"block","hp":66,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":669.1},{"bot_s":1.0,"breath":26,"busy":true,"counter":true,"dark":true,"how":"block","hp":30,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":1.0,"stroke":"heavy","t":671.6},{"bot_s":0.7,"breath":32,"busy":false,"counter":false,"dark":true,"how":"block","hp":21,"lord":false,"lost":9,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#2","t":673.4},{"bot_s":0.7,"breath":27,"busy":true,"counter":true,"dark":true,"how":"block","hp":0,"lord":true,"lost":21,"read":true,"res":"downed","shown_s":0.7,"stroke":"","t":674.9}],"room":"L0R06","up_hp":0.85,"up_s":674.9393},{"at_s":732,"before":{"at_s":703,"hp":100,"kit":{"bandages":0,"healing_draught":2}},"blows":["barrow_wight hit 23 at 710.2","barrow_wight blocked 3 at 712.1","barrow_wight hit 22 at 715.4","barrow_wight parried 0 at 717.0","barrow_wight parried 0 at 720.1","barrow_wight parried 0 at 723.1","barrow_wight hit 36 at 724.6","barrow_wight hit 24 at 726.2","barrow_wight blocked 3 at 728.1","barrow_wight downed 14 at 731.8"],"by":["Hrodgar the Ring-Giver:18%","Skeleton:50%","Skeleton:100%"],"kit":{"bandages":0,"healing_draught":0},"level":0,"lord":true,"lord_blows":[{"bot_s":0.7,"breath":100,"busy":false,"counter":true,"dark":true,"how":"block","hp":86,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":705.2},{"bot_s":0.7,"breath":70,"busy":true,"counter":true,"dark":true,"how":"block","hp":50,"lord":true,"lost":36,"read":true,"res":"hit","shown_s":0.7,"stroke":"","t":706.7},{"bot_s":0.7,"breath":60,"busy":true,"counter":true,"dark":true,"how":"block","hp":36,"lord":false,"lost":14,"read":false,"res":"hit","shown_s":0.7,"stroke":"barrow_wight#1","t":708.1},{"bot_s":0.9,"breath":37,"busy":true,"counter":false,"dark":true,"how":"dodge","hp":12,"lord":true,"lost":23,"read":false,"res":"hit","shown_s":0.9,"stroke":"","t":710.2},{"bot_s":1.0,"breath":75,"busy":false,"counter":false,"dark":true,"how":"block","hp":54,"lord":true,"lost":3,"read":true,"res":"blocked","shown_s":1.0,"stroke":"heavy","t":712.1},{"bot_s":0.7,"breath":27,"busy":true,"counter":false,"dark":true,"how":"block","hp":32,"lord":true,"lost":22,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":715.4},{"bot_s":0.7,"breath":79,"busy":false,"counter":false,"dark":true,"how":"block","hp":77,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"","t":717.0},{"bot_s":1.0,"breath":44,"busy":true,"counter":false,"dark":true,"how":"block","hp":77,"lord":true,"lost":0,"read":true,"res":"parried","shown_s":1.0,"stroke":"heavy","t":720.1},{"bot_s":0.7,"breath":30,"busy":false,"counter":false,"dark":true,"how":"block","hp":77,"lord":false,"lost":0,"read":true,"res":"parried","shown_s":0.7,"stroke":"barrow_wight#2","t":723.1},{"bot_s":0.7,"breath":30,"busy":true,"counter":true,"dark":true,"how":"block","hp":41,"lord":true,"lost":36,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":724.6},{"bot_s":0.7,"breath":26,"busy":true,"counter":false,"dark":true,"how":"block","hp":17,"lord":true,"lost":24,"read":false,"res":"hit","shown_s":0.7,"stroke":"","t":726.2},{"bot_s":1.0,"breath":36,"busy":false,"counter":false,"dark":true,"how":"block","hp":14,"lord":true,"lost":3,"read":true,"res":"blocked","shown_s":1.0,"stroke":"heavy","t":728.1},{"bot_s":0.85,"breath":30,"busy":true,"counter":true,"dark":true,"how":"dodge","hp":0,"lord":true,"lost":14,"read":false,"res":"downed","shown_s":0.85,"stroke":"","t":731.8}],"room":"L0R06","up_hp":0.85,"up_s":731.8348}],"first_fight":{"boss":false,"fell":false,"from":10.8602,"lost":0.1278,"room":"L0R01","s":4.7,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":10,"kills":14,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":12.2,"minutes_band":[10.0,30.0],"notes":[],"own_used":0,"packs":["guard:skeleton","guard:restless_ghost","boss:barrow_wight","guard:skeleton","guard:skeleton","guard:barrow_wight","guard:mummy","guard:skeleton"],"posts":["rest","rest","rest","rest"],"purse_cp":11,"puzzles":4,"puzzles_far":0,"puzzles_forced":4,"puzzles_skipped":0,"puzzles_solved":0,"retreats":0,"revisits":41,"rooms":19,"rooms_seen":18,"secrets_found":0,"seed":11,"setting":"wayfarer","site_id":"bot_barrow_hold_t2_s11_careful","size":"hold","skill":"careful","spent":{"fight":159,"look":0,"mend":31,"solve":98,"use":18,"wait":32,"walk":395},"supplies_found":15,"supplies_used":20,"swing_hits":178,"swings":179,"tier":2,"traps_disarmed":0,"traps_sprung":0,"unexplained_hp":0.0,"untold_deaths":0,"untold_hits":0,"wall_ms":292831,"weapon":"rondel_dagger"}
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 11 on 5d45365d | --seeds=11 --skills=steady,careful | RED (exit 1) | 485 | 4.0 | 0 | - | 5d45365d |
| test_barrow_road seed 11 on e92107fb | --seeds=11 --skills=steady,careful | RED (exit 1) | 498 | 4.1 | 0 | - | e92107fb |
| the howe, seed 11 on 5d45365d | --id=made_bearers_fire_1 --seeds=11 --skills=steady,careful | exit 0, but 1429 SCRIPT ERROR | 255 | 4.1 | 1429 | - | 5d45365d |
| the howe, seed 11 on e92107fb | --id=made_bearers_fire_1 --seeds=11 --skills=steady,careful | exit 0, but 1332 SCRIPT ERROR | 258 | 4.1 | 1332 | - | e92107fb |
| the howe, seed 12 on 5d45365d | --id=made_bearers_fire_1 --seeds=12 --skills=steady,careful | RED (exit 1) | 449 | 4.1 | 3485 | - | 5d45365d |
| the howe, seed 12 on e92107fb | --id=made_bearers_fire_1 --seeds=12 --skills=steady,careful | RED (exit 1) | 456 | 4.2 | 2636 | - | e92107fb |
| the howe, seed 14 on 5d45365d | --id=made_bearers_fire_1 --seeds=14 --skills=steady,careful | RED (exit 1) | 436 | 4.2 | 2773 | - | 5d45365d |
| the howe, seed 14 on e92107fb | --id=made_bearers_fire_1 --seeds=14 --skills=steady,careful | RED (exit 1) | 436 | 4.1 | 2425 | - | e92107fb |
| the howe, seed 18 on 5d45365d | --id=made_bearers_fire_1 --seeds=18 --skills=steady,careful | PASS | 233 | 4.2 | 0 | - | 5d45365d |
| the howe, seed 18 on e92107fb | --id=made_bearers_fire_1 --seeds=18 --skills=steady,careful | PASS | 239 | 4.2 | 0 | - | e92107fb |

test_barrow_road seed 11 on 5d45365d, the failing lines:
```
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 5/6 PASS, 1 FAIL
```

test_barrow_road seed 11 on e92107fb, the failing lines:
```
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 5/6 PASS, 1 FAIL
```

the howe, seed 11 on 5d45365d, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
```

the howe, seed 11 on e92107fb, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
```

the howe, seed 12 on 5d45365d, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
```

the howe, seed 12 on e92107fb, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
```

the howe, seed 14 on 5d45365d, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
```

the howe, seed 14 on e92107fb, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'falls' on a base object of type 'Nil'.
```
