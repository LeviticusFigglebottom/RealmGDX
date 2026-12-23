# Result 1223_185257_motion-shoulder (final, 19:07 UTC, by GT3)
- branch: claude/prod-motion-shoulder @ 6ad0a66d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**6ad0a66d: the row you mended is green (small, crossbow, drawing while standing: 12.9 cm, 14.9 before), but another one is red now, 1219 of 1220:**

```
robe, crossbow : stand, he puts away: the right hand does not jump -- 14.7 cm in a tick (tick 152, reach 0.55)
```

The same tick on f68ea6ab was 13.0 cm for robe. The others went down there: small 13.3 to 12.0, tall and plate 12.6 to 11.1. So the softer start has moved the way back for the robe only; the five other suites are green. A second run with DRAW_TRACE=1 follows.

5 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arm_clear | PASS | 22 | 0.3 | 3 |
| test_arms_worn | PASS | 4 | 0.2 | 3 |
| test_at_ease | **red** | 232 | 2.0 | 3 |
| test_at_ease.traced | **red** | 243 | 2.0 | 3 |
| test_hand_grip | PASS | 22 | 0.3 | 3 |
| test_shoulder_attach | PASS | 9 | 0.3 | 3 |
| test_weapon_fit | PASS | 25 | 0.3 | 3 |

test_at_ease:
```
  [FAIL] robe, crossbow : stand, he puts away: the right hand does not jump -- 14.7 cm in a tick (tick 152, reach 0.55)
```

test_at_ease.traced:
```
  [FAIL] robe, crossbow : stand, he puts away: the right hand does not jump -- 14.7 cm in a tick (tick 152, reach 0.55)
```
