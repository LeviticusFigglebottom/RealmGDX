# Result 1231_223354_creatures-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-creatures-measure @ fd93a3b1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_measure_fight_g, 22:37 UTC. **What is not named here is free.**

**Interim, 23:01 UTC, from a run cut off by a restart of the container after 89 of the 90 fights** (only the last of `new+grave@v` is missing; the whole suite runs again now, its lines will stand in the table's block):
```
fight_log: RESULT new+grave@v run 0: ran in 6.9 s, hero hp 24, hits 3 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 1: ran in 6.9 s, hero hp 23, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 2: win in 24.0 s, hero hp 7, hits 8 (ripostes 0), taken 2 (caught mid-swing 0), blocks 9, parries 0, guard breaks 0, staggers dealt 0, enemy swings 12
fight_log: RESULT new+grave@v run 3: loss in 14.0 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 4: loss in 22.6 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 0, enemy swings 11
fight_log: RESULT new+grave@v run 5: ran in 9.8 s, hero hp 17, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 6: ran in 8.4 s, hero hp 25, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 7: loss in 17.5 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new+grave@v run 8: ran in 8.6 s, hero hp 24, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 9: loss in 21.0 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 6, parries 0, guard breaks 0, staggers dealt 0, enemy swings 10
fight_log: RESULT new+grave@v run 10: loss in 11.9 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+grave@v run 11: ran in 13.9 s, hero hp 18, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 12: loss in 13.7 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 13: ran in 6.7 s, hero hp 24, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 14: win in 10.0 s, hero hp 20, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 15: loss in 10.4 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 16: ran in 8.4 s, hero hp 20, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 17: loss in 10.6 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 18: win in 15.6 s, hero hp 21, hits 6 (ripostes 1), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 19: ran in 6.5 s, hero hp 22, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT new+grave@v run 20: win in 16.9 s, hero hp 16, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new+grave@v run 21: ran in 8.4 s, hero hp 24, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new+grave@v run 22: loss in 13.8 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 23: win in 11.6 s, hero hp 21, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new+grave@v run 24: win in 10.9 s, hero hp 61, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 25: loss in 13.8 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new+grave@v run 26: win in 16.9 s, hero hp 19, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new+grave@v run 27: win in 10.8 s, hero hp 58, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new+grave@v run 28: ran in 6.5 s, hero hp 25, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
```

Counted from the RESULT lines of those 89 (the FAIL MEASURE lines are printed only at the end and were lost):

| policy | won | ran | lost | mean s of the won | mean health left when won |
|---|---|---|---|---|---|
| new@v (30) | 0 | 29 | 1 | - | - |
| new+torch@v (30) | 1 | 28 | 1 | 20.8 | 20 |
| new+grave@v (29) | 8 | 11 | 10 | 14.6 | 28 |

Beside it `_f`, the weaker of the two (230 health for 300, RES_1231_223351): the torch 6 won, the grave 25 won and 3 lost. `new@v` is the same in both, blow for blow.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|


