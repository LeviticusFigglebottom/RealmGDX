# Result 1229_152609_weapons_gt3 (part, 1 to come, 18:19 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 82f27f5f3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_inheritance.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_wind_mercy_lock: both runs on 82f27f5f fall by the two faults of the test itself (a weapon bound while the last swing still runs: the cost read is the old weapon's; 'rows = [...]' inside a function never reaches the lambda that caught the empty list). The lane mended them in 55288bf57; that run is in RES_1229_154246_weapons_gt3.
test_life_inheritance runs on e642390ab, the newest commit; test_bout_and_guard: not run here, another runner has it on e642390ab (1229_181704_weapons).

6 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_camera_lock_mouse | PASS | 45 | 3.2 | 2 |
| test_combat_rules | PASS | 54 | 3.2 | 3 |
| test_lock_sight | PASS | 596 | 3.8 | 2 |
| test_playtest3_wave1 | PASS | 82 | 4.9 | 2 |
| test_playtest3_wave2 | PASS | 76 | 4.8 | 2 |
| test_swing_contact | PASS | 60 | 3.2 | 2 |
| test_wind_mercy_lock | **red** | 109 | 3.2 | 2 |
| test_wind_mercy_lock.again | **red** | 105 | 3.2 | 2 |

test_wind_mercy_lock:
```
  FAIL WS1: great_dane_axe, tp: 4 swings at 5 spend 100 of 20 due, 0 after the wind was gone
  FAIL WS1: ash_spear, tp: 5 swings at 10 spend 100 of 50 due, 0 after the wind was gone
  FAIL WS1: rondel_dagger, tp: 10 swings at 6 spend 100 of 60 due, 0 after the wind was gone
  FAIL WS1: unarmed, tp: 14 swings at 3 spend 98 of 42 due, 0 after the wind was gone
  FAIL WS1: recurve_bow, tp: 8 swings at 2 spend 96 of 16 due, 0 after the wind was gone
  FAIL WS1: spell_staff, fp: 10 swings at 10 spend 60 of 100 due, 0 after the wind was gone
  FAIL LK1: the button takes the foe behind the baker ()
  FAIL LK1: he falls: the lock goes to the other foe, 7 m off, not to the baker at 2 m ()
  FAIL LK2: asked for by the button he is locked
  FAIL LK2: a flick to the right finds the foe there, past the baker ()
```

test_wind_mercy_lock.again:
```
  FAIL WS1: great_dane_axe, tp: 4 swings at 5 spend 100 of 20 due, 0 after the wind was gone
  FAIL WS1: ash_spear, tp: 5 swings at 10 spend 100 of 50 due, 0 after the wind was gone
  FAIL WS1: rondel_dagger, tp: 10 swings at 6 spend 100 of 60 due, 0 after the wind was gone
  FAIL WS1: unarmed, tp: 14 swings at 3 spend 98 of 42 due, 0 after the wind was gone
  FAIL WS1: recurve_bow, tp: 8 swings at 2 spend 96 of 16 due, 0 after the wind was gone
  FAIL WS1: spell_staff, fp: 10 swings at 10 spend 60 of 100 due, 0 after the wind was gone
  FAIL LK1: the button takes the foe behind the baker ()
  FAIL LK1: he falls: the lock goes to the other foe, 7 m off, not to the baker at 2 m ()
  FAIL LK2: asked for by the button he is locked
  FAIL LK2: a flick to the right finds the foe there, past the baker ()
```
