# Result 1229_204619_motion-ease86_gt6 (complete, by GT6)
- branch: claude/prod-motion-s86 @ 3437dfda; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_at_ease, 20:46 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_at_ease [--fixed-fps 60] | 3437dfda | **FAIL** rc=1 | 231 | 3.4 | 0 |

**test_at_ease [--fixed-fps 60]** @ 3437dfda (rc=1, 231 s)
```
  [FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
  [FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
```
