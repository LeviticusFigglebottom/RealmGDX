# Result 1230_155717_creatures_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-creatures-measure @ 55456eca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 0

taken by GT6: suites test_measure_roads, test_measure_fight_a, test_measure_fight_b, test_measure_fight_c, test_measure_fight_d, 15:59 UTC. **What is not named here is free.**

Measures and no tests: their MEASURE lines are marked FAIL so that they are shown, and stand whole below.

- **test_measure_roads as committed stops in its first step** (line 101, `hero.vitals.reset()`: a RigActor that is not set up has no vitals). The REPAIRED_COPY has two lines more, as test_wild_monsters sets its man up: a material, and `hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat)` after `root.add_child(hero)`.
  All six lines came: each covers 7.4 km (0.7 h on foot), all the roads this country has, not the 45 km asked, so one meeting counts as 1.4 an hour: thin ground for a rate.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_roads | 55456eca | **FAIL** rc=-9 | 309 | 3.4 | 2 |
| test_measure_fight_a [--fixed-fps 60] | 55456eca | pass | 499 | 4.9 | 0 |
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
