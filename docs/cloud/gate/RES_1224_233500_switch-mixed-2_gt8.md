# Result 1224_233500_switch-mixed-2_gt8 (part, 11 to come, 02:03 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_story_anchor_reach (REALM_REGION=0) | **FAIL** | 1 | 286 | 0 | 1 |
| test_q6_lent_arms | PASS | 0 | 114 | 0 | 1 |
| test_q6_morning_errand | PASS | 0 | 151 | 0 | 1 |
| test_rumours_journey | PASS | 0 | 182 | 0 | 1 |
| test_story_anchor_reach | **FAIL** | 1 | 315 | 0 | 1 |
| test_story_engine | PASS | 0 | 36 | 0 | 1 |
| test_story_fight | PASS | 0 | 87 | 0 | 1 |
| test_story_hours | PASS | 0 | 33 | 0 | 0 |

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

**GT3 has this list and 36 suites still to go; GT8 takes the lower eighteen from the bottom up, 01:48 UTC, on claude/pc-country-on 4d04747b, REALM_REGION unset: test_z_one_on_the_way, test_q6_lent_arms, test_q6_morning_errand, test_z_one_teacher, test_z_view_kept, test_rumours_journey, test_wayside_journey, test_story_play_wild, test_story_play_guilds, test_story_play_faith, test_story_play_crown, test_story_anchor_reach, test_story_play_past, test_story_play_war, test_story_bots, test_story_hours, test_story_engine, test_story_fight.** GT3 keeps the upper part.
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_story_anchor_reach | the tree's own: the same rows red with REALM_REGION=0 | FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.6 m short at (-43.4,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 3 |

