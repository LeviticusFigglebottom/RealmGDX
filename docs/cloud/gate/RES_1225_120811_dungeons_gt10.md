# Result 1225_120811_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-mouths @ 0325cc40; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 12:08 UTC, whole, first on this box: test_mouths_walked with SEED=1, SEED=2 and SEED=3 (one run each).**

**SEED=2 is red, 11 of 12: at the cave mouth entrance_site_3 he stops 2.24 m short of the last point but one, at (-823.51, 35.8, 300.0), with nothing before him and level ground ahead, for 3 s; the other two red rows follow from it.** That kind is walked once more now with a copy that prints what he touches (row to come).

**SEED=3 is red by one row only: every mouth is walked in and out, but at abandoned_mine entrance_site_12 he is held up for 0.58 s at (852.91, 76.26, -356.66), longer than the suite's STUCK_S.** All the other mouths of that seed: 0.18 s at most.

**The cave mouth of SEED=2 once more, that kind alone (SEED=2, ONLY=cave_mouth, two mouths): this time he got through, but was held up for 0.60 s at the same place, (-823.55, 35.76, 300.0).** So it is one spot on that way that catches him: 3 s and given up in the whole run, 0.6 s and through in this one. What the red run says of it: no ray before him meets anything between 0.1 and 1.7 m, and the ground read by rays is 5 cm under his feet, at his own middle and all the way ahead: he stands on something narrow that the middle rays miss, my guess an edge or joint under the rim of his body. I have not seen what it is: he did not stop long enough for the copy to print it. The other row of that run (0.60 s against 0.5) is the same place.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouths_walked (SEED_1) | 0325cc40 | pass | 586 | 5.7 | 0 |
| test_mouths_walked (SEED_2) | 0325cc40 | **FAIL** rc=1 | 594 | 5.7 | 0 |
| test_mouths_walked (SEED_3) | 0325cc40 | **FAIL** rc=1 | 572 | 5.6 | 0 |
| trace_gt10_mouths (copy_that_tells_what_holds_him) | 0325cc40 | **FAIL** rc=1 | 185 | 4.9 | 0 |

test_mouths_walked (SEED_1) @ 0325cc40, lines asked for:
```
--- seed 1, the country of number 2, 12 mouths
     sacrificial_altar entrance_site_1: walked; longest held up 0.20 s
     haunted_manor entrance_site_2: walked; longest held up 0.23 s at (898.0, 60.95, -127.71)
     crypt entrance_site_3: walked; longest held up 0.12 s
     sinkhole entrance_site_4: walked; longest held up 0.08 s
     sacrificial_altar entrance_site_5: walked; longest held up 0.17 s
     abandoned_mine entrance_site_6: walked; longest held up 0.07 s
     ice_cave entrance_site_7: walked; longest held up 0.08 s
     monster_lair entrance_site_8: walked; longest held up 0.07 s
     barrow entrance_site_9: walked; longest held up 0.08 s
     sunken_temple entrance_site_10: walked; longest held up 0.08 s
     cave_mouth entrance_site_11: walked; longest held up 0.15 s
     ruined_tower entrance_site_12: walked; longest held up 0.23 s at (460.0, 41.55, -891.53)
ok   W1 12 of 12 mouths walked in and out by the forward key
ok   W1 never held up more than 0.23 s
ok   W2 W4 at the foot of 12 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: PASS (4 checks, 0 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_mouths_walked (SEED_2)** @ 0325cc40 (rc=1, 594 s)
```
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_3: in: 2.24 m short of point 2 of 3, at (-823.51, 35.8, 300.0); before him: nothing; ground ahead: -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
MOUTHS WALKED: FAILED (4 checks, 3 failed)
```

test_mouths_walked (SEED_2) @ 0325cc40, lines asked for:
```
--- seed 2, the country of number 2, 12 mouths
     haunted_manor entrance_site_1: walked; longest held up 0.22 s at (-852.29, 50.19, -202.0)
     barrow entrance_site_2: walked; longest held up 0.10 s
     cave_mouth entrance_site_3: in: 2.24 m short of point 2 of 3, at (-823.51, 35.8, 300.0); before him: nothing; ground ahead: -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05; longest held up 3.02 s at (-823.51, 35.8, 300.0)
     ruined_tower entrance_site_4: walked; longest held up 0.12 s
     abandoned_mine entrance_site_5: walked; longest held up 0.07 s
     sacrificial_altar entrance_site_6: walked; longest held up 1.73 s at (-524.04, 27.9, -439.87)
     sunken_temple entrance_site_7: walked; longest held up 0.08 s
     sinkhole entrance_site_8: walked; longest held up 0.07 s
     abandoned_mine entrance_site_9: walked; longest held up 0.07 s
     crypt entrance_site_10: walked; longest held up 0.10 s
     barrow entrance_site_11: walked; longest held up 0.08 s
     cave_mouth entrance_site_12: walked; longest held up 0.08 s
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_3: in: 2.24 m short of point 2 of 3, at (-823.51, 35.8, 300.0); before him: nothing; ground ahead: -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_mouths_walked (SEED_3)** @ 0325cc40 (rc=1, 572 s)
```
FAIL W1 never held up more than 0.58 s
MOUTHS WALKED: FAILED (4 checks, 1 failed)
```

test_mouths_walked (SEED_3) @ 0325cc40, lines asked for:
```
WARNING: roadside: no verge for the fingerpost at junction_14
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _signposts (res://world/roadside/region_roadside.gd:644)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:361)
         [3] build_valley (res://scenes/valley/valley_world.gd:357)
         [4] _ready (res://scenes/valley/living_valley.gd:636)
         [5] _run (res://world/region/tests/test_mouths_walked.gd:193)
--- seed 3, the country of number 2, 12 mouths
     barrow entrance_site_1: walked; longest held up 0.07 s
     abandoned_mine entrance_site_2: walked; longest held up 0.07 s
     cave_mouth entrance_site_3: walked; longest held up 0.07 s
     sinkhole entrance_site_4: walked; longest held up 0.07 s
     ice_cave entrance_site_5: walked; longest held up 0.17 s
     ruined_tower entrance_site_6: walked; longest held up 0.15 s
     crypt entrance_site_7: walked; longest held up 0.12 s
     monster_lair entrance_site_8: walked; longest held up 0.07 s
     sinkhole entrance_site_9: walked; longest held up 0.07 s
     sinkhole entrance_site_10: walked; longest held up 0.07 s
     cave_mouth entrance_site_11: walked; longest held up 0.18 s
     abandoned_mine entrance_site_12: walked; longest held up 0.58 s at (852.91, 76.25999, -356.66)
ok   W1 12 of 12 mouths walked in and out by the forward key
FAIL W1 never held up more than 0.58 s
ok   W2 W4 at the foot of 12 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 1 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**trace_gt10_mouths (copy_that_tells_what_holds_him)** @ 0325cc40 (rc=1, 185 s)
```
FAIL W1 never held up more than 0.60 s
MOUTHS WALKED: FAILED (4 checks, 1 failed)
```

trace_gt10_mouths (copy_that_tells_what_holds_him) @ 0325cc40, lines asked for:
```
     cave_mouth entrance_site_3: walked; longest held up 0.60 s at (-823.55, 35.76, 300.0)
     cave_mouth entrance_site_12: walked; longest held up 0.08 s
ok   W1 2 of 2 mouths walked in and out by the forward key
FAIL W1 never held up more than 0.60 s
ok   W2 W4 at the foot of 2 of 2 there is a prompt, the key takes him into that dungeon and out before the same mouth
TRACE at (-323.0315, 13.50609, 0.019898) aim (0.999997, -0.002403) down false fsm 0 floor_y 13.3383578435682 ahead 13.25
TRACE   vel (0.0, 0.0, 0.0) floor true wall true held false forward true on /root/LivingValley/@StaticBody3D@8807 n(-1.0, 0.0, 0.0)
TRACE   vel (0.0, 0.0, 0.0) floor true wall true held false forward true on /root/LivingValley/@StaticBody3D@8807 n(-1.0, 0.0, 0.0)
TRACE   vel (0.0, 0.0, 0.0) floor true wall true held false forward true on /root/LivingValley/@StaticBody3D@8807 n(-1.0, 0.0, 0.0)
TRACE   vel (0.0, 0.0, 0.0) floor true wall true held false forward true on /root/LivingValley/@StaticBody3D@8807 n(-1.0, 0.0, 0.0)
TRACE   vel (0.0, 0.0, 0.0) floor true wall true held false forward true on /root/LivingValley/@StaticBody3D@8807 n(-1.0, 0.0, 0.0)
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 1 failed)
```
