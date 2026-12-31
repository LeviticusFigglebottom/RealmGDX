# Result 1231_193103_weapons-p5f_gt8 (FINAL, 21:00 UTC, by GT8)
- branch: claude/prod-weapons-p4@a807e7a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 0 | 71 | 0 | 0 |
| test_bow_on_his_back | **FAIL** | 2 | 260 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 169 | 0 | 0 |
| test_gear_between_ticks | PASS | 0 | 78 | 0 | 0 |
| test_gear_on_back | **FAIL** | 1 | 184 | 0 | 0 |
| test_shot_as_drawn | PASS | 0 | 295 | 0 | 1 |

**test_arms_worn** (rc=0, 71 s)
```
```

**test_bow_on_his_back** (rc=2, 260 s)
```
  [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him)
  [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow)
(tail)
       planted, the knife held, the longbow hung on him: 33 degrees astray
       planted, the knife held, the shortbow hung on him: 32 degrees astray
  [PASS] BB2 the knife: he stands as with nothing hung on him, at most 0.8 degrees elsewhere (torso, with the longbow)
  [PASS] BB3 planted, the first bow found on him: astray in 11 holds
  [PASS] BB5 the left arm was let off for a hilt at his hip in 2 of 56 looks, a quarter at most
BOW ON HIS BACK: 20 of 22
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_every_script_loads** (rc=0, 169 s)
```
```

**test_gear_between_ticks** (rc=0, 78 s)
```
```

**test_gear_on_back** (rc=1, 184 s)
```
  [FAIL] GB2 :: crossbow, sit, stow_back recurve_bow: its middle 12.3 cm off (tick 30), socket (0.0, 0.31, 0.04)
  [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
  [FAIL] GB1 :: crossbow_and_kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
  [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
  [FAIL] GB1 :: crossbow_and_kite_cloak, gallop, stow_hip arming_sword: 8.5 cm off at the nearest (tick 95)
  [FAIL] GB1 :: kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
  [FAIL] GB1 :: kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
  [FAIL] GB1 :: kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
  [FAIL] GB1 :: kite_cloak, gallop, stow_hip arming_sword: 8.5 cm off at the nearest (tick 95)
  [FAIL] GB1 :: heater_cloak, sneak, stow_hip arming_sword: 8.3 cm off at the nearest (tick 130)
  [FAIL] GB1 :: heater_cloak, halt, stow_hip arming_sword: 9.8 cm off at the nearest (tick 140)
  [FAIL] GB1 :: heater_cloak, trot, stow_hip arming_sword: 10.3 cm off at the nearest (tick 50)
  [FAIL] GB1 :: heater_cloak, gallop, stow_hip arming_sword: 10.0 cm off at the nearest (tick 95)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03)
  [FAIL] GB1 :: dane, back, stow_back great_dane_axe: 6.3 cm off at the nearest (tick 20)
  [FAIL] GB1 :: dane, swim, stow_back great_dane_axe: 8.2 cm off at the nearest (tick 120)
  [FAIL] GB1 :: halberd, stand, stow_back halberd: 11.3 cm off at the nearest (tick 0)
  [FAIL] GB1 :: halberd, walk, stow_back halberd: 10.5 cm off at the nearest (tick 110)
  [FAIL] GB1 :: halberd, run, stow_back halberd: 6.4 cm off at the nearest (tick 35)
  [FAIL] GB1 :: halberd, sprint, stow_back halberd: 6.2 cm off at the nearest (tick 105)
  [FAIL] GB1 :: halberd, back, stow_back halberd: 10.0 cm off at the nearest (tick 65)
  [FAIL] GB1 :: halberd, crouch, stow_back halberd: 7.9 cm off at the nearest (tick 0)
  [FAIL] GB1 :: halberd, swim, stow_back halberd: 12.9 cm off at the nearest (tick 125)
  [FAIL] GB1 :: halberd, halt, stow_back halberd: 6.3 cm off at the nearest (tick 10)
  [FAIL] GB2 :: spear_heater, walk, shield_back heater_shield: its middle 14.6 cm off (tick 110), socket (0.0, 0.0, -0.04)
  [FAIL] GB2 :: spear_heater, run, stow_back ash_spear: its middle 18.8 cm off (tick 0), socket (0.0, 0.0, -0.12)
  [FAIL] GB2 :: spear_heater, run, shield_back heater_shield: its middle 24.6 cm off (tick 0), socket (0.0, 0.0, -0.12)
  [FAIL] GB4 :: spear_heater, run, shield_back heater_shield: its middle 26.5 cm from his back
  [FAIL] GB2 :: spear_heater, back, shield_back heater_shield: its middle 14.6 cm off (tick 0), socket (0.0, 0.0, -0.04)
  [FAIL] GB1 :: spear_heater, swim, stow_back ash_spear: 7.7 cm off at the nearest (tick 125)
  [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 14.4 cm off (tick 120), socket (0.0, 0.0, -0.04)
  [FAIL] GB1 :: bow_short, sit, stow_back recurve_bow: 6.8 cm off at the nearest (tick 40)
  [FAIL] GB2 :: bow_short, sit, stow_back recurve_bow: its middle 18.7 cm off (tick 10), socket (0.0, 0.27, 0.04)
  [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 16.3 cm off (tick 100), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 21.0 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 24.4 cm from his back
  [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 15.2 cm off (tick 15), socket (0.0, 0.0, -0.01)
  [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 16.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.6 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, sit, arms_back recurve_bow: its middle 15.3 cm off (tick 15), socket (0.0, 0.26, 0.04)
  [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 25.0 cm off (tick 10), socket (0.33, -0.03, 0.04)
  [FAIL] GB4 :: bow_and_kite, sit, shield_back kite_shield: its middle 27.8 cm from his back
  [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 14.6 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 16.2 cm off (tick 120), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 15.4 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 14.7 cm off (tick 20), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 15.1 cm off (tick 295), socket (0.0, 0.0, 0.0)
  [FAIL] GB1 :: dane_and_heater, stand, arms_back great_dane_axe: 6.2 cm off at the nearest (tick 0)
  [FAIL] GB1 :: dane_and_heater, back, arms_back great_dane_axe: 6.3 cm off at the nearest (tick 20)
  [FAIL] GB1 :: dane_and_heater, swim, arms_back great_dane_axe: 8.2 cm off at the nearest (tick 120)
```

**test_shot_as_drawn** (rc=0, 295 s)
```
```

**Taken by GT8, 19:34 UTC: test_gear_on_back, test_gear_between_ticks, test_bow_on_his_back, test_shot_as_drawn, test_arms_worn, test_every_script_loads.** What is not named here is free.

**test_bow_on_his_back: the new line does nothing for this row.** The shortbow with the crossbow behind him stands at BB1 4.7 and BB2 6.2 degrees (upper_arm_r), the same numbers to the digit as on 261547bb and on fab4e31a8e. So either `_string_w` is 0 (or late) in this hold when the push from the back is worked out, or the 6 degrees come from another place than `want *= 1.0 - _string_w` (voxel_rig.gd 1938). Not probed. All other bows and arms of the suite are green.

**test_gear_between_ticks: green now** (8 red on 261547bb): carries_anew cured "dressed anew" and "seen through his own eyes and back".

**test_gear_on_back: 55 of 975 red, the very same 55 rows as on 261547bb** (974 checks there; no row more, no row less). The two commits between did not touch any of them; what is left is told by outfit in RES_1231_184211_weapons-p5d_gt8.

