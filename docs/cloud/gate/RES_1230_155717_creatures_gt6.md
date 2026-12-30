# Result 1230_155717_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-measure @ 55456eca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 0

taken by GT6: suites test_measure_roads, test_measure_fight_a, test_measure_fight_b, test_measure_fight_c, test_measure_fight_d, 15:59 UTC. **What is not named here is free.**

Measures and no tests: their MEASURE lines are marked FAIL so that they are shown, and stand whole below.

- **test_measure_roads as committed stops in its first step** (line 101, `hero.vitals.reset()`: a RigActor that is not set up has no vitals). The REPAIRED_COPY has two lines more, as test_wild_monsters sets its man up: a material, and `hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat)` after `root.add_child(hero)`.
  All six lines came: each covers 7.4 km (0.7 h on foot), all the roads this country has, not the 45 km asked, so one meeting counts as 1.4 an hour: thin ground for a rate.

**Wins out of six, on foot** (from the MEASURE lines below):

| beast | new | careless | skilled |
|---|---|---|---|
| harpy_flock | 0 | 0 | 1 |
| bone_coyote | 1 | 1 | 2 |
| vrykolakas | 2 | 1 | 5 |
| dust_devil | 2 | 0 | 6 |
| satyr_band | 5 | 3 | 6 |
| giant_scorpion | 6 | 5 | 6 |
| charcoal_outlaws | 6 | 6 | 6 |

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_roads | 55456eca | **FAIL** rc=-9 | 309 | 3.4 | 2 |
| test_measure_fight_a [--fixed-fps 60] | 55456eca | pass | 499 | 4.9 | 0 |
| test_measure_fight_b [--fixed-fps 60] | 55456eca | pass | 538 | 4.8 | 0 |
| test_measure_fight_c [--fixed-fps 60] | 55456eca | pass | 526 | 4.8 | 0 |
| test_measure_fight_d [--fixed-fps 60] | 55456eca | pass | 259 | 4.8 | 0 |
| test_measure_roads (REPAIRED_COPY) | 55456eca | **FAIL** rc=1 | 66 | 3.4 | 0 |

**test_measure_roads** @ 55456eca (rc=-9, 309 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'reset' in base 'Nil'.
[GT6: stopped, silent for 4 minutes after a SCRIPT ERROR]
```

test_measure_roads @ 55456eca, lines asked for:
```
(none printed)
```

test_measure_fight_a [--fixed-fps 60] @ 55456eca, lines asked for:
```
fight_log: boot 5192 ms, enc=wild:harpy_flock policies=new,careless,skilled runs=6 seed=7 frames=false
fight_log: open ground at (42.0, 2.25, -72.0), unevenness 0.1
fight_log: RESULT new run 0: loss in 13.2 s, hero hp 0, hits 9 (ripostes 0), taken 4 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new run 1: loss in 17.2 s, hero hp 0, hits 10 (ripostes 0), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new run 2: loss in 12.5 s, hero hp 0, hits 7 (ripostes 0), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new run 3: loss in 14.0 s, hero hp 0, hits 5 (ripostes 1), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new run 4: loss in 11.0 s, hero hp 0, hits 5 (ripostes 0), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new run 5: loss in 9.7 s, hero hp 0, hits 8 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT careless run 0: loss in 10.2 s, hero hp 0, hits 7 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT careless run 1: loss in 10.1 s, hero hp 0, hits 4 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT careless run 2: loss in 12.2 s, hero hp 0, hits 9 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT careless run 3: loss in 11.7 s, hero hp 0, hits 5 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT careless run 4: loss in 10.8 s, hero hp 0, hits 9 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT careless run 5: loss in 11.6 s, hero hp 0, hits 6 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 7
fight_log: RESULT skilled run 0: win in 32.9 s, hero hp 13, hits 6 (ripostes 2), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 10
fight_log: RESULT skilled run 1: loss in 21.5 s, hero hp 0, hits 6 (ripostes 1), taken 4 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 12
fight_log: RESULT skilled run 2: loss in 15.9 s, hero hp 0, hits 4 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 10
fight_log: RESULT skilled run 3: loss in 13.1 s, hero hp 0, hits 3 (ripostes 1), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT skilled run 4: loss in 12.8 s, hero hp 0, hits 8 (ripostes 2), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT skilled run 5: loss in 13.2 s, hero hp 0, hits 7 (ripostes 1), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
FAIL MEASURE wild:harpy_flock new: { "loss": 6 } | loss of 2 13s hp0 hit9 took4 swings8; loss of 3 17s hp0 hit10 took4 swings9; loss of 4 12s hp0 hit7 took4 swings6; loss of 2 14s hp0 hit5 took4 swings7; loss of 3 11s hp0 hit5 took4 swings6; loss of 4 10s hp0 hit8 took4 swings5
FAIL MEASURE wild:harpy_flock careless: { "loss": 6 } | loss of 2 10s hp0 hit7 took4 swings5; loss of 3 10s hp0 hit4 took4 swings5; loss of 4 12s hp0 hit9 took4 swings6; loss of 2 12s hp0 hit5 took4 swings6; loss of 3 11s hp0 hit9 took4 swings6; loss of 4 12s hp0 hit6 took4 swings7
FAIL MEASURE wild:harpy_flock skilled: { "win": 1, "loss": 5 } | win of 2 33s hp13 hit6 took4 swings10; loss of 3 22s hp0 hit6 took4 swings12; loss of 4 16s hp0 hit4 took4 swings10; loss of 2 13s hp0 hit3 took4 swings7; loss of 3 13s hp0 hit8 took4 swings7; loss of 4 13s hp0 hit7 took4 swings8
fight_log: RESULT new run 0: loss in 28.4 s, hero hp 0, hits 13 (ripostes 0), taken 3 (caught mid-swing 0), blocks 9, parries 0, guard breaks 0, staggers dealt 0, enemy swings 14
fight_log: RESULT new run 1: loss in 18.0 s, hero hp 0, hits 11 (ripostes 1), taken 3 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new run 2: loss in 11.5 s, hero hp 0, hits 8 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new run 3: win in 18.1 s, hero hp 5, hits 14 (ripostes 2), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new run 4: win in 20.5 s, hero hp 48, hits 14 (ripostes 2), taken 2 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new run 5: loss in 16.5 s, hero hp 0, hits 11 (ripostes 1), taken 3 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT careless run 0: loss in 9.8 s, hero hp 0, hits 7 (ripostes 0), taken 3 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT careless run 1: loss in 7.8 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 2: loss in 10.0 s, hero hp 0, hits 7 (ripostes 0), taken 3 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT careless run 3: loss in 7.7 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 4: loss in 7.7 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 5: loss in 7.7 s, hero hp 0, hits 6 (ripostes 0), taken 2 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 0: win in 16.3 s, hero hp 77, hits 9 (ripostes 5), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT skilled run 1: win in 19.6 s, hero hp 4, hits 12 (ripostes 3), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT skilled run 2: win in 15.9 s, hero hp 75, hits 10 (ripostes 5), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT skilled run 3: win in 16.2 s, hero hp 100, hits 8 (ripostes 6), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT skilled run 4: win in 15.9 s, hero hp 100, hits 9 (ripostes 6), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT skilled run 5: win in 19.3 s, hero hp 26, hits 11 (ripostes 4), taken 3 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
FAIL MEASURE wild:dust_devil new: { "loss": 4, "win": 2 } | loss of 1 28s hp0 hit13 took3 swings14; loss of 1 18s hp0 hit11 took3 swings8; loss of 1 12s hp0 hit8 took4 swings5; win of 1 18s hp5 hit14 took4 swings7; win of 1 20s hp48 hit14 took2 swings9; loss of 1 16s hp0 hit11 took3 swings7
FAIL MEASURE wild:dust_devil careless: { "loss": 6 } | loss of 1 10s hp0 hit7 took3 swings4; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 10s hp0 hit7 took3 swings4; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit6 took2 swings3; loss of 1 8s hp0 hit6 took2 swings3
FAIL MEASURE wild:dust_devil skilled: { "win": 6 } | win of 1 16s hp77 hit9 took1 swings6; win of 1 20s hp4 hit12 took4 swings8; win of 1 16s hp75 hit10 took1 swings6; win of 1 16s hp100 hit8 took0 swings6; win of 1 16s hp100 hit9 took0 swings6; win of 1 19s hp26 hit11 took3 swings7
```

test_measure_fight_b [--fixed-fps 60] @ 55456eca, lines asked for:
```
fight_log: boot 5467 ms, enc=wild:giant_scorpion policies=new,careless,skilled runs=6 seed=7 frames=false
fight_log: open ground at (42.0, 2.25, -72.0), unevenness 0.1
fight_log: RESULT new run 0: win in 25.4 s, hero hp 77, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new run 1: win in 9.5 s, hero hp 10, hits 8 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new run 2: win in 24.9 s, hero hp 57, hits 6 (ripostes 1), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new run 3: win in 23.7 s, hero hp 55, hits 7 (ripostes 1), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new run 4: win in 9.2 s, hero hp 9, hits 8 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new run 5: win in 23.2 s, hero hp 77, hits 5 (ripostes 2), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT careless run 0: win in 24.0 s, hero hp 34, hits 6 (ripostes 1), taken 3 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 4
fight_log: RESULT careless run 1: win in 22.9 s, hero hp 33, hits 7 (ripostes 0), taken 3 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT careless run 2: win in 9.5 s, hero hp 11, hits 8 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT careless run 3: loss in 9.2 s, hero hp 0, hits 5 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT careless run 4: win in 22.5 s, hero hp 19, hits 7 (ripostes 0), taken 3 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT careless run 5: win in 24.4 s, hero hp 13, hits 6 (ripostes 1), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 5
fight_log: RESULT skilled run 0: win in 23.4 s, hero hp 100, hits 3 (ripostes 3), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 1: win in 10.1 s, hero hp 56, hits 7 (ripostes 2), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT skilled run 2: win in 10.0 s, hero hp 57, hits 7 (ripostes 2), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT skilled run 3: win in 21.9 s, hero hp 100, hits 4 (ripostes 2), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 4: win in 8.0 s, hero hp 100, hits 4 (ripostes 3), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 5: win in 21.0 s, hero hp 100, hits 4 (ripostes 2), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 2
FAIL MEASURE wild:giant_scorpion new: { "win": 6 } | win of 1 25s hp77 hit6 took1 swings5; win of 1 10s hp10 hit8 took4 swings5; win of 1 25s hp57 hit6 took2 swings5; win of 1 24s hp55 hit7 took2 swings3; win of 1 9s hp9 hit8 took4 swings5; win of 1 23s hp77 hit5 took1 swings4
FAIL MEASURE wild:giant_scorpion careless: { "win": 5, "loss": 1 } | win of 1 24s hp34 hit6 took3 swings4; win of 1 23s hp33 hit7 took3 swings4; win of 1 10s hp11 hit8 took4 swings5; loss of 1 9s hp0 hit5 took4 swings5; win of 1 22s hp19 hit7 took3 swings4; win of 1 24s hp13 hit6 took4 swings5
FAIL MEASURE wild:giant_scorpion skilled: { "win": 6 } | win of 1 23s hp100 hit3 took0 swings3; win of 1 10s hp56 hit7 took2 swings4; win of 1 10s hp57 hit7 took2 swings4; win of 1 22s hp100 hit4 took0 swings3; win of 1 8s hp100 hit4 took0 swings3; win of 1 21s hp100 hit4 took0 swings2
fight_log: RESULT new run 0: win in 6.2 s, hero hp 86, hits 4 (ripostes 0), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new run 1: win in 25.6 s, hero hp 84, hits 7 (ripostes 0), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new run 2: win in 29.1 s, hero hp 86, hits 10 (ripostes 2), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 8
fight_log: RESULT new run 3: win in 6.3 s, hero hp 70, hits 4 (ripostes 0), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT new run 4: win in 22.1 s, hero hp 70, hits 6 (ripostes 1), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT new run 5: win in 30.8 s, hero hp 68, hits 8 (ripostes 2), taken 2 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT careless run 0: win in 5.7 s, hero hp 77, hits 4 (ripostes 0), taken 1 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 1: win in 25.3 s, hero hp 41, hits 6 (ripostes 0), taken 4 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 7
fight_log: RESULT careless run 2: win in 14.9 s, hero hp 32, hits 10 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 9
fight_log: RESULT careless run 3: win in 5.2 s, hero hp 76, hits 4 (ripostes 0), taken 1 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 4: win in 8.4 s, hero hp 47, hits 7 (ripostes 0), taken 3 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT careless run 5: win in 14.4 s, hero hp 8, hits 10 (ripostes 0), taken 5 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 9
fight_log: RESULT skilled run 0: win in 19.5 s, hero hp 100, hits 1 (ripostes 1), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 1
fight_log: RESULT skilled run 1: win in 25.0 s, hero hp 69, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT skilled run 2: win in 28.1 s, hero hp 85, hits 6 (ripostes 2), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT skilled run 3: win in 6.6 s, hero hp 85, hits 3 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 4: win in 8.1 s, hero hp 99, hits 6 (ripostes 1), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT skilled run 5: win in 13.0 s, hero hp 100, hits 6 (ripostes 4), taken 0 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
FAIL MEASURE wild:charcoal_outlaws new: { "win": 6 } | win of 1 6s hp86 hit4 took1 swings3; win of 2 26s hp84 hit7 took1 swings7; win of 3 29s hp86 hit10 took1 swings8; win of 1 6s hp70 hit4 took2 swings3; win of 2 22s hp70 hit6 took2 swings5; win of 3 31s hp68 hit8 took2 swings8
FAIL MEASURE wild:charcoal_outlaws careless: { "win": 6 } | win of 1 6s hp77 hit4 took1 swings3; win of 2 25s hp41 hit6 took4 swings7; win of 3 15s hp32 hit10 took4 swings9; win of 1 5s hp77 hit4 took1 swings3; win of 2 8s hp47 hit7 took3 swings6; win of 3 14s hp9 hit10 took5 swings9
FAIL MEASURE wild:charcoal_outlaws skilled: { "win": 6 } | win of 1 20s hp100 hit1 took0 swings1; win of 2 25s hp69 hit7 took2 swings6; win of 3 28s hp85 hit6 took1 swings5; win of 1 7s hp85 hit3 took1 swings3; win of 2 8s hp99 hit6 took0 swings4; win of 3 13s hp100 hit6 took0 swings5
```

test_measure_fight_c [--fixed-fps 60] @ 55456eca, lines asked for:
```
fight_log: boot 5232 ms, enc=wild:bone_coyote policies=new,careless,skilled runs=6 seed=7 frames=false
fight_log: open ground at (42.0, 2.25, -72.0), unevenness 0.1
fight_log: RESULT new run 0: loss in 13.5 s, hero hp 0, hits 11 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new run 1: loss in 13.4 s, hero hp 0, hits 8 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT new run 2: loss in 32.6 s, hero hp 0, hits 17 (ripostes 1), taken 5 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 6, enemy swings 17
fight_log: RESULT new run 3: win in 15.0 s, hero hp 81, hits 10 (ripostes 3), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 5
fight_log: RESULT new run 4: loss in 16.8 s, hero hp 0, hits 8 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 10
fight_log: RESULT new run 5: loss in 10.1 s, hero hp 0, hits 6 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT careless run 0: win in 14.2 s, hero hp 16, hits 11 (ripostes 1), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 8
fight_log: RESULT careless run 1: loss in 11.0 s, hero hp 0, hits 8 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT careless run 2: loss in 11.0 s, hero hp 0, hits 4 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT careless run 3: loss in 9.8 s, hero hp 0, hits 2 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT careless run 4: loss in 11.4 s, hero hp 0, hits 6 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 8
fight_log: RESULT careless run 5: loss in 10.1 s, hero hp 0, hits 5 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 7
fight_log: RESULT skilled run 0: win in 13.6 s, hero hp 46, hits 10 (ripostes 2), taken 3 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT skilled run 1: loss in 19.4 s, hero hp 0, hits 8 (ripostes 3), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 3, enemy swings 9
fight_log: RESULT skilled run 2: loss in 21.9 s, hero hp 0, hits 11 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 5, enemy swings 13
fight_log: RESULT skilled run 3: win in 16.5 s, hero hp 82, hits 9 (ripostes 3), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 3, enemy swings 5
fight_log: RESULT skilled run 4: loss in 20.3 s, hero hp 0, hits 8 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 3, enemy swings 12
fight_log: RESULT skilled run 5: loss in 13.7 s, hero hp 0, hits 4 (ripostes 0), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 9
FAIL MEASURE wild:bone_coyote new: { "loss": 5, "win": 1 } | loss of 2 14s hp0 hit11 took5 swings7; loss of 3 13s hp0 hit8 took5 swings8; loss of 4 33s hp0 hit17 took5 swings17; win of 2 15s hp81 hit10 took1 swings5; loss of 3 17s hp0 hit8 took5 swings10; loss of 4 10s hp0 hit6 took5 swings6
FAIL MEASURE wild:bone_coyote careless: { "win": 1, "loss": 5 } | win of 2 14s hp16 hit11 took4 swings8; loss of 3 11s hp0 hit8 took4 swings6; loss of 4 11s hp0 hit4 took5 swings6; loss of 2 10s hp0 hit2 took5 swings6; loss of 3 11s hp0 hit6 took5 swings8; loss of 4 10s hp0 hit5 took5 swings7
FAIL MEASURE wild:bone_coyote skilled: { "win": 2, "loss": 4 } | win of 2 14s hp46 hit10 took3 swings6; loss of 3 19s hp0 hit8 took5 swings9; loss of 4 22s hp0 hit11 took5 swings13; win of 2 16s hp81 hit9 took1 swings5; loss of 3 20s hp0 hit8 took5 swings12; loss of 4 14s hp0 hit4 took5 swings9
fight_log: RESULT new run 0: win in 10.6 s, hero hp 76, hits 6 (ripostes 1), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 5
fight_log: RESULT new run 1: win in 10.5 s, hero hp 76, hits 7 (ripostes 1), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 6
fight_log: RESULT new run 2: loss in 14.6 s, hero hp 0, hits 2 (ripostes 0), taken 8 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new run 3: win in 10.0 s, hero hp 75, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 6
fight_log: RESULT new run 4: win in 15.2 s, hero hp 50, hits 8 (ripostes 1), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 4, enemy swings 9
fight_log: RESULT new run 5: win in 15.7 s, hero hp 51, hits 10 (ripostes 1), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 11
fight_log: RESULT careless run 0: win in 8.9 s, hero hp 88, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 6
fight_log: RESULT careless run 1: loss in 14.5 s, hero hp 0, hits 5 (ripostes 0), taken 7 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 10
fight_log: RESULT careless run 2: loss in 17.0 s, hero hp 0, hits 4 (ripostes 0), taken 8 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 12
fight_log: RESULT careless run 3: loss in 14.2 s, hero hp 0, hits 3 (ripostes 0), taken 7 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 10
fight_log: RESULT careless run 4: win in 17.7 s, hero hp 14, hits 8 (ripostes 0), taken 6 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 4, enemy swings 12
fight_log: RESULT careless run 5: win in 15.6 s, hero hp 20, hits 10 (ripostes 0), taken 6 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 4, enemy swings 11
fight_log: RESULT skilled run 0: win in 32.0 s, hero hp 75, hits 5 (ripostes 1), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 3, enemy swings 8
fight_log: RESULT skilled run 1: win in 42.4 s, hero hp 16, hits 6 (ripostes 0), taken 7 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 3, enemy swings 18
fight_log: RESULT skilled run 2: win in 42.9 s, hero hp 62, hits 9 (ripostes 0), taken 3 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 5, enemy swings 20
fight_log: RESULT skilled run 3: win in 10.0 s, hero hp 99, hits 6 (ripostes 1), taken 0 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 2, enemy swings 6
fight_log: RESULT skilled run 4: win in 13.8 s, hero hp 88, hits 8 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 4, enemy swings 6
fight_log: RESULT skilled run 5: win in 35.5 s, hero hp 63, hits 9 (ripostes 1), taken 3 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 5, enemy swings 13
FAIL MEASURE wild:satyr_band new: { "win": 5, "loss": 1 } | win of 3 11s hp76 hit6 took2 swings5; win of 4 10s hp76 hit7 took2 swings6; loss of 5 15s hp0 hit2 took8 swings9; win of 3 10s hp75 hit6 took2 swings6; win of 4 15s hp50 hit8 took4 swings9; win of 5 16s hp51 hit10 took4 swings11
FAIL MEASURE wild:satyr_band careless: { "win": 3, "loss": 3 } | win of 3 9s hp88 hit6 took1 swings6; loss of 4 14s hp0 hit5 took7 swings10; loss of 5 17s hp0 hit4 took8 swings12; loss of 3 14s hp0 hit3 took7 swings10; win of 4 18s hp13 hit8 took6 swings12; win of 5 16s hp20 hit10 took6 swings11
FAIL MEASURE wild:satyr_band skilled: { "win": 6 } | win of 3 32s hp75 hit5 took2 swings8; win of 4 42s hp16 hit6 took7 swings18; win of 5 43s hp62 hit9 took3 swings20; win of 3 10s hp99 hit6 took0 swings6; win of 4 14s hp88 hit8 took1 swings6; win of 5 36s hp63 hit9 took3 swings13
```

test_measure_fight_d [--fixed-fps 60] @ 55456eca, lines asked for:
```
fight_log: boot 5272 ms, enc=wild:vrykolakas policies=new,careless,skilled runs=6 seed=7 frames=false
fight_log: open ground at (42.0, 2.25, -72.0), unevenness 0.1
fight_log: RESULT new run 0: win in 15.6 s, hero hp 67, hits 6 (ripostes 0), taken 1 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
fight_log: RESULT new run 1: loss in 17.5 s, hero hp 0, hits 7 (ripostes 0), taken 3 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new run 2: loss in 9.8 s, hero hp 0, hits 6 (ripostes 0), taken 3 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT new run 3: win in 13.3 s, hero hp 71, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 3, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
fight_log: RESULT new run 4: loss in 17.2 s, hero hp 0, hits 10 (ripostes 0), taken 3 (caught mid-swing 0), blocks 5, parries 0, guard breaks 0, staggers dealt 0, enemy swings 9
fight_log: RESULT new run 5: loss in 18.3 s, hero hp 0, hits 8 (ripostes 1), taken 3 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 10
fight_log: RESULT careless run 0: win in 7.5 s, hero hp 33, hits 5 (ripostes 0), taken 2 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 1: loss in 10.3 s, hero hp 0, hits 5 (ripostes 0), taken 3 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 5
fight_log: RESULT careless run 2: loss in 8.1 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 3: loss in 7.5 s, hero hp 0, hits 4 (ripostes 0), taken 2 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 4: loss in 6.4 s, hero hp 0, hits 3 (ripostes 0), taken 2 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT careless run 5: loss in 6.4 s, hero hp 0, hits 5 (ripostes 0), taken 2 (caught mid-swing 2), blocks 0, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 0: win in 9.8 s, hero hp 99, hits 4 (ripostes 2), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 3
fight_log: RESULT skilled run 1: win in 17.1 s, hero hp 46, hits 9 (ripostes 2), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT skilled run 2: win in 35.2 s, hero hp 69, hits 13 (ripostes 4), taken 1 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 17
fight_log: RESULT skilled run 3: win in 8.7 s, hero hp 48, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 4
fight_log: RESULT skilled run 4: win in 16.8 s, hero hp 17, hits 9 (ripostes 3), taken 3 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
fight_log: RESULT skilled run 5: loss in 14.1 s, hero hp 0, hits 6 (ripostes 2), taken 3 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
FAIL MEASURE wild:vrykolakas new: { "win": 2, "loss": 4 } | win of 1 16s hp67 hit6 took1 swings7; loss of 2 18s hp0 hit7 took3 swings9; loss of 3 10s hp0 hit6 took3 swings4; win of 1 13s hp71 hit6 took1 swings6; loss of 2 17s hp0 hit10 took3 swings9; loss of 3 18s hp0 hit8 took3 swings10
FAIL MEASURE wild:vrykolakas careless: { "win": 1, "loss": 5 } | win of 1 8s hp33 hit5 took2 swings3; loss of 2 10s hp0 hit5 took3 swings5; loss of 3 8s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3; loss of 2 6s hp0 hit3 took2 swings3; loss of 3 6s hp0 hit5 took2 swings3
FAIL MEASURE wild:vrykolakas skilled: { "win": 5, "loss": 1 } | win of 1 10s hp99 hit4 took0 swings3; win of 2 17s hp46 hit9 took2 swings8; win of 3 35s hp69 hit13 took1 swings17; win of 1 9s hp48 hit6 took2 swings4; win of 2 17s hp17 hit9 took3 swings8; loss of 3 14s hp0 hit6 took3 swings7
```

**test_measure_roads (REPAIRED_COPY)** @ 55456eca (rc=1, 66 s)
```
FAIL MEASURE cactus_scrub at 12 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 5.5/0.0/0.0; dust_devil 0.0/0.0/0.0; signs within 60 m {  }
FAIL MEASURE cactus_scrub at 23 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 10.9/1.4/0.0; bone_coyote 1.4/1.4/0.0, dust_devil 0.0/0.0/0.0, giant_scorpion 4.1/0.0/0.0; signs within 60 m { "bone_coyote|call": 4 }
FAIL MEASURE olive_terraces at 12 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 5.5/0.0/0.0; harpy_flock 0.0/0.0/0.0, satyr_band 5.5/0.0/0.0; signs within 60 m {  }
FAIL MEASURE olive_terraces at 23 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 12.3/0.0/1.4; harpy_flock 0.0/0.0/0.0, satyr_band 5.5/0.0/0.0, vrykolakas 1.4/0.0/1.4; signs within 60 m {  }
FAIL MEASURE laurel_forest at 12 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 9.5/0.0/0.0; charcoal_outlaws 6.8/0.0/0.0; signs within 60 m {  }
FAIL MEASURE laurel_forest at 23 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 9.5/0.0/0.0; charcoal_outlaws 6.8/0.0/0.0; signs within 60 m {  }
```

test_measure_roads (REPAIRED_COPY) @ 55456eca, lines asked for:
```
FAIL MEASURE cactus_scrub at 12 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 5.5/0.0/0.0; dust_devil 0.0/0.0/0.0; signs within 60 m {  }
FAIL MEASURE cactus_scrub at 23 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 10.9/1.4/0.0; bone_coyote 1.4/1.4/0.0, dust_devil 0.0/0.0/0.0, giant_scorpion 4.1/0.0/0.0; signs within 60 m { "bone_coyote|call": 4 }
FAIL MEASURE olive_terraces at 12 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 5.5/0.0/0.0; harpy_flock 0.0/0.0/0.0, satyr_band 5.5/0.0/0.0; signs within 60 m {  }
FAIL MEASURE olive_terraces at 23 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 12.3/0.0/1.4; harpy_flock 0.0/0.0/0.0, satyr_band 5.5/0.0/0.0, vrykolakas 1.4/0.0/1.4; signs within 60 m {  }
FAIL MEASURE laurel_forest at 12 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 9.5/0.0/0.0; charcoal_outlaws 6.8/0.0/0.0; signs within 60 m {  }
FAIL MEASURE laurel_forest at 23 h, 7.4 km, 0.7 h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds 9.5/0.0/0.0; charcoal_outlaws 6.8/0.0/0.0; signs within 60 m {  }
```
