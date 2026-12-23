# Result 1223_185257_motion-shoulder (final, 19:07 UTC, by GT3)
- branch: claude/prod-motion-shoulder @ 6ad0a66d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**6ad0a66d: the row you mended is green (small, crossbow, drawing while standing: 12.9 cm, 14.9 before), but another one is red now, 1219 of 1220:**

```
robe, crossbow : stand, he puts away: the right hand does not jump -- 14.7 cm in a tick (tick 152, reach 0.55)
```

The same tick on f68ea6ab was 13.0 cm for robe. The others went down there: small 13.3 to 12.0, tall and plate 12.6 to 11.1. So the softer start has moved the way back for the robe only; the five other suites are green. A second run gives the same row. Its trace (DRAW_TRACE=1), the robe standing, right hand seen from the trunk, all ticks over 9 cm:

```
tick 131 reach 0.20 ready_w 0.00 full 1.00: (-0.376, 0.324, -0.017) -> (-0.317, 0.344, -0.100)
tick 144 reach 0.42 ready_w 0.00 full 0.47: (-0.316, 0.343, -0.102) -> (-0.375, 0.321, -0.022)
tick 152 reach 0.55 ready_w 0.00 full 0.00: (-0.302, -0.042, 0.161) -> (-0.270, -0.127, 0.045)   14.7 cm
tick 153 reach 0.57 ready_w 0.00 full 0.00: (-0.270, -0.127, 0.045) -> (-0.226, -0.209, -0.002)
```

The far step is the first tick shown with the full pose at 0.00: the hand comes down and back past the robe, 11.6 cm of the 14.7 backwards. The others stay under 14 cm there (tick 153).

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
