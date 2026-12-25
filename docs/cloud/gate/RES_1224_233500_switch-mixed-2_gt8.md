# Result 1224_233500_switch-mixed-2_gt8 (final, 03:43 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_story_anchor_reach (REALM_REGION=0) | **FAIL** | 1 | 286 | 0 | 1 |
| test_story_play_past (REALM_REGION=0) | **FAIL** | 1 | 325 | 0 | 1 |
| again_test_story_play_faith | PASS | 0 | 720 | 0 | 1 |
| again_test_story_play_guilds | PASS | 0 | 545 | 0 | 1 |
| again_test_story_play_war | PASS | 0 | 833 | 0 | 1 |
| again_test_story_play_wild | guard | 124 | 1800 | 0 | 0 |
| test_q6_lent_arms | PASS | 0 | 114 | 0 | 1 |
| test_q6_morning_errand | PASS | 0 | 151 | 0 | 1 |
| test_rumours_journey | PASS | 0 | 182 | 0 | 1 |
| test_story_anchor_reach | **FAIL** | 1 | 315 | 0 | 1 |
| test_story_bots | PASS | 0 | 762 | 0 | 0 |
| test_story_engine | PASS | 0 | 36 | 0 | 1 |
| test_story_fight | PASS | 0 | 87 | 0 | 1 |
| test_story_hours | PASS | 0 | 33 | 0 | 0 |
| test_story_play_crown | **FAIL** | 3 | 836 | 0 | 1 |
| test_story_play_faith | no verdict (killed) | 137 | 181 | 0 | 0 |
| test_story_play_guilds | no verdict (killed) | 137 | 181 | 0 | 0 |
| test_story_play_past | **FAIL** | 1 | 368 | 0 | 1 |
| test_story_play_war | no verdict (killed) | 137 | 265 | 0 | 0 |
| test_story_play_wild | no verdict (killed) | 137 | 1149 | 0 | 0 |
| test_z_one_on_the_way | PASS | 0 | 131 | 0 | 1 |
| test_z_one_teacher | PASS | 0 | 91 | 0 | 1 |
| test_z_view_kept | PASS | 0 | 173 | 0 | 1 |

**test_story_anchor_reach (REALM_REGION=0)** (rc=1, 286 s)
```
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.7 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.4,5.9), 0 s", "mill (-100,20): 57.8 m short at (-43.4,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-43.5,5.9), 0 s", "terraces (128,48): 176.5 m short at (-43.5,5.9), 0 s", "stones (132,149): 226.4 m short at (-43.5,5.9), 0 s", "barrow (-12,133): 131.0 m short at (-43.5,5.9), 0 s", "quarry (5,-142): 155.7 m short at (-43.5,5.9), 0 s", "falls (-72,-154): 162.5 m short at (-43.5,5.9), 0 s", "south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s"]]
(tail)
  WALK stuck at (-43.5,2.2,5.9) on the way to (-52,120); HUD ''; 0 snags
  REACH south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.7 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.4,5.9), 0 s", "mill (-100,20): 57.8 m short at (-43.4,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-
PASS SA2 none of them stands in a house or a stall  [[]]
PASS SA3 planted: the middle of the Flagon is told from an open place
STORY ANCHOR REACH: 3 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_story_play_past (REALM_REGION=0)** (rc=1, 325 s)
```
FAIL PP4 every meeting found from the screen (a pin and a person's word)  [[{ "due": true, "step": 24, "stage": "iter 5", "goal": "What You Left Behind: Knuckles Darrow, the stone bridge. Knuckles Darrow waits on the stone bri…", "prompt": "", "pins": ["The Road In: Down the Meadow Road", "Knuckles Darrow (What You Left Behind)"], "compass_goal": false, "missing": "at the pin \'Knuckles Darrow (What You Left Behind)\' nobody is there and the goal line does not say when", "times": 8 }]]
PASS PP6 0 SCRIPT ERROR  [[]]
(tail)
PASS PP3 the line ends in one of its endings and the journal settles it  [ending=answered journal=completed]
FAIL PP4 every meeting found from the screen (a pin and a person's word)  [[{ "due": true, "step": 24, "stage": "iter 5", "goal": "What You Left Behind: Knuckles Darrow, the stone bridge. Knuckles Darrow waits on the stone bri…", "prompt": "", "pins": ["The Road In: Down the Meadow Road", "Knuckles 
PASS PP5 a quick save and load (F5, F9) in the middle of the line, and the line went on  [{ "ending": "completed", "iterations": 43, "walks": 14, "sleeps": 8, "asks": 0, "meetings": 6, "days": 5, "saved": true }]
PASS PP6 0 SCRIPT ERROR  [[]]
  PLAYED past: ending answered; { "ending": "completed", "iterations": 43, "walks": 14, "sleeps": 8, "asks": 0, "meetings": 6, "days": 5, "saved": true }; steps 43; in-game days 5; keys { "E": 17, "click": 23, "F5": 1, "F9": 1, "Escape": 8, "N": 5 }; wall 295 s
STORY PLAY PAST: 7 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**again_test_story_play_faith** (rc=0, 720 s)
```
  STEP 68 [d9 07:00 3342 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (a week after the ending) => HUD said '[@interact] Rest at the tavern'; clock +1440 min; The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (3-1). The watch pays up to hal | goal 'Buy at the market, and read the notice board by the market cross.' | prompt '[@interact] Rest at the tavern'
PASS P7 0 SCRIPT ERROR  [[]]
```

**again_test_story_play_guilds** (rc=0, 545 s)
```
  STEP 79 [d9 07:00 3238 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (a week after the ending) (wait key: wait_dawn) => HUD said '[@interact] Rest at the tavern'; clock +780 min; The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (3-1). The watch pays up to hal | goal 'Buy at the market, and read the notice board by the market cross.' | prompt '[@interact] Rest at the tavern'
The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Wat | goal 'Read the notice board by the market cross. The market opens at half past seven.' | prompt ''
PASS P7 0 SCRIPT ERROR  [[]]
```

**again_test_story_play_war** (rc=0, 833 s)
```
PASS PW6 0 SCRIPT ERROR  [[]]
```

**again_test_story_play_wild** (rc=124, 1800 s)
```
  STEP 42 [d9 07:00 3207 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (waiting: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the ') => HUD said '[@interact] Rest at the tavern'; clock +720 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
(tail)
  STEP 58 [d13 07:00 3209 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (waiting: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the ') => HUD said '[@interact] Rest at the tavern'; clock +720 min; You take a room for the night and sleep. You wake warm, dry and
  STEP 59 [d13 07:00 3198 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 6 -> 6; clock +0 min; You take a room for the night and sleep. You wake warm, dry and rested. | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: d
  STEP 60 [d13 18:00 3198 MB] (24,14) wait for the hours (the goal line says when: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dea') => wait key: wait_dusk; clock +660 min | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in 
  STEP 61 [d13 18:00 3220 MB] (132,148) walk to the den in the hills, at dusk (The Wild) => the goal line names the den in the hills; the map pin 'the den in the hills, at dusk (The Wild)'; 1.7 m short; HUD prompt '' | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in
  WALK stuck at (-22.7,3.0,-16.1) on the way to (22,16); HUD ''; 2 snags
  STEP 62 [d13 19:00 3200 MB] (-23,-16) a shift at the forge => HUD said ''; purse 6 -> 6; clock +0 min; The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills:
  STEP 63 [d14 07:00 3200 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (waiting: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the ') (wait key: wait_dawn) => HUD said '[@interact] Rest at the tavern'; clock +720 min; Belorgard keeps the Fortnight Fair today.
Matron Edyth | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Rest at the tavern'
```

**test_q6_lent_arms** (rc=0, 114 s)
```
```

**test_q6_morning_errand** (rc=0, 151 s)
```
```

**test_rumours_journey** (rc=0, 182 s)
```
RUMOURS JOURNEY: 12/12 passed
```

**test_story_anchor_reach** (rc=1, 315 s)
```
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.6 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-43.5,5.9), 0 s", "terraces (128,48): 176.6 m short at (-43.5,5.9), 0 s", "stones (132,149): 226.4 m short at (-43.5,5.9), 0 s", "barrow (-12,133): 131.0 m short at (-43.5,5.9), 0 s", "quarry (5,-142): 155.7 m short at (-43.5,5.9), 0 s", "falls (-72,-154): 162.4 m short at (-43.5,5.9), 0 s", "south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s"]]
(tail)
  WALK stuck at (-43.5,2.7,5.9) on the way to (-52,120); HUD ''; 0 snags
  REACH south_road (-52,120): 114.4 m short at (-43.5,5.9), 0 s
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.6 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-
PASS SA2 none of them stands in a house or a stall  [[]]
PASS SA3 planted: the middle of the Flagon is told from an open place
STORY ANCHOR REACH: 3 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_story_bots** (rc=0, 762 s)
```
  crown: 45 plays, 3.2 choices and 127 days a play, endings { "torn": 5, "iron": 16, "refused": 1, "crowned": 7, "passed": 9, "old_king": 5, "council": 2 }, killed claimant(Brana of Torunholt) -> done/torn
  crown: 40 plays, 3.6 choices and 12 days a play, endings { "torn": 5, "iron": 14, "refused": 1, "crowned": 6, "passed": 8, "old_king": 4, "council": 2 }, killed claimant(Petra of Feniastead) -> done/torn
  crown: 40 plays, 3.6 choices and 79 days a play, endings { "passed": 10, "iron": 14, "refused": 1, "crowned": 6, "old_king": 4, "torn": 3, "council": 2 }, killed claimant(Bertha of Moreholt) -> done/passed
SUMMARY 14/14
```

**test_story_engine** (rc=0, 36 s)
```
PASS SE6d a week on somebody has a word, once, for three weeks; the dead have none; a year on it is talk  [[["met", false, true, true, false, "met", 2], ["missed", false, true, true, false, "passed", 2], ["dead", false, false, true, false, "passed", 2]]]
SUMMARY 18/18
```

**test_story_fight** (rc=0, 87 s)
```
STORY FIGHT: 3/3 passed
```

**test_story_hours** (rc=0, 33 s)
```
SUMMARY 8/8
```

**test_story_play_crown** (rc=3, 836 s)
```
  STEP 67 [d9 07:00 3191 MB] (-43,5) sleep at the Flagon (E on the forecourt) (waiting: 'The Crown: Ansel of Torogard, the mill, after dark. The rising goes tonight. Ans') (wait key: wait_dawn) => HUD said ''; clock +600 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
FAIL P2 the line ends as it was played, and the journal settles it  [ending= (of ["crowned"]) journal=active]
FAIL P5 a week later the ending is in the world  [Fulk of Ithaefell dead false; Ansel of Torogard rules []]
FAIL P6 a week later somebody has a word about it
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_faith** (rc=137, 181 s)
```
(tail)
  STEP 1 [d1 15:00 2281 MB] (5,16) New Journey (buttons) seed 11, way '' => the road's ask: ; answered with key 1 | goal 'Reach the door of the Sunken Flagon before full dark.' | prompt ''
PASS P0 New Journey by its buttons reaches the valley
Dungeon: loaded from cache
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 93 ms; the rest in the background
InnEvening: ready in 7487 ms { &"generate": 313, &"region": 4328, &"world_mesh": 1134, &"set": 733, &"people": 979, &"total": 7487 }
  STEP 2 [d1 15:00 3089 MB] (-23,-19) in at the Flagon's door; E on Marta; click 'Anyone need a hand?' => talk open true, row true; she says: › Anyone else? Not that one? Goodman Tull was asking too. The wheat terraces, if you want   | goal 'Go into the Flagon and be welcomed by Marta Quillfeather.'
./g.sh: line 8:  5067 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_story_play_guilds** (rc=137, 181 s)
```
(tail)

region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 57 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 21 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 22 buildings, fenfolk, pine_upland
  STEP 1 [d1 15:00 2281 MB] (5,16) New Journey (buttons) seed 11, way '' => the road's ask: ; answered with key 1 | goal 'Reach the door of the Sunken Flagon before full dark.' | prompt ''
PASS P0 New Journey by its buttons reaches the valley
Dungeon: loaded from cache
./g.sh: line 8:  6654 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_story_play_past** (rc=1, 368 s)
```
FAIL PP4 every meeting found from the screen (a pin and a person's word)  [[{ "due": true, "step": 24, "stage": "iter 5", "goal": "What You Left Behind: Knuckles Darrow, the stone bridge. Knuckles Darrow waits on the stone bri…", "prompt": "", "pins": ["The Road In: Down the Meadow Road", "The burnt farm", "Knuckles Darrow (What You Left Behind)"], "compass_goal": false, "missing": "at the pin \'Knuckles Darrow (What You Left Behind)\' nobody is there and the goal line does not say when", "times": 7 }, { "due": true, "step": 37, "stage": "pin only", "goal": "What You Left Behind: Knuckles Darrow, the stone bridge. Knuckles Darrow waits on the stone bri…", "prompt": "[@interact] Rest at the tavern", "pins": ["The Road In: Down the Meadow Road", "The burnt farm", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Lamp on the Hill", "Jory of Alilstead asks for you (The Crown)", ]
PASS PP6 0 SCRIPT ERROR  [[]]
(tail)
PASS PP3 the line ends in one of its endings and the journal settles it  [ending=answered journal=completed]
FAIL PP4 every meeting found from the screen (a pin and a person's word)  [[{ "due": true, "step": 24, "stage": "iter 5", "goal": "What You Left Behind: Knuckles Darrow, the stone bridge. Knuckles Darrow waits on the stone bri…", "prompt": "", "pins": ["The Road In: Down the Meadow Road", "The burnt
PASS PP5 a quick save and load (F5, F9) in the middle of the line, and the line went on  [{ "ending": "completed", "iterations": 41, "walks": 13, "sleeps": 7, "asks": 0, "meetings": 6, "days": 5, "saved": true }]
PASS PP6 0 SCRIPT ERROR  [[]]
  PLAYED past: ending answered; { "ending": "completed", "iterations": 41, "walks": 13, "sleeps": 7, "asks": 0, "meetings": 6, "days": 5, "saved": true }; steps 41; in-game days 5; keys { "E": 16, "click": 22, "F5": 1, "F9": 1, "Escape": 7, "N": 2 }; wall 332 s
STORY PLAY PAST: 7 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_story_play_war** (rc=137, 265 s)
```
(tail)
  STEP 11 [d2 08:00 3324 MB] (23,14) wait for the hours (the goal line says when: 'The War: Big Harl, the training yard, by day. Camp at the training yard. Big Harl shares y') => wait key: wait_hour; clock +60 min | goal 'The War: Big Harl, the training yard, by day. Camp at the training yard. Big H
  STEP 12 [d2 08:00 3324 MB] (39,22) walk to Big Harl, by day (The War) => the goal line names Big Harl; the map pin 'Big Harl, by day (The War)'; 2.0 m short; HUD prompt '[@interact] Speak with Big Harl' | goal 'The War: Big Harl, the training yard, by day. Camp at the training yard. Big Harl share
  STEP 13 [d2 08:00 3325 MB] (39,22) E on '[@interact] Speak with Big Harl' => Camp Bread | Big Harl has been fighting the camp bread with a knife and losing. "Fourteen days of this. They say the Kingdom of Lorunholt's lot eat worse. Can't see how." Raw palms from the drill pole, a folded letter in 
  STEP 14 [d2 08:00 3324 MB] (39,22) click 'drill' of ["drill", "letter", "kit", "story:leave", "close"] on 'The War - act 1' => ok=true; the card said: Camp Bread | Big Harl has been fighting the camp bread with a knife and losing. "Fourteen days of this. They say the Kingdom of Lorunholt's lot eat
  STEP 15 [d2 08:00 3324 MB] (39,22) click 'close' of ["close"] on '' => ok=true; the card said: The War | Gisla of Rosenias knocks you down nine times and on the tenth says nothing at all. Praise, from that one.  Big Harl: "Look for Gisla of Rosenias. The east highroad, in 3 days." It is in your; n
  STEP 16 [d3 07:00 3325 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (the goal line says when: 'The War: Gisla of Rosenias, the east highroad, in 3 days. The levy marches east along the ') => HUD said '[@interact] Rest at the tavern'; clock +1380 min; You take a room for the night and sle
Lyra Fenwick is chosen, 4 to 3. The watch gets i | goal 'The War: Gisla of Rosenias, the east highroad, in 3 days. The levy marches east along the highr…' | prompt '[@interact] Rest at the tavern'
./g.sh: line 8:  9625 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_story_play_wild** (rc=137, 1149 s)
```
(tail)
  STEP 36 [d7 18:00 3265 MB] (24,14) wait for the hours (the goal line says when: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dea') => wait key: wait_dusk; clock +660 min | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in t
  STEP 37 [d7 18:00 3287 MB] (132,148) walk to the den in the hills, at dusk (The Wild) => the goal line names the den in the hills; the map pin 'the den in the hills, at dusk (The Wild)'; 1.8 m short; HUD prompt '' | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in 
  STEP 38 [d8 07:00 3268 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (waiting: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the ') => HUD said '[@interact] Rest at the tavern'; clock +720 min; You take a room for the night and sleep. You wake warm, dry and 
  STEP 39 [d8 07:00 3269 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 66 -> 66; clock +0 min; A proclamation is nailed to the notice board: The council sits this evening
You take a room for the  | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Work at the forge'
  STEP 40 [d8 18:00 3269 MB] (24,14) wait for the hours (the goal line says when: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dea') => wait key: wait_dusk; clock +660 min | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in t
  STEP 41 [d8 18:00 3291 MB] (132,148) walk to the den in the hills (The Wild) => the goal line names the den in the hills; the map pin 'the den in the hills (The Wild)'; 1.7 m short; HUD prompt '' | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bi
./g.sh: line 8: 11780 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_z_one_on_the_way** (rc=0, 131 s)
```
ONE ON THE WAY: 9/9 passed
```

**test_z_one_teacher** (rc=0, 91 s)
```
ONE TEACHER: 3/3 passed
```

**test_z_view_kept** (rc=0, 173 s)
```
VIEW KEPT: 5/5 passed
```

**GT3 has this list and 36 suites still to go; GT8 takes the lower eighteen from the bottom up, 01:48 UTC, on claude/pc-country-on 4d04747b, REALM_REGION unset: test_z_one_on_the_way, test_q6_lent_arms, test_q6_morning_errand, test_z_one_teacher, test_z_view_kept, test_rumours_journey, test_wayside_journey, test_story_play_wild, test_story_play_guilds, test_story_play_faith, test_story_play_crown, test_story_anchor_reach, test_story_play_past, test_story_play_war, test_story_bots, test_story_hours, test_story_engine, test_story_fight.** GT3 keeps the upper part.

**GT8's reds here, one by one; none is the switch's.** (These notes were missing from this file until 03:46 UTC: a script of GT8's cut them off.)

- **test_story_play_crown P2, P5, P6 and test_story_anchor_reach SA1 have one cause, found by GT3 (RES_1224_233500_switch-mixed-2_gt3):** the warden on the bridge asks his toll and the test never answers. test_story_anchor_reach stops at the bridge (-43.4, 5.9) with REALM_REGION=0 too.
- **test_story_play_past PP4, red with REALM_REGION=0 too:** at the pin of Knuckles Darrow (What You Left Behind, the stone bridge) nobody is there, and the goal line does not say when he comes.
- **test_story_play_wild is stuck, not slow** (cut at 1800 s; the first run was killed for memory). From the first evening on he walks to the den in the hills at dusk, stands 1.7 to 1.8 m from its pin, and no key is offered (prompt empty), so the story never goes on. **With REALM_REGION=0 on this same sha it is the same:** the first evenings he stands 2.0 to 2.1 m from the pin with an empty prompt; that run was stopped there, it only went round. The story was green on the playtest a95f9e4d (RES_1223_155637_one-playtest3_c), so it came between that and 4d04747b. Seen in another suite, not proved to be the same: the wolves get his scent and are gone before he stands at the den (RES_1224_210459, WC2 and WC3).
- test_wayside_journey is GT3's.
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_story_anchor_reach | the tree's own: the same rows red with REALM_REGION=0 | FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.6 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 3 |
| test_story_play_past | the tree's own: the same rows red with REALM_REGION=0 | FAIL PP4 every meeting found from the screen (a pin and a person's word)  [[{ "due": true, "step": 24, "stage": "iter 5", "goal": "What You Left Behind: Knuckles Darrow, the stone bridge. Knuckles Darrow waits on the stone bri…",  |
<!-- /whose -->

