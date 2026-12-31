# Result 1231_200226_motion-roll4-p4_gt5 (final, 20:31 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-31 20:03 UTC
- branch: claude/prod-motion-roll-p4 @ aaebddb3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_dodge_feet | PASS | 103 | 3.3 | 0 | 0 |
| test_roll_held | PASS | 157 | 3.3 | 0 | 0 |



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

### test_roll_held: 15 lines
```
  [PASS] [RH1] arming_sword: 15 presses from the blow landing on, 15 rolls; the longest waited 0.35 s
  [PASS] [RH1] great_dane_axe: 23 presses from the blow landing on, 23 rolls; the longest waited 0.62 s
  [PASS] [RH1] ash_spear: 18 presses from the blow landing on, 18 rolls; the longest waited 0.43 s
  [PASS] [RH1] rondel_dagger: 10 presses from the blow landing on, 10 rolls; the longest waited 0.18 s
  [PASS] [RH1] spell_staff: 12 presses from the blow landing on, 12 rolls; the longest waited 0.40 s
  [PASS] [RH1] bastard_longsword: 19 presses from the blow landing on, 19 rolls; the longest waited 0.48 s
  [PASS] [PLANT] as it was 76 of these presses did nothing
  [PASS] [RH2] pressed going left, the keys to the right when he may: he goes 1.00 to the right
  [PASS] [RH3] a blow waits, then the roll is pressed: 1 roll, 0 further blows
  [PASS] [RH3] a roll waits, then a blow is pressed: 0 rolls, 1 further blow
  [PASS] [RH4] thrown down while the roll waits: 0 rolls, [[&"down", 0.03333333333333]]
  [PASS] [RH4] a page while the roll waits: 0 rolls, [[&"page", 0.03333333333333]]
  [PASS] [RH5] 2 breath left: 0 rolls, the gasp 1 times, [[&"breath", 0.0]]
  [PASS] [RH6] presses that did nothing, too early: 45 of 104 as it was, 1 of 104 now; rolls 32, 53
ROLL_HELD_SUMMARY: passed=14 failed=0
```
