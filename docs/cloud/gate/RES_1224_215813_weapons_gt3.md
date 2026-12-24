# Result 1224_215813_weapons_gt3 (final, 22:15 UTC, by GT3)
- branch: claude/prod-weapons-throw @ 04cdc90d6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_throw_clear and test_throwing green; every older row of test_shot_as_drawn too. Red are 8 of the 10 new rows AS10 (his lean back while a level throw is held, 16 degrees allowed):**

| | standing | walking left | walking back | crouched | planted (bent as for a bow) |
|---|---|---|---|---|---|
| javelin | 23 | 23 | 24 | 16, green | 27 |
| knife | 21 | 19 | 20 | 10, green | 24 |

What the figures say: taking the bow's bend out (RigAim.leans false against true) brings him forward by 4 degrees with the javelin and 3 with the knife; the plant asks for more than 4 and is red for the same reason. **So of 27 and 24 degrees about 20 do not come from the bend for the throw's height at all**; what is left is probably the wind-up's own pose, which this commit does not touch. That last is a reading of the numbers and the diff, not tried. No second run: ten rows, all of one piece.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_shot_as_drawn, test_throwing

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_shot_as_drawn | **red** | 463 | 3.3 | 3 |
| test_throw_clear | PASS | 107 | 2.1 | 2 |
| test_throwing | PASS | 191 | 3.2 | 2 |

test_shot_as_drawn:
```
  [FAIL] AS10 a javelin, level, held back: his trunk leans 23 degrees back from the mark
  [FAIL] AS10 planted, bent for as a bow's shot: 27 degrees back
  [FAIL] AS10 a javelin, walking to his left, held back: his trunk leans 23 degrees back from the mark
  [FAIL] AS10 a javelin, walking back, held back: his trunk leans 24 degrees back from the mark
  [FAIL] AS10 a knife, level, held back: his trunk leans 21 degrees back from the mark
  [FAIL] AS10 planted, bent for as a bow's shot: 24 degrees back
  [FAIL] AS10 a knife, walking to his left, held back: his trunk leans 19 degrees back from the mark
  [FAIL] AS10 a knife, walking back, held back: his trunk leans 20 degrees back from the mark
```
