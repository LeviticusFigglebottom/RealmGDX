# Result 0101_081921_weapons-deep-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p4 @ 18945d44; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_deep_plant, test_gear_on_back, table_gear_on_back, 08:21 UTC. **What is not named here is free.**

**probe_deep_plant on 18945d44: GB6 sees the fault, as it should.** With the long arms hung as before (12 degrees) it is red for the halberd at a run and at a sprint and for the spear with heater at a sprint, each "6.0 cm under his skin". The spear at a RUN is not red by GB6.
Beside it two rows of GB1 say "**inf** cm off at the nearest" for the halberd (known 6.4 and 6.2): with the planted slant the rule finds nothing of him near it at all at some tick, so the number is no measure. And GB2, the heater over the spear at a run: 12.8 cm, less than the 24.6 known.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_deep_plant [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 36 | 3.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 54 | 3.6 | 0 |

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

**test_gear_on_back [--fixed-fps 60]** @ 18945d44 (rc=1, 54 s)
```
  [FAIL] GB6 :: crossbow_and_heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] GB6 :: heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB6 :: heater, gallop, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 6.0 cm under his skin (tick 115)
GEAR ON BACK: 148 checks, 5 failed
```
