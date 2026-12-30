# Result 1230_175303_creatures_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-creatures-measure @ 68aff0f8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

taken by GT6: suites test_wild_arts, test_measure_fight_a, test_beast_hunt, test_beast_warns, test_wild_monsters, 17:59 UTC. **What is not named here is free.**

`test_wild_arts` on 68aff0f8: 31 passed, 1 failed, **and WA8 and WA9 did not run at all**.
- WA7, a snatcher against a griffin: life 70 against 130 (allowed under 91) and pace 2.4 on both are right. The blow is 19, and the row allows less than 0.9 x 21 = 18.9, so it misses by 0.1. The blow went from 17 to 19 in 370dbc4734 (encounter_tuning.json).
- WA8, WA9: `_minds_him` (line 274) calls `_hero.vitals.reset()`, and this test's hero has no vitals (05e4dc9487 says the same of the other rows). The function breaks off, gives back nothing, and `_gets_away` stops at line 282 on `goes.forgot`. It is the test's, not the snatcher's; whether a wounded one gets away is not measured here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_arts | 68aff0f8 | **FAIL** rc=1 | 44 | 3.2 | 3 |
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
