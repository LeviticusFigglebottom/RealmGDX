# Result 1231_200226_motion-roll4-p4_gt5 (partial, 20:28 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-31 20:03 UTC
- branch: claude/prod-motion-roll-p4 @ aaebddb3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_dodge_feet | PASS | 103 | 3.3 | 0 | 0 |

Still to come: test_roll_held

### test_dodge_feet: 72 lines
```
  [PASS] DF1 :: tp, left (roll, 2.18 m): the lowest sole -0.019 m, the head's joint 0.14
  [PASS] DF2 :: tp, left (roll, 2.18 m): a standing foot slides 0.000 m in a tick at most
  [PASS] DF6 :: tp, left (roll, 2.18 m): 360 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [PASS] DF3 :: tp, left (roll, 2.18 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: tp, right (roll, 2.18 m): the lowest sole -0.018 m, the head's joint 0.14
  [PASS] DF2 :: tp, right (roll, 2.18 m): a standing foot slides 0.000 m in a tick at most
  [PASS] DF6 :: tp, right (roll, 2.18 m): 360 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [PASS] DF3 :: tp, right (roll, 2.18 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: tp, ahead (roll, 2.18 m): the lowest sole -0.019 m, the head's joint 0.14
  [PASS] DF2 :: tp, ahead (roll, 2.18 m): a standing foot slides 0.000 m in a tick at most
  [PASS] DF6 :: tp, ahead (roll, 2.18 m): 360 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [PASS] DF3 :: tp, ahead (roll, 2.18 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: tp, back (roll, 2.18 m): the lowest sole -0.019 m, the head's joint 0.14
  [PASS] DF2 :: tp, back (roll, 2.18 m): a standing foot slides 0.000 m in a tick at most
  [PASS] DF6 :: tp, back (roll, 2.18 m): 360 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [PASS] DF3 :: tp, back (roll, 2.18 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: tp, ahead_left (roll, 2.18 m): the lowest sole -0.019 m, the head's joint 0.14
  [PASS] DF2 :: tp, ahead_left (roll, 2.18 m): a standing foot slides 0.000 m in a tick at most
  [PASS] DF6 :: tp, ahead_left (roll, 2.18 m): 360 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [PASS] DF3 :: tp, ahead_left (roll, 2.18 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: tp, back_right (roll, 2.18 m): the lowest sole -0.019 m, the head's joint 0.14
  [PASS] DF2 :: tp, back_right (roll, 2.18 m): a standing foot slides 0.000 m in a tick at most
  [PASS] DF6 :: tp, back_right (roll, 2.18 m): 360 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [PASS] DF3 :: tp, back_right (roll, 2.18 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: fp, left (step, 0.86 m): the lowest sole -0.016 m, the head's joint 1.08
  [PASS] DF2 :: fp, left (step, 0.86 m): a standing foot slides 0.015 m in a tick at most
  [PASS] DF3 :: fp, left (step, 0.86 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: fp, right (step, 0.86 m): the lowest sole -0.016 m, the head's joint 1.08
  [PASS] DF2 :: fp, right (step, 0.86 m): a standing foot slides 0.009 m in a tick at most
  [PASS] DF3 :: fp, right (step, 0.86 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: fp, ahead (step, 0.86 m): the lowest sole -0.016 m, the head's joint 1.08
  [PASS] DF2 :: fp, ahead (step, 0.86 m): a standing foot slides 0.015 m in a tick at most
  [PASS] DF3 :: fp, ahead (step, 0.86 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: fp, back (step, 0.86 m): the lowest sole -0.017 m, the head's joint 1.08
  [PASS] DF2 :: fp, back (step, 0.86 m): a standing foot slides 0.009 m in a tick at most
  [PASS] DF3 :: fp, back (step, 0.86 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: fp, ahead_left (step, 0.86 m): the lowest sole -0.016 m, the head's joint 1.08
  [PASS] DF2 :: fp, ahead_left (step, 0.86 m): a standing foot slides 0.017 m in a tick at most
  [PASS] DF3 :: fp, ahead_left (step, 0.86 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: fp, back_right (step, 0.86 m): the lowest sole -0.017 m, the head's joint 1.08
  [PASS] DF2 :: fp, back_right (step, 0.86 m): a standing foot slides 0.010 m in a tick at most
  [PASS] DF3 :: fp, back_right (step, 0.86 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: no table, left (hop, 1.35 m): the lowest sole -0.021 m, the head's joint 0.99
  [PASS] DF2 :: no table, left (hop, 1.35 m): a standing foot slides 0.012 m in a tick at most
  [PASS] DF3 :: no table, left (hop, 1.35 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: no table, right (hop, 1.35 m): the lowest sole -0.020 m, the head's joint 0.99
  [PASS] DF2 :: no table, right (hop, 1.35 m): a standing foot slides 0.012 m in a tick at most
  [PASS] DF3 :: no table, right (hop, 1.35 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: no table, ahead (hop, 1.35 m): the lowest sole -0.020 m, the head's joint 1.00
  [PASS] DF2 :: no table, ahead (hop, 1.35 m): a standing foot slides 0.013 m in a tick at most
  [PASS] DF3 :: no table, ahead (hop, 1.35 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: no table, back (hop, 1.35 m): the lowest sole -0.022 m, the head's joint 1.00
  [PASS] DF2 :: no table, back (hop, 1.35 m): a standing foot slides 0.011 m in a tick at most
  [PASS] DF3 :: no table, back (hop, 1.35 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: no table, ahead_left (hop, 1.35 m): the lowest sole -0.019 m, the head's joint 1.00
  [PASS] DF2 :: no table, ahead_left (hop, 1.35 m): a standing foot slides 0.014 m in a tick at most
  [PASS] DF3 :: no table, ahead_left (hop, 1.35 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF1 :: no table, back_right (hop, 1.35 m): the lowest sole -0.021 m, the head's joint 0.99
  [PASS] DF2 :: no table, back_right (hop, 1.35 m): a standing foot slides 0.013 m in a tick at most
  [PASS] DF3 :: no table, back_right (hop, 1.35 m): at the end a foot is 0.22 m from the middle of him
  [PASS] DF7 :: a shirt: 2.46 m in 0.57 s; plate: 1.75 m in 0.83 s
  [PASS] DF7 :: untouchable 0.28 s and 0.28 s, by the table 0.30
  [PASS] DF7 :: eyes on one foe, light, left: quick, 1.54 m, lowest sole -0.020, slides 0.016, ends 0.22
  [PASS] DF7 :: eyes on one foe, light, right: quick, 1.54 m, lowest sole -0.019, slides 0.017, ends 0.22
  [PASS] DF7 :: eyes on one foe, light, ahead: quick, 1.15 m, lowest sole -0.018, slides 0.020, ends 0.22
  [PASS] DF7 :: eyes on one foe, light, back: quick, 1.54 m, lowest sole -0.022, slides 0.012, ends 0.22
  [PASS] DF7 :: eyes on one foe, light, ahead_left: quick, 1.15 m, lowest sole -0.018, slides 0.020, ends 0.22
  [PASS] DF7 :: eyes on one foe, light, back_right: quick, 1.54 m, lowest sole -0.021, slides 0.017, ends 0.22
  [PASS] DF7 :: in plate he rolls then too
  [PASS] DF4 :: against a wall 0.7 m off: a foot -0.12 m past its face
  [PASS] DF5 :: planted, without the steps the lowest sole is -0.068 m
DODGE FEET: PASS (71 of 71)
```
