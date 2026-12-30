# Result 1230_175303_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-measure @ 68aff0f8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

taken by GT6: suites test_wild_arts, test_measure_fight_a, test_beast_hunt, test_beast_warns, test_wild_monsters, 17:59 UTC. **What is not named here is free.**

`test_wild_arts` on 68aff0f8: 31 passed, 1 failed, **and WA8 and WA9 did not run at all**.
- WA7, a snatcher against a griffin: life 70 against 130 (allowed under 91) and pace 2.4 on both are right. The blow is 19, and the row allows less than 0.9 x 21 = 18.9, so it misses by 0.1. The blow went from 17 to 19 in 370dbc4734 (encounter_tuning.json).
- WA8, WA9: `_minds_him` (line 274) calls `_hero.vitals.reset()`, and this test's hero has no vitals (05e4dc9487 says the same of the other rows). The function breaks off, gives back nothing, and `_gets_away` stops at line 282 on `goes.forgot`. It is the test's, not the snatcher's; whether a wounded one gets away is not measured here.

`test_measure_fight_a` on 68aff0f8, the snatchers (rc 0; the MEASURE lines only count, they do not judge). All fights here are with two or three of them, eight each:

| hero | against 2 | against 3 | on 55456eca |
|---|---|---|---|
| new | 4 of 4 won | 4 of 4 won | 0 of 6 |
| careless | 4 of 4 won | **0 of 4** | 0 of 6 |
| skilled | 4 of 4 won | 4 of 4 won | 1 of 6 |

Two of them take 0 or 1 blow off anybody. Three are a near thing: the new hero ends two of four with 2 and 3 health left, the skilled one with 3 and 5. The dust devil is not measured on this commit.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_arts | 68aff0f8 | **FAIL** rc=1 | 44 | 3.2 | 3 |
| test_measure_fight_a [--fixed-fps 60] | 68aff0f8 | pass | 490 | 4.8 | 0 |
| test_beast_hunt | 68aff0f8 | pass | 113 | 4.1 | 0 |
| test_beast_warns | 68aff0f8 | pass | 46 | 3.2 | 0 |
| test_wild_monsters | 68aff0f8 | pass | 94 | 3.4 | 0 |

**test_wild_arts** @ 68aff0f8 (rc=1, 44 s)
```
FAIL WA7 a snatcher is weaker than a griffin and as quick (life, blow, pace [70.0, 19.0, 2.4] against [130.0, 21.0, 2.4])
SCRIPT ERROR: Invalid call. Nonexistent function 'reset' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'reset' in base 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'forgot' on a base object of type 'Dictionary'.
WILD ARTS: FAILED (31 passed, 1 failed)
```

test_measure_fight_a [--fixed-fps 60] @ 68aff0f8, lines asked for:
```
FAIL MEASURE wild:harpy_flock new: { "win": 8 } | win of 2 22s hp99 hit5 took0 swings3; win of 3 32s hp2 hit6 took5 swings9; win of 2 9s hp100 hit5 took0 swings3; win of 3 14s hp42 hit8 took3 swings9; win of 2 7s hp80 hit6 took1 swings4; win of 3 13s hp78 hit8 took1 swings7; win of 2 6s hp100 hit5 took0 swings2; win of 3 33s hp3 hit7 took5 swings10
FAIL MEASURE wild:harpy_flock careless: { "win": 4, "loss": 4 } | win of 2 6s hp81 hit6 took1 swings2; loss of 3 11s hp0 hit4 took4 swings6; win of 2 7s hp100 hit5 took0 swings2; loss of 3 10s hp0 hit2 took4 swings5; win of 2 7s hp71 hit6 took1 swings4; loss of 3 13s hp0 hit4 took5 swings7; win of 2 8s hp68 hit6 took1 swings2; loss of 3 11s hp0 hit3 took4 swings6
FAIL MEASURE wild:harpy_flock skilled: { "win": 8 } | win of 2 8s hp99 hit4 took0 swings2; win of 3 34s hp3 hit6 took5 swings12; win of 2 23s hp100 hit3 took0 swings2; win of 3 16s hp79 hit7 took1 swings8; win of 2 8s hp98 hit5 took0 swings4; win of 3 36s hp5 hit8 took5 swings14; win of 2 11s hp81 hit5 took1 swings5; win of 3 30s hp26 hit7 took4 swings7
```
