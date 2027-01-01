# Result 1231_234952_weapons-whole-p4_gt8 (FINAL, 00:50 UTC, by GT8)
- branch: claude/prod-weapons-gear-whole@927d8ee8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| table_gear_on_back | **FAIL** | 1 | 200 | 0 | 0 |

**table_gear_on_back** (rc=1, 200 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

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
  [FAIL] GB2 :: bow_short, sneak, stow_back recurve_bow: its middle 13.8 cm off (tick 20), socket (0.02, 0.16, 0.04)
  [FAIL] GB2 :: bow_short, sit, stow_back recurve_bow: its middle 13.3 cm off (tick 5), socket (0.02, 0.16, 0.04)
  [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 15.9 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 16.3 cm off (tick 100), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 21.0 cm off (tick 0), socket (0.0, 0.0, -0.01)
  [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 24.4 cm from his back
  [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 15.2 cm off (tick 15), socket (0.0, 0.0, -0.01)
  [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 16.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 14.7 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 14.6 cm off (tick 0), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 25.2 cm off (tick 65), socket (0.37, 0.16, 0.04)
  [FAIL] GB4 :: bow_and_kite, sit, shield_back kite_shield: its middle 30.7 cm from his back
  [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 14.6 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 16.2 cm off (tick 120), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 15.4 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 14.7 cm off (tick 20), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 15.1 cm off (tick 295), socket (0.0, 0.0, 0.0)
  [FAIL] GB1 :: dane_and_heater, stand, arms_back great_dane_axe: 6.2 cm off at the nearest (tick 0)
  [FAIL] GB1 :: dane_and_heater, back, arms_back great_dane_axe: 6.3 cm off at the nearest (tick 20)
  [FAIL] GB1 :: dane_and_heater, swim, arms_back great_dane_axe: 8.2 cm off at the nearest (tick 120)
GEAR ON BACK: 975 checks, 53 failed
```

**Taken by GT8, 00:06 UTC: table_gear_on_back.** What is not named here is free.

**The whole table on 927d8ee8: 53 of 975 red; 55 of 975 on a807e7a7.** The rows that differ between the two (< before, > now), all others are the same to the millimetre:
```
1d0
<   [FAIL] GB1 :: bow_short, sit, stow_back recurve_bow: 6.8 cm off at the nearest (tick 40)
34,35c33
<   [FAIL] GB2 :: bow_and_kite, sit, arms_back recurve_bow: its middle 15.3 cm off (tick 15), socket (0.0, 0.26, 0.04)
<   [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 25.0 cm off (tick 10), socket (0.33, -0.03, 0.04)
---
>   [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 25.2 cm off (tick 65), socket (0.37, 0.16, 0.04)
42,43c40,41
<   [FAIL] GB2 :: bow_short, sit, stow_back recurve_bow: its middle 18.7 cm off (tick 10), socket (0.0, 0.27, 0.04)
<   [FAIL] GB2 :: crossbow, sit, stow_back recurve_bow: its middle 12.3 cm off (tick 30), socket (0.0, 0.31, 0.04)
---
>   [FAIL] GB2 :: bow_short, sit, stow_back recurve_bow: its middle 13.3 cm off (tick 5), socket (0.02, 0.16, 0.04)
>   [FAIL] GB2 :: bow_short, sneak, stow_back recurve_bow: its middle 13.8 cm off (tick 20), socket (0.02, 0.16, 0.04)
54c52
<   [FAIL] GB4 :: bow_and_kite, sit, shield_back kite_shield: its middle 27.8 cm from his back
---
>   [FAIL] GB4 :: bow_and_kite, sit, shield_back kite_shield: its middle 30.7 cm from his back
```
What is left, by outfit: bow_and_kite (GB2 in 13 states, GB4 2), halberd (GB1 8), spear_heater (7), dane with and without the heater (GB1 5), the short sword at the hip under the cloaks (GB1 4 each for crossbow_and_kite, heater and kite), single rows.

