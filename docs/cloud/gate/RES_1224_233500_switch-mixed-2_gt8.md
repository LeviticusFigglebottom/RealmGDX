# Result 1224_233500_switch-mixed-2_gt8 (part, 8 to come, 02:22 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_story_anchor_reach (REALM_REGION=0) | **FAIL** | 1 | 286 | 0 | 1 |
| test_story_play_crown (REALM_REGION=0) | no verdict (killed) | 137 | 572 | 0 | 0 |
| again_test_story_play_faith | PASS | 0 | 720 | 0 | 1 |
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

**test_story_play_crown (REALM_REGION=0)** (rc=137, 572 s)
```
(tail)
You wait 9 h 33 min. It is 18:00. | goal 'The Crown: Ansel of Torogard, the deepwood trail, in 2 days. Ansel of Torogard plans to take th…' | prompt '[@interact] Rest at the tavern'
  STEP 27 [d5 07:00 2585 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 102 -> 102; clock +0 min; The ground is deep in mud. It holds your boots: you go slower until you find made road. | goal 'The Crown: Ansel of Torogard, the deepwood trail, tomorrow. Ansel of 
  STEP 28 [d6 07:00 2585 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (the goal line says when: 'The Crown: Ansel of Torogard, the deepwood trail, tomorrow. Ansel of Torogard plans to tak') => HUD said '[@interact] Rest at the tavern'; clock +1440 min; You take a room for the night and sle
You wait 10 h 33 min. It is 18:00. | goal 'The Crown: Ansel of Torogard, the deepwood trail, tomorrow. Ansel of Torogard plans to take the…' | prompt '[@interact] Rest at the tavern'
  STEP 29 [d6 07:00 2587 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 90 -> 90; clock +0 min; You take a room for the night and sleep. You wake warm, dry and rested.
You wait 10 h 33 min. It is  | goal 'The Crown: Ansel of Torogard, the deepwood trail. Ansel of Torogard plans to take the hall at t…' | prompt '[@interact] Work at the forge'
  STEP 30 [d6 07:00 2587 MB] (8,62) walk to Ansel of Torogard (The Crown) => the goal line names Ansel of Torogard; the map pin 'Ansel of Torogard (The Crown)'; 2.0 m short; HUD prompt '[@interact] Speak with Ansel of Torogard' | goal 'The Crown: Ansel of Torogard, the deepwood trail. Ansel of Torog
/home/user/gt8/g.sh: line 8: 24973 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**again_test_story_play_faith** (rc=0, 720 s)
```
  STEP 68 [d9 07:00 3342 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (a week after the ending) => HUD said '[@interact] Rest at the tavern'; clock +1440 min; The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (3-1). The watch pays up to hal | goal 'Buy at the market, and read the notice board by the market cross.' | prompt '[@interact] Rest at the tavern'
PASS P7 0 SCRIPT ERROR  [[]]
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

**GT3 has this list and 36 suites still to go; GT8 takes the lower eighteen from the bottom up, 01:48 UTC, on claude/pc-country-on 4d04747b, REALM_REGION unset: test_z_one_on_the_way, test_q6_lent_arms, test_q6_morning_errand, test_z_one_teacher, test_z_view_kept, test_rumours_journey, test_wayside_journey, test_story_play_wild, test_story_play_guilds, test_story_play_faith, test_story_play_crown, test_story_anchor_reach, test_story_play_past, test_story_play_war, test_story_bots, test_story_hours, test_story_engine, test_story_fight.** GT3 keeps the upper part.
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_story_anchor_reach | the tree's own: the same rows red with REALM_REGION=0 | FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.6 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 3 |
| test_story_play_crown | no verdict yet: the run with REALM_REGION=0 was cut | FAIL P2 the line ends as it was played, and the journal settles it  [ending= (of ["crowned"]) journal=active]<br>FAIL P5 a week later the ending is in the world  [Fulk of Ithaefell dead false; Ansel of Torogard rules []]<br>FAIL P6 a week later somebody has a word about it |

