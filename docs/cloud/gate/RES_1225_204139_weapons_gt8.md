# Result 1225_204139_weapons_gt8 (final, 21:03 UTC, by GT8)
- branch: claude/prod-weapons-ride@b985ed15; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | PASS | 0 | 498 | 0 | 0 |
| test_cloak_rides | **FAIL** | 4 | 285 | 0 | 1 |

**test_cloak_falls** (rc=0, 498 s)
```
```

**test_cloak_rides** (rc=4, 285 s)
```
  [FAIL] CR1 halted: hem 0.53 m wide, its edges 4.60 m lower than its middle, 23.6 cm into her, 5.6 cm off his back, -0.03 m over her croup (his shoulders' cloth 0.45 m)
  [FAIL] CR2 at the trot (7.4 m/s): at least 0.53 m wide, hem +0.58 m over her croup (0.38 to 0.71), 43.0 cm off his back, 0.0 cm into her, 120 mm in a tick
  [FAIL] CR5 planted, no air: at the gallop the hem is at +0.32 m, halted -0.03
  [FAIL] CR3 up and down: at least 0.45 m wide, 38.0 cm off his back at most, 302 mm in a tick
```

**Taken by GT8, 20:44 UTC: test_cloak_rides, test_cloak_falls, test_getting_on, test_getting_down, test_ride_pose, test_every_script_loads.** What is not named here is not mine.

**test_cloak_rides red in CR1, CR2, CR3 and CR5; test_cloak_falls green.** The CR rows whole:
```
  [PASS] CR0 his near body is there, and the cloak on it
  [FAIL] CR1 halted: hem 0.53 m wide, its edges 4.60 m lower than its middle, 23.6 cm into her, 5.6 cm off his back, -0.03 m over her croup (his shoulders' cloth 0.45 m)
  [FAIL] CR2 at the trot (7.4 m/s): at least 0.53 m wide, hem +0.58 m over her croup (0.38 to 0.71), 43.0 cm off his back, 0.0 cm into her, 120 mm in a tick
  [PASS] CR2 at the gallop (10.8 m/s): at least 0.53 m wide, hem +0.82 m (0.61 to 1.14), 42.1 cm off his back, 38 mm in a tick
  [FAIL] CR5 planted, no air: at the gallop the hem is at +0.32 m, halted -0.03
  [FAIL] CR3 up and down: at least 0.45 m wide, 38.0 cm off his back at most, 302 mm in a tick
  [PASS] CR4 he sits at tick 83, the cloth lies on her at tick 111
  [PASS] CR5 planted, no horse under it: hem 0.53 m wide, its edges 4.57 m lower than its middle, 23.8 cm into her, 0.7 cm off his back, -0.06 m over her croup
```

**FREE: test_getting_on, test_getting_down, test_ride_pose, test_every_script_loads, not begun by GT8:** the last merge goes first.

