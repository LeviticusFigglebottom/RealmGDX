# Result 1230_172905_creatures_gt9 (complete, by GT9)
- branch: claude/prod-creatures-measure @ 370dbc47; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 17:30 UTC: test_measure_fight_a.** What is not named here is free.

- **test_measure_fight_a, harpy_flock (now in twos and threes), 8 fights a hero, seed 7: new 8 of 8, skilled 8 of 8, careless 4 of 8.** Against two harpies all win (4 of 4 each). Against three the new and the skilled win 4 of 4, though often barely: the new one ends with 2, 42, 78 and 3 hp, the skilled one with 3, 79, 5 and 26; the careless one loses 4 of 4 in 10 to 13 s. On 4a8bdeeb (damage 17, twos to fours) it was 6 of 8 for each. The word FAIL before MEASURE is the script's own way to print. All lines whole:
```
fight_log: boot 8557 ms, enc=wild:harpy_flock policies=new,careless,skilled runs=8 seed=7 frames=false
fight_log: open ground at (42.0, 2.25, -72.0), unevenness 0.1
fight_log: RESULT new run 0: win in 22.5 s, hero hp 99, hits 5 (ripostes 2), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 3
fight_log: RESULT new run 1: win in 32.3 s, hero hp 2, hits 6 (ripostes 3), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 9
fight_log: RESULT new run 2: win in 8.7 s, hero hp 100, hits 5 (ripostes 2), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 3
fight_log: RESULT new run 3: win in 13.8 s, hero hp 42, hits 8 (ripostes 1), taken 3 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 9
fight_log: RESULT new run 4: win in 7.4 s, hero hp 80, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 4
fight_log: RESULT new run 5: win in 12.6 s, hero hp 78, hits 8 (ripostes 1), taken 1 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 2, enemy swings 7
fight_log: RESULT new run 6: win in 6.4 s, hero hp 100, hits 5 (ripostes 2), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 2
fight_log: RESULT new run 7: win in 33.4 s, hero hp 3, hits 7 (ripostes 1), taken 5 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 10
fight_log: RESULT careless run 0: win in 6.5 s, hero hp 81, hits 6 (ripostes 2), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 2
fight_log: RESULT careless run 1: loss in 11.1 s, hero hp 0, hits 4 (ripostes 1), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT careless run 2: win in 6.9 s, hero hp 100, hits 5 (ripostes 2), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 2
fight_log: RESULT careless run 3: loss in 10.5 s, hero hp 0, hits 2 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 5
fight_log: RESULT careless run 4: win in 6.6 s, hero hp 71, hits 6 (ripostes 1), taken 1 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 4
fight_log: RESULT careless run 5: loss in 12.6 s, hero hp 0, hits 4 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 7
fight_log: RESULT careless run 6: win in 7.6 s, hero hp 68, hits 6 (ripostes 2), taken 1 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 2
fight_log: RESULT careless run 7: loss in 10.7 s, hero hp 0, hits 3 (ripostes 0), taken 4 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT skilled run 0: win in 7.5 s, hero hp 99, hits 4 (ripostes 2), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 2
fight_log: RESULT skilled run 1: win in 34.4 s, hero hp 3, hits 6 (ripostes 1), taken 5 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 3, enemy swings 12
fight_log: RESULT skilled run 2: win in 22.6 s, hero hp 100, hits 3 (ripostes 2), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
fight_log: RESULT skilled run 3: win in 16.2 s, hero hp 79, hits 7 (ripostes 2), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 1, enemy swings 8
fight_log: RESULT skilled run 4: win in 8.3 s, hero hp 98, hits 5 (ripostes 1), taken 0 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 1, enemy swings 4
fight_log: RESULT skilled run 5: win in 36.1 s, hero hp 5, hits 8 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 3, enemy swings 14
fight_log: RESULT skilled run 6: win in 11.0 s, hero hp 81, hits 5 (ripostes 0), taken 1 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 5
fight_log: RESULT skilled run 7: win in 29.7 s, hero hp 26, hits 7 (ripostes 2), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 7
FAIL MEASURE wild:harpy_flock new: { "win": 8 } | win of 2 22s hp99 hit5 took0 swings3; win of 3 32s hp2 hit6 took5 swings9; win of 2 9s hp100 hit5 took0 swings3; win of 3 14s hp42 hit8 took3 swings9; win of 2 7s hp80 hit6 took1 swings4; win of 3 13s hp78 hit8 took1 swings7; win of 2 6s hp100 hit5 took0 swings2; win of 3 33s hp3 hit7 took5 swings10
FAIL MEASURE wild:harpy_flock careless: { "win": 4, "loss": 4 } | win of 2 6s hp81 hit6 took1 swings2; loss of 3 11s hp0 hit4 took4 swings6; win of 2 7s hp100 hit5 took0 swings2; loss of 3 10s hp0 hit2 took4 swings5; win of 2 7s hp71 hit6 took1 swings4; loss of 3 13s hp0 hit4 took5 swings7; win of 2 8s hp68 hit6 took1 swings2; loss of 3 11s hp0 hit3 took4 swings6
FAIL MEASURE wild:harpy_flock skilled: { "win": 8 } | win of 2 8s hp99 hit4 took0 swings2; win of 3 34s hp3 hit6 took5 swings12; win of 2 23s hp100 hit3 took0 swings2; win of 3 16s hp79 hit7 took1 swings8; win of 2 8s hp98 hit5 took0 swings4; win of 3 36s hp5 hit8 took5 swings14; win of 2 11s hp81 hit5 took1 swings5; win of 3 30s hp26 hit7 took4 swings7
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_fight_a [--fixed-fps 60] | 370dbc47 | pass | 614 | 4.9 | 0 |

