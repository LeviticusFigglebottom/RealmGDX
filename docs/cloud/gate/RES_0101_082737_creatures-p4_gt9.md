# Result 0101_082737_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-creatures-measure @ 586edad5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 08:32 UTC: test_measure_fight_j.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_fight_j [--fixed-fps 60] | 586edad5 | **FAIL** rc=3 | 1856 | 5.1 | 0 |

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
