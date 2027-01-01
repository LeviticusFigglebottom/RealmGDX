# Result 0101_013000_weapons-slants-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-gear-slants @ 92d34202; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_sit_slants, 01:32 UTC. **What is not named here is free.**

**By turn (every line is below):**

| turn | rows | red | worst GB1, cm | worst GB2, cm | worst GB4, cm |
|---|---|---|---|---|---|
| -0.80/1.15 | 18 | 5 | 0.0 | 25.2 | 30.7 |
| -1.00/1.15 | 19 | 6 | 6.6 | 28.3 | 32.9 |
| -1.20/1.15 | 19 | 6 | 10.2 | 33.9 | 37.9 |
| -1.40/1.15 | 18 | 5 | 0.0 | 26.1 | 27.7 |
| -0.80/-1.15 | 9 | 4 | 0.0 | 34.8 | 41.8 |
| -0.80/-0.80 | 10 | 5 | 6.0 | 45.6 | 51.9 |
| -1.10/-1.10 | 9 | 4 | 0.0 | 42.0 | 47.8 |
| -1.10/-1.40 | 9 | 4 | 0.0 | 30.5 | 34.6 |
| -1.30/-1.30 | 9 | 4 | 0.0 | 35.1 | 40.6 |

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_sit_slants [--fixed-fps 60] | 92d34202 | **FAIL** rc=1 | 68 | 3.6 | 0 |

**probe_sit_slants [--fixed-fps 60]** @ 92d34202 (rc=1, 68 s)
```
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 6.3 cm off (tick 35), socket (0.04, 0.31, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.0 cm off (tick 125), socket (0.02, 0.17, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_plain, stand, stow_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_plain, sit, stow_back recurve_bow: its middle 9.5 cm off (tick 35), socket (0.05, 0.34, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_plain, sneak, stow_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_cloak, stand, stow_back recurve_bow: its middle 3.7 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_cloak, sit, stow_back recurve_bow: its middle 8.8 cm off (tick 15), socket (0.04, 0.23, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_cloak, sneak, stow_back recurve_bow: its middle 3.6 cm off (tick 40), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 9.5 cm off (tick 35), socket (0.05, 0.34, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 25.2 cm off (tick 60), socket (0.37, 0.16, 0.04)
  [FAIL] SLANT -0.80/1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 30.7 cm from his back
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 7.8 cm off (tick 50), socket (0.02, 0.22, 0.04)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.1 cm off (tick 90), socket (0.03, 0.17, 0.03)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_plain, stand, stow_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_plain, sit, stow_back recurve_bow: its middle 7.1 cm off (tick 35), socket (0.04, 0.25, 0.04)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_plain, sneak, stow_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_cloak, stand, stow_back recurve_bow: its middle 3.7 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_cloak, sit, stow_back recurve_bow: its middle 8.5 cm off (tick 30), socket (0.01, 0.23, 0.04)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_cloak, sneak, stow_back recurve_bow: its middle 3.6 cm off (tick 40), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 7.1 cm off (tick 35), socket (0.04, 0.25, 0.04)
  [FAIL] SLANT -1.00/1.15 GB1 RED :: bow_and_kite, sit, shield_back kite_shield: 6.6 cm off at the nearest (tick 20)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 28.3 cm off (tick 25), socket (0.37, 0.12, 0.03)
  [FAIL] SLANT -1.00/1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 32.9 cm from his back
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 7.4 cm off (tick 10), socket (0.01, 0.07, -0.02)
  [FAIL] SLANT -1.20/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.5 cm off (tick 140), socket (0.02, 0.15, 0.03)
```

probe_sit_slants [--fixed-fps 60] @ 92d34202, lines asked for:
```
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 6.3 cm off (tick 35), socket (0.04, 0.31, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.0 cm off (tick 125), socket (0.02, 0.17, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_plain, stand, stow_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_plain, sit, stow_back recurve_bow: its middle 9.5 cm off (tick 35), socket (0.05, 0.34, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_plain, sneak, stow_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_cloak, stand, stow_back recurve_bow: its middle 3.7 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_cloak, sit, stow_back recurve_bow: its middle 8.8 cm off (tick 15), socket (0.04, 0.23, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_cloak, sneak, stow_back recurve_bow: its middle 3.6 cm off (tick 40), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 9.5 cm off (tick 35), socket (0.05, 0.34, 0.04)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 25.2 cm off (tick 60), socket (0.37, 0.16, 0.04)
  [FAIL] SLANT -0.80/1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 30.7 cm from his back
  [FAIL] SLANT -0.80/1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 7.8 cm off (tick 50), socket (0.02, 0.22, 0.04)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.1 cm off (tick 90), socket (0.03, 0.17, 0.03)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_plain, stand, stow_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_plain, sit, stow_back recurve_bow: its middle 7.1 cm off (tick 35), socket (0.04, 0.25, 0.04)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_plain, sneak, stow_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_cloak, stand, stow_back recurve_bow: its middle 3.7 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_cloak, sit, stow_back recurve_bow: its middle 8.5 cm off (tick 30), socket (0.01, 0.23, 0.04)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_cloak, sneak, stow_back recurve_bow: its middle 3.6 cm off (tick 40), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 7.1 cm off (tick 35), socket (0.04, 0.25, 0.04)
  [FAIL] SLANT -1.00/1.15 GB1 RED :: bow_and_kite, sit, shield_back kite_shield: 6.6 cm off at the nearest (tick 20)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 28.3 cm off (tick 25), socket (0.37, 0.12, 0.03)
  [FAIL] SLANT -1.00/1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 32.9 cm from his back
  [FAIL] SLANT -1.00/1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.00/1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 7.4 cm off (tick 10), socket (0.01, 0.07, -0.02)
  [FAIL] SLANT -1.20/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.5 cm off (tick 140), socket (0.02, 0.15, 0.03)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_plain, stand, stow_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_plain, sit, stow_back recurve_bow: its middle 7.0 cm off (tick 30), socket (0.01, 0.13, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_plain, sneak, stow_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_cloak, stand, stow_back recurve_bow: its middle 3.7 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_cloak, sit, stow_back recurve_bow: its middle 5.8 cm off (tick 135), socket (-0.02, 0.15, 0.04)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_cloak, sneak, stow_back recurve_bow: its middle 3.6 cm off (tick 40), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 7.0 cm off (tick 30), socket (0.01, 0.13, 0.0)
  [FAIL] SLANT -1.20/1.15 GB1 RED :: bow_and_kite, sit, shield_back kite_shield: 10.2 cm off at the nearest (tick 30)
  [FAIL] SLANT -1.20/1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 33.9 cm off (tick 30), socket (0.37, 0.15, 0.0)
  [FAIL] SLANT -1.20/1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 37.9 cm from his back
  [FAIL] SLANT -1.20/1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.20/1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_short, stand, stow_back recurve_bow: its middle 6.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_short, sit, stow_back recurve_bow: its middle 6.2 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB2 RED :: bow_short, sneak, stow_back recurve_bow: its middle 14.5 cm off (tick 100), socket (0.02, 0.15, 0.03)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_plain, stand, stow_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_plain, sit, stow_back recurve_bow: its middle 4.5 cm off (tick 35), socket (-0.02, 0.02, -0.02)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_plain, sneak, stow_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_cloak, stand, stow_back recurve_bow: its middle 3.7 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_cloak, sit, stow_back recurve_bow: its middle 3.6 cm off (tick 20), socket (-0.06, -0.04, -0.01)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_cloak, sneak, stow_back recurve_bow: its middle 3.6 cm off (tick 40), socket (0.0, 0.0, -0.01)
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 4.5 cm off (tick 35), socket (-0.02, 0.02, -0.02)
  [FAIL] SLANT -1.40/1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 26.1 cm off (tick 105), socket (0.37, 0.16, -0.02)
  [FAIL] SLANT -1.40/1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 27.7 cm from his back
  [FAIL] SLANT -1.40/1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.40/1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -0.80/-1.15 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-1.15 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-1.15 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -0.80/-1.15 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 9.5 cm off (tick 35), socket (0.05, 0.34, 0.04)
  [FAIL] SLANT -0.80/-1.15 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 34.8 cm off (tick 20), socket (-0.37, 0.32, 0.04)
  [FAIL] SLANT -0.80/-1.15 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 41.8 cm from his back
  [FAIL] SLANT -0.80/-1.15 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-1.15 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-1.15 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -0.80/-0.80 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-0.80 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-0.80 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -0.80/-0.80 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 9.5 cm off (tick 35), socket (0.05, 0.34, 0.04)
  [FAIL] SLANT -0.80/-0.80 GB1 RED :: bow_and_kite, sit, shield_back kite_shield: 6.0 cm off at the nearest (tick 20)
  [FAIL] SLANT -0.80/-0.80 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 45.6 cm off (tick 20), socket (-0.29, 0.48, 0.04)
  [FAIL] SLANT -0.80/-0.80 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 51.9 cm from his back
  [FAIL] SLANT -0.80/-0.80 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-0.80 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -0.80/-0.80 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.10/-1.10 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.10 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.10 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.10/-1.10 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 6.2 cm off (tick 15), socket (0.04, 0.11, -0.01)
  [FAIL] SLANT -1.10/-1.10 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 42.0 cm off (tick 20), socket (-0.36, 0.35, 0.02)
  [FAIL] SLANT -1.10/-1.10 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 47.8 cm from his back
  [FAIL] SLANT -1.10/-1.10 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.10 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.10 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.10/-1.40 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.40 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.40 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.10/-1.40 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 6.2 cm off (tick 15), socket (0.04, 0.11, -0.01)
  [FAIL] SLANT -1.10/-1.40 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 30.5 cm off (tick 20), socket (-0.4, 0.15, 0.02)
  [FAIL] SLANT -1.10/-1.40 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 34.6 cm from his back
  [FAIL] SLANT -1.10/-1.40 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.40 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.10/-1.40 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
  [FAIL] SLANT -1.30/-1.30 GB2 ok :: bow_and_kite, stand, arms_back recurve_bow: its middle 3.5 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.30/-1.30 GB2 RED :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.30/-1.30 GB4 ok :: bow_and_kite, stand, shield_back kite_shield: its middle 17.5 cm from his back
  [FAIL] SLANT -1.30/-1.30 GB2 ok :: bow_and_kite, sit, arms_back recurve_bow: its middle 4.1 cm off (tick 10), socket (0.04, 0.18, -0.01)
  [FAIL] SLANT -1.30/-1.30 GB2 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 35.1 cm off (tick 30), socket (-0.39, 0.29, 0.01)
  [FAIL] SLANT -1.30/-1.30 GB4 RED :: bow_and_kite, sit, shield_back kite_shield: its middle 40.6 cm from his back
  [FAIL] SLANT -1.30/-1.30 GB2 ok :: bow_and_kite, sneak, arms_back recurve_bow: its middle 2.7 cm off (tick 40), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.30/-1.30 GB2 RED :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] SLANT -1.30/-1.30 GB4 ok :: bow_and_kite, sneak, shield_back kite_shield: its middle 16.1 cm from his back
```
