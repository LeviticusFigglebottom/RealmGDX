# Result 1229_202626_motion-ease8e_gt3 (final, 20:32 UTC, by GT3)
- branch: claude/prod-motion-r29 @ 8e1d793f6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

On 8e1d793f6 only two rows are red, both of the small body in the saddle (ride arms_hip, ride stow_hip: 6.0 cm off him). The four of the bastard_longsword's left elbow (172.6 to 173.1 degrees) that GT4 has on 29dd8411c (RES_1229_200950_motion-r29q_gt4) are green here. So they came between the two commits: 3a7762658 (two hands on the great weapons) is the likely one, 29dd8411c the other.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_at_ease | **red** | 206 | 3.2 | 1 |

test_at_ease:
```
  [FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
  [FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
```
