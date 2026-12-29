# Result 1229_202626_motion-ease8e_gt4 (final)
- branch: claude/prod-motion-r29; run on 8e1d793f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**On 8e1d793f only the two old rows are red** (small: ride arms_hip and ride stow_hip, 6.0 cm off him; the same on 86ae59887d). The longsword's elbow rows are green here, so the four reds of 29dd8411 came with one of the two commits after this one: 3a77626586 (two hands on the great weapons) or 29dd8411c9. Import cache taken from 29dd8411: only scripts differ.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_at_ease | --fixed-fps 60 | RED (exit 1) | 386 | 3.2 | 0 | - | 8e1d793f |

test_at_ease, the failing lines:
```
  [FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
  [FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
```
