# Result 0101_081921_weapons-deep-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-p4 @ 18945d44; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_deep_plant, test_gear_on_back, table_gear_on_back, 08:21 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_deep_plant [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 36 | 3.6 | 0 |

**probe_deep_plant [--fixed-fps 60]** @ 18945d44 (rc=1, 36 s)
```
  [FAIL] NEW GB6 :: halberd, run, stow_back halberd: 6.0 cm under his skin (tick 20)
  [FAIL] GB1 :: halberd, run, stow_back halberd: inf cm off at the nearest (tick 135) (known: 6.4, before 6.4)
  [FAIL] NEW GB6 :: halberd, sprint, stow_back halberd: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: halberd, sprint, stow_back halberd: inf cm off at the nearest (tick 10) (known: 6.2, before 6.2)
  [FAIL] GB2 :: spear_heater, run, shield_back heater_shield: its middle 12.8 cm off (tick 140), socket (0.0, 0.0, -0.03) (known: 24.6, before 24.6)
  [FAIL] NEW GB6 :: spear_heater, sprint, stow_back ash_spear: 6.0 cm under his skin (tick 85)
GEAR ON BACK: 20 checks, 6 failed
```

probe_deep_plant [--fixed-fps 60] @ 18945d44, lines asked for:
```
  [FAIL] NEW GB6 :: halberd, run, stow_back halberd: 6.0 cm under his skin (tick 20)
  [FAIL] GB1 :: halberd, run, stow_back halberd: inf cm off at the nearest (tick 135) (known: 6.4, before 6.4)
  [FAIL] NEW GB6 :: halberd, sprint, stow_back halberd: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: halberd, sprint, stow_back halberd: inf cm off at the nearest (tick 10) (known: 6.2, before 6.2)
  [FAIL] GB2 :: spear_heater, run, shield_back heater_shield: its middle 12.8 cm off (tick 140), socket (0.0, 0.0, -0.03) (known: 24.6, before 24.6)
  [FAIL] NEW GB6 :: spear_heater, sprint, stow_back ash_spear: 6.0 cm under his skin (tick 85)
GEAR ON BACK: 20 checks, 6 failed
```
