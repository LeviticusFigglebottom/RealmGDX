# RES 1230_111443_dungeons_gt7
- **FINAL**, GT7, 2026-12-30 15:36 UTC. claude/prod-dungeons-r29 38f788554. **Taken by GT7, 11:15 UTC: test_site_composer, test_last_procession, test_last_procession_live, test_db_posts, test_db_posts_e2e, test_db_kinds_e2e; point 1 seeds 14, 15, 16; point 2 both preset_check runs.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 5 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_site_composer`: **45 of 54, 9 red; it was 16 red on 1b989dd74** (RES_1230_002523). Six kinds of red, each place at both sizes where it has two:
  - **made_pumps 1 and 2, play: the player bot never gets out of the first room** (18 of 19 rooms never reached, though walk, space and view are green; levels entered 1 of 2, lock0 to lock2 never opened, no puzzle met, the boss never reached). On 1b989dd74 "play" was not among the pumps' reds, so this is new.
  - made_bearers_fire 1 and 2: L1 HEADROOM_LOW 26<32 at (535, 27, 88); the shaft is not seen from "promise"; size 2 also ROOM_OUT_OF_BOUNDS:L1R01.
  - made_undermining 1 and 2: L1 WAY_LOW:L1E04 37<40 at (214, 56, 120); size 2 also FIGHT_ROOM_TIGHT:L0R07 62<64.
  - Every STAIR, OVERLAP, UNREACHABLE and CO3 red of 1b989dd74 is gone.
- **Point 2.** `preset_check` over all: **faults=0**. The six old presets (borrowed_supper, widows_light, house_that_counts, last_shift, tower_downward, drowned_choir) are ok in every row, **"shortcut" included: no old place shows SHORTCUT_BLOCKED.** Lines other than "ok" are only the measures (built in, steps, stands; "0 out of his reach" four times).
- `preset_check --ids=made_bearers_fire_1`: **faults=2**, the same two as in the composer: `walk: L1 HEADROOM_LOW:26<32@(535, 27, 88)` and `view: NO_SIGHT: shaft is not seen from promise`. shortcut, space and play are ok.
- Green: test_last_procession, test_last_procession_live, test_db_posts, test_db_posts_e2e, test_db_kinds_e2e.
- **Point 1, seeds 14, 15 and 16 in short** (the rows as asked are below):

  | seed | steady | careful | novice |
  |---|---|---|---|
  | 14 | cleared, 3 falls | gave up after 5, reached the lord | gave up after 5, before the lord |
  | 15 | **stuck**, 0 falls, lord slain | gave up after 5, reached the lord | gave up after 5, before the lord |
  | 16 | **stuck**, 0 falls, lord slain | gave up after 5, reached the lord | gave up after 5, before the lord |

  - Steady falls 3 times in 3 journeys, all in the lord's hall on seed 14. The bar of 0.34 is over all six seeds: these three alone have used up more than the two falls it leaves.
  - **Both "stuck" ends are alike**: the lord is slain and all three locks are open, but one skeleton stands guard in L1R01 and the secret L1R10 is unseen. The bot goes back there and finds no more to do.
  - Careful and novice clear nothing. The 33 falls lie at: the lord's hall L0R06 12, L1R08 11, L1R04 3, L1R07 3, four other rooms one each. L1R08 (skeletons and a mummy) is the wall for the novice.

**Point 1, seed 14**
```
BOT_ROW {"skill": "steady", "seed": 14, "ended": "cleared", "deaths": 3, "boss_reached": true, "boss_slain": true}
  falls [{"at_s": 568, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:25%", "Skeleton:4%"], "lord": true, "level": 0}, {"at_s": 606, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:2%"], "lord": true, "level": 0}, {"at_s": 638, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:12%", "Skeleton:100%"], "lord": true, "level": 0}]
BOT_ROW {"skill": "careful", "seed": 14, "ended": "gave_up", "deaths": 5, "boss_reached": true, "boss_slain": false}
  falls [{"at_s": 249, "room": "L1R09", "by": ["Mummy:85%", "Skeleton:41%"], "lord": false, "level": 1}, {"at_s": 536, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:100%", "Skeleton:8%"], "lord": true, "level": 0}, {"at_s": 564, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:59%"], "lord": true, "level": 0}, {"at_s": 602, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:32%", "Skeleton:86%"], "lord": true, "level": 0}, {"at_s": 638, "room": "L0R06", "by": ["Skeleton:87%"], "lord": true, "level": 0}]
BOT_ROW {"skill": "novice", "seed": 14, "ended": "gave_up", "deaths": 5, "boss_reached": false, "boss_slain": false}
  falls [{"at_s": 150, "room": "L1R07", "by": ["Skeleton:27%"], "lord": false, "level": 1}, {"at_s": 264, "room": "L1R08", "by": ["Skeleton:8%", "Skeleton:100%"], "lord": false, "level": 1}, {"at_s": 381, "room": "L1R08", "by": ["Skeleton:86%"], "lord": false, "level": 1}, {"at_s": 495, "room": "L1R08", "by": ["Mummy:100%"], "lord": false, "level": 1}, {"at_s": 611, "room": "L1R08", "by": ["Mummy:65%", "Skeleton:74%"], "lord": false, "level": 1}]
BOT_TABLE
| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | hold | 2 | steady | yes | 11.2 | 3 | 0 | 15/10 | 0 (0) | 26/18 | 1 | 4/0/0 of 4 | yes/yes | 2 + 11 | 0 |
| barrow | hold | 2 | careful | no (gave_up) | 10.6 | 5 | 0 | 15/10 | 0 (0) | 35/18 | 1 | 0/4/0 of 4 | yes/no | 2 + 8 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 10.9 | 5 | 0 | 14/10 | 0 (0) | 46/11 | 1 | 0/2/0 of 2 | no/no | 0 + 7 | 0 |
[FAIL] BR4 novice, seed 14: comes before the lord (gave_up), falls ["L1R07", "L1R08", "L1R08", "L1R08", "L1R08"]
[FAIL] BR4 novice, seed 14: seconds back to where he fell [50, 58, 58, 58, -1]
[PASS] BR4 novice, seed 14: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
[PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
[FAIL] BR2 careful: 5 falls in 1 journeys
[PASS] BR3 careful: 0 falls to a blow nobody told of
[PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
[FAIL] BR2 steady: 3 falls in 1 journeys
[PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```

**Point 1, seed 15**
```
BOT_ROW {"skill": "steady", "seed": 15, "ended": "stuck", "deaths": 0, "boss_reached": true, "boss_slain": true}
BOT_ROW {"skill": "careful", "seed": 15, "ended": "gave_up", "deaths": 5, "boss_reached": true, "boss_slain": false}
  falls [{"at_s": 223, "room": "L1R08", "by": ["Skeleton:50%"], "lord": false, "level": 1}, {"at_s": 520, "room": "L0R06", "by": ["Eadwulf the Barrow-King:96%"], "lord": true, "level": 0}, {"at_s": 537, "room": "L0R06", "by": ["Eadwulf the Barrow-King:74%"], "lord": true, "level": 0}, {"at_s": 558, "room": "L0R06", "by": ["Eadwulf the Barrow-King:62%"], "lord": true, "level": 0}, {"at_s": 579, "room": "L0R06", "by": ["Eadwulf the Barrow-King:42%"], "lord": true, "level": 0}]
BOT_ROW {"skill": "novice", "seed": 15, "ended": "gave_up", "deaths": 5, "boss_reached": false, "boss_slain": false}
  falls [{"at_s": 54, "room": "L0R01", "by": ["Skeleton:4%"], "lord": false, "level": 0}, {"at_s": 182, "room": "L1R04", "by": ["Skeleton:21%"], "lord": false, "level": 1}, {"at_s": 314, "room": "L1R03", "by": ["Skeleton:4%"], "lord": false, "level": 1}, {"at_s": 424, "room": "L1R07", "by": ["Skeleton:54%"], "lord": false, "level": 1}, {"at_s": 538, "room": "L1R08", "by": ["Mummy:65%", "Skeleton:100%"], "lord": false, "level": 1}]
BOT_TABLE
| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | hold | 2 | steady | no (stuck) | 9.1 | 0 | 0 | 8/10 | 0 (0) | 19/18 | 1 | 4/0/0 of 4 | yes/yes | 3 + 11 | 0 |
| barrow | hold | 2 | careful | no (gave_up) | 9.7 | 5 | 0 | 15/10 | 0 (0) | 34/18 | 1 | 0/4/0 of 4 | yes/no | 2 + 8 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 9.7 | 5 | 0 | 11/10 | 0 (0) | 36/13 | 1 | 0/2/0 of 3 | no/no | 1 + 6 | 0 |
[FAIL] BR4 novice, seed 15: comes before the lord (gave_up), falls ["L0R01", "L1R04", "L1R03", "L1R07", "L1R08"]
[FAIL] BR4 novice, seed 15: seconds back to where he fell [3, 36, -1, 50, -1]
[PASS] BR4 novice, seed 15: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
[PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
[FAIL] BR2 careful: 5 falls in 1 journeys
[PASS] BR3 careful: 0 falls to a blow nobody told of
[PASS] BR1 steady: 1 of 1 came before the lord (["stuck"])
[PASS] BR2 steady: 0 falls in 1 journeys
[PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 6/9 PASS, 3 FAIL
```

**Point 1, seed 16**
```
BOT_ROW {"skill": "steady", "seed": 16, "ended": "stuck", "deaths": 0, "boss_reached": true, "boss_slain": true}
BOT_ROW {"skill": "careful", "seed": 16, "ended": "gave_up", "deaths": 5, "boss_reached": true, "boss_slain": false}
  falls [{"at_s": 246, "room": "L1R08", "by": ["Skeleton:37%"], "lord": false, "level": 1}, {"at_s": 359, "room": "L1R08", "by": ["Skeleton:21%"], "lord": false, "level": 1}, {"at_s": 473, "room": "L1R08", "by": ["Skeleton:21%"], "lord": false, "level": 1}, {"at_s": 586, "room": "L1R08", "by": ["Skeleton:34%"], "lord": false, "level": 1}, {"at_s": 897, "room": "L0R06", "by": ["Hrodgar the Ring-Giver:90%"], "lord": true, "level": 0}]
BOT_ROW {"skill": "novice", "seed": 16, "ended": "gave_up", "deaths": 5, "boss_reached": false, "boss_slain": false}
  falls [{"at_s": 151, "room": "L1R04", "by": ["Skeleton:54%"], "lord": false, "level": 1}, {"at_s": 243, "room": "L1R04", "by": ["Skeleton:27%"], "lord": false, "level": 1}, {"at_s": 364, "room": "L1R02", "by": ["Skeleton:4%", "Skeleton:50%"], "lord": false, "level": 1}, {"at_s": 499, "room": "L1R07", "by": ["Skeleton:74%"], "lord": false, "level": 1}, {"at_s": 615, "room": "L1R08", "by": ["Mummy:90%", "Skeleton:100%"], "lord": false, "level": 1}]
BOT_TABLE
| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | hold | 2 | steady | no (stuck) | 9.0 | 0 | 0 | 7/10 | 0 (0) | 19/18 | 1 | 4/0/0 of 4 | yes/yes | 3 + 11 | 0 |
| barrow | hold | 2 | careful | no (gave_up) | 14.9 | 5 | 0 | 15/10 | 0 (0) | 59/18 | 1 | 0/4/0 of 4 | yes/no | 2 + 12 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 11.0 | 5 | 0 | 8/10 | 0 (0) | 45/13 | 1 | 0/2/0 of 2 | no/no | 1 + 6 | 0 |
[FAIL] BR4 novice, seed 16: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R02", "L1R07", "L1R08"]
[FAIL] BR4 novice, seed 16: seconds back to where he fell [36, 36, 55, 50, -1]
[PASS] BR4 novice, seed 16: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
[PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
[FAIL] BR2 careful: 5 falls in 1 journeys
[PASS] BR3 careful: 0 falls to a blow nobody told of
[PASS] BR1 steady: 1 of 1 came before the lord (["stuck"])
[PASS] BR2 steady: 0 falls in 1 journeys
[PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 6/9 PASS, 3 FAIL
```

**Seed 15, steady: stuck; the last 30 bot and task lines before its row**
```
   task point reward:1 path=18
  bot steady a=18 t=197s lv=1 room=L1R09 seen=12 hp=76 deaths=0 ms=76737 { "mount": 24315, "refresh": 10288, "flood": 3689, "tick": 1474, "ticks": 1318 }
   task s puzzle:pz2 path=23
  bot steady a=19 t=222s lv=1 room=L1R09 seen=12 hp=76 deaths=0 ms=77684 { "mount": 24315, "refresh": 10288, "flood": 4452, "tick": 1483, "ticks": 1413 }
  bot steady a=20 t=235s lv=1 room=L1R11 seen=13 hp=76 deaths=0 ms=80966 { "mount": 24315, "refresh": 13124, "flood": 4861, "tick": 1484, "ticks": 1460 }
  bot steady a=21 t=276s lv=1 room=L1R05 seen=14 hp=76 deaths=0 ms=81523 { "mount": 24315, "refresh": 13124, "flood": 5318, "tick": 1490, "ticks": 1603 }
   task point reward:2 path=5
  bot steady a=22 t=278s lv=1 room=L1R05 seen=14 hp=76 deaths=0 ms=81683 { "mount": 24315, "refresh": 13124, "flood": 5461, "tick": 1490, "ticks": 1613 }
   task s lore:lore:robber path=13
  bot steady a=23 t=286s lv=1 room=L1R05 seen=14 hp=76 deaths=0 ms=81850 { "mount": 24315, "refresh": 13124, "flood": 5601, "tick": 1491, "ticks": 1643 }
   task s clue:clue:sec0:plan path=15
  bot steady a=24 t=293s lv=1 room=L1R05 seen=14 hp=76 deaths=0 ms=82037 { "mount": 24315, "refresh": 13124, "flood": 5755, "tick": 1495, "ticks": 1673 }
  bot steady a=25 t=303s lv=1 room=L1R03 seen=15 hp=76 deaths=0 ms=82534 { "mount": 24315, "refresh": 13124, "flood": 6217, "tick": 1496, "ticks": 1705 }
   task s clue:clue:cache:1:L1R03:scrapes path=19
  bot steady a=26 t=311s lv=1 room=L1R03 seen=15 hp=76 deaths=0 ms=82715 { "mount": 24315, "refresh": 13124, "flood": 6370, "tick": 1498, "ticks": 1736 }
  bot steady a=27 t=363s lv=0 room=L0R04 seen=16 hp=76 deaths=0 ms=99474 { "mount": 37902, "refresh": 15536, "flood": 6985, "tick": 1504, "ticks": 1925 }
   task point oneway:L0E07 path=66
  bot steady a=28 t=372s lv=0 room=L0R05 seen=17 hp=76 deaths=0 ms=99524 { "mount": 37902, "refresh": 15536, "flood": 7004, "tick": 1505, "ticks": 1956 }
   task point key:lock1 path=11
  bot steady a=29 t=375s lv=0 room=L0R05 seen=17 hp=76 deaths=0 ms=102199 { "mount": 37902, "refresh": 18128, "flood": 7073, "tick": 1507, "ticks": 1969 }
   task s puzzle:pz3 path=14
  bot steady a=30 t=413s lv=0 room=L0R05 seen=17 hp=76 deaths=0 ms=102978 { "mount": 37902, "refresh": 18128, "flood": 7633, "tick": 1519, "ticks": 2115 }
   task point key:lock1 path=15
  bot steady a=31 t=417s lv=0 room=L0R05 seen=17 hp=76 deaths=0 ms=106361 { "mount": 37902, "refresh": 21319, "flood": 7799, "tick": 1524, "ticks": 2129 }
   task foe site_0/L0R05/restless_ghost#0 path=27
  bot steady a=32 t=436s lv=0 room=L0R05 seen=17 hp=73 deaths=0 ms=107531 { "mount": 37902, "refresh": 21319, "flood": 7969, "tick": 2334, "ticks": 2335 }
  bot steady a=33 t=495s lv=0 room=L0R06 seen=18 hp=83 deaths=0 ms=112964 { "mount": 37902, "refresh": 21319, "flood": 9638, "tick": 4457, "ticks": 3335 }
   task point reward:0 path=51
  bot steady a=34 t=503s lv=0 room=L0R06 seen=18 hp=83 deaths=0 ms=113160 { "mount": 37902, "refresh": 21319, "flood": 9804, "tick": 4462, "ticks": 3363 }
  bot steady a=35 t=545s lv=1 room=L1R00 seen=18 hp=83 deaths=0 ms=126473 { "mount": 47669, "refresh": 24121, "flood": 10450, "tick": 4463, "ticks": 3510 }
```

**Seed 16, steady: stuck; the last 30 bot and task lines before its row**
```
   task s clue:clue:sec0:tell path=115
  bot steady a=17 t=189s lv=1 room=L1R09 seen=12 hp=78 deaths=0 ms=79359 { "mount": 24561, "refresh": 10753, "flood": 3901, "tick": 1652, "ticks": 1196 }
   task point reward:1 path=18
  bot steady a=18 t=193s lv=1 room=L1R09 seen=12 hp=78 deaths=0 ms=79542 { "mount": 24561, "refresh": 10753, "flood": 4053, "tick": 1662, "ticks": 1212 }
   task s puzzle:pz2 path=23
  bot steady a=19 t=217s lv=1 room=L1R09 seen=12 hp=78 deaths=0 ms=80480 { "mount": 24561, "refresh": 10753, "flood": 4809, "tick": 1671, "ticks": 1307 }
  bot steady a=20 t=231s lv=1 room=L1R11 seen=13 hp=78 deaths=0 ms=83707 { "mount": 24561, "refresh": 13489, "flood": 5259, "tick": 1672, "ticks": 1354 }
  bot steady a=21 t=271s lv=1 room=L1R05 seen=14 hp=78 deaths=0 ms=84204 { "mount": 24561, "refresh": 13489, "flood": 5677, "tick": 1673, "ticks": 1497 }
   task point reward:2 path=5
  bot steady a=22 t=274s lv=1 room=L1R05 seen=14 hp=78 deaths=0 ms=84387 { "mount": 24561, "refresh": 13489, "flood": 5795, "tick": 1673, "ticks": 1507 }
   task s lore:lore:robber path=13
  bot steady a=23 t=281s lv=1 room=L1R05 seen=14 hp=78 deaths=0 ms=84527 { "mount": 24561, "refresh": 13489, "flood": 5914, "tick": 1673, "ticks": 1536 }
   task s clue:clue:sec0:plan path=15
  bot steady a=24 t=289s lv=1 room=L1R05 seen=14 hp=78 deaths=0 ms=84673 { "mount": 24561, "refresh": 13489, "flood": 6033, "tick": 1677, "ticks": 1566 }
  bot steady a=25 t=298s lv=1 room=L1R03 seen=15 hp=78 deaths=0 ms=85063 { "mount": 24561, "refresh": 13489, "flood": 6395, "tick": 1678, "ticks": 1598 }
   task s clue:clue:cache:1:L1R03:scrapes path=11
  bot steady a=26 t=305s lv=1 room=L1R03 seen=15 hp=78 deaths=0 ms=85206 { "mount": 24561, "refresh": 13489, "flood": 6517, "tick": 1678, "ticks": 1627 }
  bot steady a=27 t=357s lv=0 room=L0R04 seen=16 hp=78 deaths=0 ms=102427 { "mount": 39063, "refresh": 15610, "flood": 6998, "tick": 1681, "ticks": 1813 }
   task point oneway:L0E07 path=66
  bot steady a=28 t=365s lv=0 room=L0R05 seen=17 hp=78 deaths=0 ms=102476 { "mount": 39063, "refresh": 15610, "flood": 7017, "tick": 1683, "ticks": 1844 }
   task foe site_0/L0R05/restless_ghost#0 path=16
  bot steady a=29 t=388s lv=0 room=L0R05 seen=17 hp=88 deaths=0 ms=105504 { "mount": 39063, "refresh": 17808, "flood": 7087, "tick": 2273, "ticks": 2131 }
   task s puzzle:pz3 path=37
  bot steady a=30 t=428s lv=0 room=L0R05 seen=17 hp=88 deaths=0 ms=106180 { "mount": 39063, "refresh": 17808, "flood": 7579, "tick": 2277, "ticks": 2284 }
   task point key:lock1 path=4
  bot steady a=31 t=430s lv=0 room=L0R05 seen=17 hp=88 deaths=0 ms=108665 { "mount": 39063, "refresh": 20148, "flood": 7707, "tick": 2278, "ticks": 2294 }
  bot steady a=32 t=493s lv=0 room=L0R06 seen=18 hp=85 deaths=0 ms=113864 { "mount": 39063, "refresh": 20148, "flood": 9253, "tick": 4390, "ticks": 3294 }
   task point reward:0 path=50
  bot steady a=33 t=501s lv=0 room=L0R06 seen=18 hp=85 deaths=0 ms=114050 { "mount": 39063, "refresh": 20148, "flood": 9415, "tick": 4390, "ticks": 3323 }
  bot steady a=34 t=541s lv=1 room=L1R00 seen=18 hp=85 deaths=0 ms=127037 { "mount": 48461, "refresh": 22996, "flood": 10058, "tick": 4392, "ticks": 3464 }
```

## Red
- `test_site_composer` rc 1, 183 s, 0 SCRIPT ERROR, peak 3784 MB, 1 beside at start
    - [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 HEADROOM_LOW:26<32@(535, 27, 88)"]
    - [FAIL] [CO2:made_bearers_fire_1] view -- ["NO_SIGHT: shaft is not seen from promise"]
    - [FAIL] [CO2:made_pumps_1] play -- ["levels entered 1 of 2", "lock lock0 never opened", "lock lock1 never opened", "lock lock2 never opened", "the boss was never reached", "puzzle pz0 never met", "puzzle pz1 never met", "puzzle pz2 never met", "rooms not reached without a secret: [\"promise\", \"lesson\", \"down1\", \"up1\", \"mastery\", \"lord\", \"up2\", \"fight1\", \"trial\", \"deep\", \"across\", \"side\", \"shaft
    - [FAIL] [CO2:made_undermining_1] space -- ["L1 WAY_LOW:L1E04:37<40@(214, 56, 120)"]
    - [FAIL] [CO2:made_bearers_fire_2] plan -- ["ROOM_OUT_OF_BOUNDS:L1R01"]
    - [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 HEADROOM_LOW:26<32@(535, 27, 88)"]
    - [FAIL] [CO2:made_bearers_fire_2] view -- ["NO_SIGHT: shaft is not seen from promise"]
    - [FAIL] [CO2:made_pumps_2] play -- ["levels entered 1 of 2", "lock lock0 never opened", "lock lock1 never opened", "lock lock2 never opened", "the boss was never reached", "puzzle pz0 never met", "puzzle pz1 never met", "puzzle pz2 never met", "rooms not reached without a secret: [\"promise\", \"lesson\", \"down1\", \"up1\", \"mastery\", \"lord\", \"up2\", \"fight1\", \"trial\", \"deep\", \"across\", \"side\", \"shaft
    - [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64", "L1 WAY_LOW:L1E04:37<40@(214, 56, 120)"]
    - SUMMARY: 45/54 PASS, 9 FAIL
- `preset_check_made_bearers_fire_1` rc 1, 66 s, 0 SCRIPT ERROR, peak 3724 MB, 2 beside at start
    - no FAIL line; last lines:
    -   walk: ["L1 HEADROOM_LOW:26<32@(535, 27, 88)"]
    -   shortcut: ok
    -   space: ok
    -   view: ["NO_SIGHT: shaft is not seen from promise"]
    -   play: ok
    - PRESET CHECK faults=2
- `barrow_road_seed16` rc 1, 524 s, 0 SCRIPT ERROR, peak 4424 MB, 2 beside at start
    - [FAIL] BR4 novice, seed 16: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R02", "L1R07", "L1R08"]
    - [FAIL] BR4 novice, seed 16: seconds back to where he fell [36, 36, 55, 50, -1]
    - [FAIL] BR2 careful: 5 falls in 1 journeys
    - SUMMARY: 6/9 PASS, 3 FAIL
- `barrow_road_seed15` rc 1, 473 s, 0 SCRIPT ERROR, peak 4430 MB, 1 beside at start
    - [FAIL] BR4 novice, seed 15: comes before the lord (gave_up), falls ["L0R01", "L1R04", "L1R03", "L1R07", "L1R08"]
    - [FAIL] BR4 novice, seed 15: seconds back to where he fell [3, 36, -1, 50, -1]
    - [FAIL] BR2 careful: 5 falls in 1 journeys
    - SUMMARY: 6/9 PASS, 3 FAIL
- `barrow_road_seed14` rc 1, 551 s, 0 SCRIPT ERROR, peak 4350 MB, 2 beside at start
    - [FAIL] BR4 novice, seed 14: comes before the lord (gave_up), falls ["L1R07", "L1R08", "L1R08", "L1R08", "L1R08"]
    - [FAIL] BR4 novice, seed 14: seconds back to where he fell [50, 58, 58, 58, -1]
    - [FAIL] BR2 careful: 5 falls in 1 journeys
    - [FAIL] BR2 steady: 3 falls in 1 journeys
    - SUMMARY: 5/9 PASS, 4 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_last_procession | 38f788554 | pass | 58 | 3.6 | 0 |
| test_last_procession_live | 38f788554 | pass | 336 | 5.3 | yes |
| test_db_posts_e2e | 38f788554 | pass | 205 | 5.1 | 0 |
| test_db_kinds_e2e | 38f788554 | pass | 117 | 4.9 | 0 |
| test_db_posts | 38f788554 | pass | 711 | 4.1 | 0 |
| preset_check_all | 38f788554 | pass | 249 | 4.1 | 0 |
