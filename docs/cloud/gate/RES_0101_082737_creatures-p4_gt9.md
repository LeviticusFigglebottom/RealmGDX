# Result 0101_082737_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-creatures-measure @ 586edad5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 08:32 UTC: test_measure_fight_j.** What is not named here is free.

**The first run ended at the measure's own clock of 1800 s (rc 3, "fight_log: wall clock limit"), 18 fights before the end, so the "FAIL MEASURE" lines were never printed.** No fault of the fight; this box is slow with a second game beside it. What had been fought by then, counted from the RESULT lines:

| policy | fights | won | lost | ran |
|---|---|---|---|---|
| new@v (knows nothing) | 30 of 30 | 15 | 13 | 2 |
| new+torch@v (has a light) | 30 of 30 | 29 | 1 | 0 |
| new+grave@v (has found the grave) | 12 of 30 | 11 | 1 | 0 |

A second run with `wall=6600` as an argument ended at 1800 s just the same: test_measure_fight_j has an `_initialize` of its own, and the one that reads the arguments is never reached. A copy with `_wall_s = 6600.0` set in it runs now (test_measure_fight_j_gt9), whole, with every MEASURE and RESULT line uncut below.

**The whole measure, 90 fights (17:23 UTC): new@v 15 won, 13 lost, 2 ran; new+torch@v 29 won, 1 lost; new+grave@v 27 won, 3 lost.** It took 2157 s on this box, so its own clock of 1800 s is too short for 90 fights here. The first two policies came out as in the first run, fight for fight by count.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_fight_j [--fixed-fps 60] | 586edad5 | **FAIL** rc=3 | 1856 | 5.1 | 0 |
| test_measure_fight_j -- wall=6600 [--fixed-fps 60] | 586edad5 | **FAIL** rc=3 | 1852 | 5.1 | 0 |
| test_measure_fight_j_gt9 (its_clock_set_to_6600) [--fixed-fps 60] | 586edad5 | pass | 2157 | 5.1 | 0 |

**test_measure_fight_j [--fixed-fps 60]** @ 586edad5 (rc=3, 1856 s)
```
... last lines:
fight_log: RESULT new+grave@v run 6: win in 8.9 s, hero hp 33, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 7: win in 13.2 s, hero hp 61, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 8: win in 9.3 s, hero hp 32, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 9: win in 11.4 s, hero hp 63, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+grave@v run 10: win in 11.3 s, hero hp 62, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+grave@v run 11: win in 13.4 s, hero hp 58, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
ERROR: fight_log: wall clock limit
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] _process (res://combat/feel/tools/fight_log.gd:123)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_measure_fight_j [--fixed-fps 60] @ 586edad5, lines asked for:
```
(none printed)
```

**test_measure_fight_j -- wall=6600 [--fixed-fps 60]** @ 586edad5 (rc=3, 1852 s)
```
... last lines:
fight_log: RESULT new+grave@v run 12: loss in 8.5 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 13: win in 9.1 s, hero hp 33, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 14: win in 7.8 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 15: win in 7.3 s, hero hp 100, hits 4 (ripostes 1), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 16: win in 7.7 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 17: win in 7.8 s, hero hp 64, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 18: win in 9.4 s, hero hp 29, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 19: win in 14.3 s, hero hp 26, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
ERROR: fight_log: wall clock limit
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] _process (res://combat/feel/tools/fight_log.gd:123)
```

test_measure_fight_j_gt9 (its_clock_set_to_6600) [--fixed-fps 60] @ 586edad5, lines asked for:
```
fight_log: RESULT new@v run 0: win in 14.3 s, hero hp 27, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new@v run 1: loss in 14.7 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new@v run 2: loss in 7.8 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new@v run 3: ran in 16.3 s, hero hp 22, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new@v run 4: win in 10.4 s, hero hp 30, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 5: win in 11.3 s, hero hp 27, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 6: win in 17.1 s, hero hp 25, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new@v run 7: win in 13.7 s, hero hp 26, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new@v run 8: loss in 9.5 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new@v run 9: loss in 12.9 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new@v run 10: win in 17.2 s, hero hp 23, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new@v run 11: win in 10.7 s, hero hp 29, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 12: loss in 12.5 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new@v run 13: win in 10.7 s, hero hp 31, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 14: loss in 14.3 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new@v run 15: win in 17.4 s, hero hp 26, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new@v run 16: win in 16.6 s, hero hp 22, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 6, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new@v run 17: loss in 7.2 s, hero hp 0, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new@v run 18: loss in 18.2 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new@v run 19: win in 10.6 s, hero hp 31, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 20: win in 14.1 s, hero hp 30, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new@v run 21: loss in 10.9 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 22: win in 10.3 s, hero hp 26, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 23: win in 8.5 s, hero hp 31, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new@v run 24: loss in 9.1 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new@v run 25: loss in 7.4 s, hero hp 0, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new@v run 26: win in 10.8 s, hero hp 29, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 27: loss in 12.4 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new@v run 28: ran in 10.9 s, hero hp 25, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new@v run 29: loss in 17.5 s, hero hp 0, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new+torch@v run 0: win in 18.2 s, hero hp 65, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 1: win in 40.3 s, hero hp 65, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 2: win in 31.8 s, hero hp 66, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+torch@v run 3: win in 46.8 s, hero hp 67, hits 4 (ripostes 0), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 4: win in 20.2 s, hero hp 98, hits 5 (ripostes 1), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 5: win in 35.7 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 6: win in 57.0 s, hero hp 65, hits 4 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+torch@v run 7: win in 31.7 s, hero hp 66, hits 5 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 8: win in 20.6 s, hero hp 30, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+torch@v run 9: win in 32.8 s, hero hp 66, hits 5 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 10: win in 37.7 s, hero hp 98, hits 5 (ripostes 1), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 11: win in 46.6 s, hero hp 97, hits 5 (ripostes 0), taken 0 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+torch@v run 12: win in 45.9 s, hero hp 58, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new+torch@v run 13: win in 35.6 s, hero hp 98, hits 5 (ripostes 0), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 14: win in 31.8 s, hero hp 100, hits 4 (ripostes 1), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 0
fight_log: RESULT new+torch@v run 15: win in 46.5 s, hero hp 62, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+torch@v run 16: win in 43.3 s, hero hp 98, hits 5 (ripostes 0), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 17: win in 35.5 s, hero hp 65, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 18: win in 39.0 s, hero hp 29, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+torch@v run 19: win in 58.6 s, hero hp 100, hits 4 (ripostes 0), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 20: win in 19.4 s, hero hp 31, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 21: win in 19.2 s, hero hp 64, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 22: win in 17.4 s, hero hp 65, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 23: win in 43.0 s, hero hp 66, hits 4 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT new+torch@v run 24: loss in 39.1 s, hero hp 0, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new+torch@v run 25: win in 56.0 s, hero hp 60, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+torch@v run 26: win in 57.5 s, hero hp 27, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+torch@v run 27: win in 46.1 s, hero hp 65, hits 4 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+torch@v run 28: win in 34.0 s, hero hp 64, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+torch@v run 29: win in 40.6 s, hero hp 96, hits 5 (ripostes 0), taken 0 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 0: win in 7.7 s, hero hp 32, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 1: win in 7.3 s, hero hp 64, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 2: win in 9.3 s, hero hp 30, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 3: win in 10.9 s, hero hp 29, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 4: loss in 13.6 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 5: win in 7.0 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 6: win in 8.9 s, hero hp 33, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 7: win in 13.2 s, hero hp 61, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 8: win in 9.3 s, hero hp 32, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 9: win in 11.4 s, hero hp 63, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+grave@v run 10: win in 11.3 s, hero hp 62, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+grave@v run 11: win in 13.4 s, hero hp 58, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 12: loss in 8.5 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 13: win in 9.1 s, hero hp 33, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 14: win in 7.8 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 15: win in 7.3 s, hero hp 100, hits 4 (ripostes 1), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 16: win in 7.7 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 17: win in 7.8 s, hero hp 64, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 18: win in 9.4 s, hero hp 29, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 19: win in 14.3 s, hero hp 26, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 20: win in 14.9 s, hero hp 60, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new+grave@v run 21: win in 9.3 s, hero hp 30, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 22: win in 18.1 s, hero hp 54, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 6, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new+grave@v run 23: win in 9.1 s, hero hp 31, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 24: win in 7.4 s, hero hp 100, hits 4 (ripostes 1), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 25: win in 7.0 s, hero hp 63, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 26: win in 16.1 s, hero hp 57, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new+grave@v run 27: win in 7.9 s, hero hp 32, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 28: loss in 8.4 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 29: win in 7.9 s, hero hp 64, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
FAIL MEASURE wild:vrykolakas new@v: { "win": 15, "loss": 13, "ran": 2 } | win of 1 14s hp27 hit7 took2 swings7; loss of 1 15s hp0 hit6 took2 swings7; loss of 1 8s hp0 hit5 took2 swings3; ran of 1 16s hp22 hit5 took2 swings8; win of 1 10s hp30 hit7 took2 swings5; win of 1 11s hp27 hit7 took2 swings5; win of 1 17s hp25 hit7 took2 swings9; win of 1 14s hp26 hit7 took2 swings7; loss of 1 10s hp0 hit6 took2 swings4; loss of 1 13s hp0 hit6 took2 swings6; win of 1 17s hp23 hit7 took2 swings8; win of 1 11s hp29 hit7 took2 swings5; loss of 1 12s hp0 hit6 took2 swings6; win of 1 11s hp31 hit7 took2 swings5; loss of 1 14s hp0 hit6 took2 swings7; win of 1 17s hp26 hit7 took2 swings8; win of 1 17s hp22 hit7 took2 swings8; loss of 1 7s hp0 hit4 took2 swings3; loss of 1 18s hp0 hit5 took2 swings9; win of 1 11s hp31 hit7 took2 swings5; win of 1 14s hp30 hit7 took2 swings7; loss of 1 11s hp0 hit6 took2 swings5; win of 1 10s hp26 hit7 took2 swings5; win of 1 8s hp31 hit7 took2 swings4; loss of 1 9s hp0 hit6 took2 swings4; loss of 1 7s hp0 hit4 took2 swings3; win of 1 11s hp29 hit7 took2 swings5; loss of 1 12s hp0 hit6 took2 swings6; ran of 1 11s hp25 hit4 took2 swings5; loss of 1 18s hp0 hit4 took2 swings9
FAIL MEASURE wild:vrykolakas new+torch@v: { "win": 29, "loss": 1 } | win of 1 18s hp65 hit6 took1 swings1; win of 1 40s hp65 hit5 took1 swings2; win of 1 32s hp66 hit5 took1 swings3; win of 1 47s hp67 hit4 took1 swings1; win of 1 20s hp98 hit5 took0 swings1; win of 1 36s hp63 hit5 took1 swings2; win of 1 57s hp65 hit4 took1 swings3; win of 1 32s hp66 hit5 took1 swings1; win of 1 21s hp30 hit6 took2 swings3; win of 1 33s hp66 hit5 took1 swings1; win of 1 38s hp98 hit5 took0 swings2; win of 1 47s hp97 hit5 took0 swings4; win of 1 46s hp58 hit5 took1 swings8; win of 1 36s hp98 hit5 took0 swings2; win of 1 32s hp100 hit4 took0 swings0; win of 1 46s hp62 hit5 took1 swings5; win of 1 43s hp98 hit5 took0 swings2; win of 1 36s hp65 hit6 took1 swings2; win of 1 39s hp29 hit6 took2 swings5; win of 1 59s hp100 hit4 took0 swings1; win of 1 19s hp31 hit6 took2 swings2; win of 1 19s hp64 hit6 took1 swings2; win of 1 17s hp65 hit6 took1 swings1; win of 1 43s hp66 hit4 took1 swings1; loss of 1 39s hp0 hit4 took2 swings9; win of 1 56s hp60 hit5 took1 swings6; win of 1 58s hp27 hit5 took2 swings6; win of 1 46s hp65 hit4 took1 swings2; win of 1 34s hp63 hit5 took1 swings4; win of 1 41s hp97 hit5 took0 swings4
FAIL MEASURE wild:vrykolakas new+grave@v: { "win": 27, "loss": 3 } | win of 1 8s hp32 hit5 took2 swings2; win of 1 7s hp64 hit5 took1 swings2; win of 1 9s hp30 hit6 took2 swings3; win of 1 11s hp29 hit6 took2 swings4; loss of 1 14s hp0 hit5 took2 swings6; win of 1 7s hp63 hit5 took1 swings2; win of 1 9s hp33 hit5 took2 swings3; win of 1 13s hp61 hit6 took1 swings6; win of 1 9s hp32 hit6 took2 swings3; win of 1 11s hp63 hit6 took1 swings5; win of 1 11s hp62 hit6 took1 swings5; win of 1 13s hp58 hit6 took1 swings6; loss of 1 8s hp0 hit5 took2 swings3; win of 1 9s hp33 hit5 took2 swings3; win of 1 8s hp63 hit5 took1 swings3; win of 1 7s hp100 hit4 took0 swings2; win of 1 8s hp63 hit5 took1 swings3; win of 1 8s hp64 hit5 took1 swings3; win of 1 9s hp29 hit6 took2 swings3; win of 1 14s hp26 hit6 took2 swings6; win of 1 15s hp60 hit6 took1 swings7; win of 1 9s hp30 hit6 took2 swings3; win of 1 18s hp54 hit6 took1 swings9; win of 1 9s hp31 hit6 took2 swings3; win of 1 7s hp100 hit4 took0 swings2; win of 1 7s hp63 hit5 took1 swings2; win of 1 16s hp57 hit5 took1 swings7; win of 1 8s hp32 hit6 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; win of 1 8s hp65 hit5 took1 swings3
```
