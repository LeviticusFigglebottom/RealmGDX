# Result 1230_111443_dungeons_gt11b (whole, 11:34 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 38f7885541; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:24 UTC: point 1, seed 13. Nothing else.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_barrow_road~seed13 | 38f7885541 | RED | 608 | 4.3 | 0 | 0 | 2 |

### test_barrow_road~seed13, run 1: RED (exit 1)
```
[FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R07", "L1R08", "L1R08"]
[FAIL] BR4 novice, seed 13: seconds back to where he fell [36, 36, 76, 58, -1]
[FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 6/9 PASS, 3 FAIL
--- last lines
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 6/9 PASS, 3 FAIL
```

### test_barrow_road~seed13, run 1: the lines asked for (17)
```
BOT_ROW {"armoured":true,"blows_blocked":30,"blows_parried":17,"blows_taken":110,"boss_reached":true,"boss_slain":true,"cleared":true,"clues_read":5,"dead_ends":0,"deaths":0,"downtime_h":8.0,"empty_in_a_row":1,"ended":"cleared","faction":"restless_dead","first_fight":{"boss":false,"fell":false,"from":18.4144,"lost":0.1248,"room":"L0R01","s":12.05,"share":1.0,"who":["Skeleton"]},"has_boss":true,"kill_loot":11,"kills":18,"kind":"barrow","levels":2,"longest_dead_end":0,"loot_found":2,"minutes":10.2,"minutes_band":[10.0,30.0],"notes":["refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"],"o
BOT_ROW {"armoured":true,"blows_blocked":13,"blows_parried":1,"blows_taken":71,"boss_reached":true,"boss_slain":false,"cleared":false,"clues_read":0,"dead_ends":0,"deaths":5,"downtime_h":33.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":295,"back_s":58,"blows":["skeleton hit 13 at 280.6","skeleton hit 13 at 282.1","mummy hit 13 at 283.5","skeleton hit 13 at 284.7","skeleton hit 13 at 286.2","mummy blocked 3 at 287.6","mummy hit 13 at 289.2","mummy hit 20 at 290.9","mummy hit 21 at 292.5","mummy downed 20 at 295.3"],"by":["Mummy:10%"],"kit":{"bandages":0,"heal
BOT_ROW {"armoured":true,"blows_blocked":9,"blows_parried":2,"blows_taken":49,"boss_reached":false,"boss_slain":false,"cleared":false,"clues_read":0,"dead_ends":0,"deaths":5,"downtime_h":30.0,"empty_in_a_row":1,"ended":"gave_up","faction":"restless_dead","falls":[{"at_s":112,"back_s":36,"blows":["skeleton blocked 3 at 12.0","skeleton hit 21 at 13.5","skeleton hit 21 at 15.0","skeleton blocked 3 at 16.5","skeleton hit 14 at 39.8","skeleton blocked 3 at 41.3","skeleton hit 13 at 108.9","skeleton hit 20 at 110.4","skeleton downed 2 at 111.9"],"by":["Skeleton:54%"],"kit":{"bandages":10,"healing_dr
| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
| barrow | hold | 2 | steady | yes | 10.2 | 0 | 1 | 18/10 | 0 (0) | 12/18 | 1 | 4/0/0 of 4 | yes/yes | 2 + 11 | 0 |
| barrow | hold | 2 | careful | no (gave_up) | 11.5 | 5 | 0 | 15/10 | 0 (0) | 51/18 | 1 | 0/4/0 of 4 | yes/no | 2 + 7 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 10.6 | 5 | 0 | 10/10 | 0 (0) | 45/13 | 1 | 0/2/0 of 2 | no/no | 0 + 7 | 0 |
  [FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R07", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 13: seconds back to where he fell [36, 36, 76, 58, -1]
  [PASS] BR4 novice, seed 13: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 6/9 PASS, 3 FAIL
```
