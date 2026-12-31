# Result 1231_185606_motion-roll-p4_gt5 (final, 19:14 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-31 19:02 UTC
- branch: claude/prod-motion-roll-p4 @ 12b71c79; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_rig | PASS | 90 | 3.3 | 0 | 0 |
| test_dodge_feet | **red** (exit 3) | 120 | 3.3 | 0 | 0 |
| test_combat_profiles | PASS | 54 | 3.3 | 0 | 0 |
| test_every_script_loads | PASS | 206 | 3.3 | 0 | 0 |
| test_pressed_home | PASS | 57 | 3.3 | 0 | 0 |
| test_guard_held | PASS | 59 | 3.3 | 0 | 0 |



### test_dodge_feet: failing lines
```
  [FAIL] DF6 :: tp, left (roll, 2.18 m): 547 degrees round, at most 0.000 m of air under him, turned by 0 at the end
  [FAIL] DF7 :: eyes on one foe, light, ahead: quick, 1.54 m, lowest sole -0.018, slides 0.025, ends 0.22
  [FAIL] DF7 :: eyes on one foe, light, ahead_left: quick, 1.54 m, lowest sole -0.018, slides 0.024, ends 0.22
DODGE FEET: FAIL (68 of 71)
```
