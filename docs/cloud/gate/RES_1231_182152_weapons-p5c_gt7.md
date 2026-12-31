# RES 1231_182152_weapons-p5c_gt7
- **FINAL**, GT7, 2026-12-31 19:18 UTC. claude/prod-weapons-p4 6333e78fd. **Taken by GT7, 18:23 UTC: test_gear_on_back, test_gear_between_ticks, test_arms_worn, test_at_ease, test_bow_on_his_back, test_shoulder_closed, test_climb_out, test_weapon_fit, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 5 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## test_gear_on_back, all 110 lines of 1193 checks
```
[FAIL] GB1 :: crossbow_and_heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
[FAIL] GB1 :: crossbow_and_heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
[FAIL] GB1 :: crossbow_and_heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
[FAIL] GB2 :: crossbow, sit, stow_back recurve_bow: its middle 14.4 cm off (tick 15), socket (0.0, 0.21, 0.04)
[FAIL] GB1 :: crossbow_and_kite_cloak, run, arms_hip arming_sword: 7.6 cm off at the nearest (tick 145)
[FAIL] GB1 :: crossbow_and_kite_cloak, sprint, arms_hip arming_sword: 8.1 cm off at the nearest (tick 20)
[FAIL] GB1 :: crossbow_and_kite_cloak, sneak, arms_hip arming_sword: 8.0 cm off at the nearest (tick 90)
[FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
[FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
[FAIL] GB1 :: crossbow_and_kite_cloak, swim, arms_hip arming_sword: 7.4 cm off at the nearest (tick 35)
[FAIL] GB1 :: crossbow_and_kite_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
[FAIL] GB1 :: crossbow_and_kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
[FAIL] GB1 :: crossbow_and_kite_cloak, trot, arms_hip arming_sword: 12.7 cm off at the nearest (tick 50)
[FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
[FAIL] GB1 :: crossbow_and_kite_cloak, gallop, arms_hip arming_sword: 12.0 cm off at the nearest (tick 30)
[FAIL] GB1 :: crossbow_and_kite_cloak, gallop, stow_hip arming_sword: 8.5 cm off at the nearest (tick 95)
[FAIL] GB1 :: heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
[FAIL] GB1 :: heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
[FAIL] GB1 :: heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
[FAIL] GB1 :: round, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
[FAIL] GB1 :: round, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
[FAIL] GB1 :: round, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
[FAIL] GB1 :: kite_cloak, run, arms_hip arming_sword: 7.6 cm off at the nearest (tick 145)
[FAIL] GB1 :: kite_cloak, sprint, arms_hip arming_sword: 8.1 cm off at the nearest (tick 20)
[FAIL] GB1 :: kite_cloak, sneak, arms_hip arming_sword: 8.0 cm off at the nearest (tick 90)
[FAIL] GB1 :: kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
[FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
[FAIL] GB1 :: kite_cloak, swim, arms_hip arming_sword: 7.4 cm off at the nearest (tick 35)
[FAIL] GB1 :: kite_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
[FAIL] GB1 :: kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
[FAIL] GB1 :: kite_cloak, trot, arms_hip arming_sword: 12.7 cm off at the nearest (tick 50)
[FAIL] GB1 :: kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
[FAIL] GB1 :: kite_cloak, gallop, arms_hip arming_sword: 12.0 cm off at the nearest (tick 30)
[FAIL] GB1 :: kite_cloak, gallop, stow_hip arming_sword: 8.5 cm off at the nearest (tick 95)
[FAIL] GB1 :: heater_cloak, run, arms_hip arming_sword: 9.2 cm off at the nearest (tick 145)
[FAIL] GB1 :: heater_cloak, sprint, arms_hip arming_sword: 9.7 cm off at the nearest (tick 20)
[FAIL] GB1 :: heater_cloak, sneak, arms_hip arming_sword: 8.0 cm off at the nearest (tick 90)
[FAIL] GB1 :: heater_cloak, sneak, stow_hip arming_sword: 8.3 cm off at the nearest (tick 130)
[FAIL] GB1 :: heater_cloak, swim, arms_hip arming_sword: 9.4 cm off at the nearest (tick 35)
[FAIL] GB1 :: heater_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
[FAIL] GB1 :: heater_cloak, halt, stow_hip arming_sword: 9.8 cm off at the nearest (tick 140)
[FAIL] GB1 :: heater_cloak, trot, arms_hip arming_sword: 13.5 cm off at the nearest (tick 50)
[FAIL] GB1 :: heater_cloak, trot, stow_hip arming_sword: 10.3 cm off at the nearest (tick 50)
[FAIL] GB1 :: heater_cloak, gallop, arms_hip arming_sword: 13.5 cm off at the nearest (tick 85)
[FAIL] GB1 :: heater_cloak, gallop, stow_hip arming_sword: 10.0 cm off at the nearest (tick 95)
[FAIL] GB1 :: kite_tall_plate, halt, arms_hip arming_sword: 6.2 cm off at the nearest (tick 145)
[FAIL] GB1 :: kite_tall_plate, trot, arms_hip arming_sword: 6.2 cm off at the nearest (tick 80)
[FAIL] GB1 :: kite_tall_plate, gallop, arms_hip arming_sword: 6.6 cm off at the nearest (tick 50)
[FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01)
[FAIL] GB1 :: heater_short, halt, arms_hip arming_sword: 7.4 cm off at the nearest (tick 145)
[FAIL] GB1 :: heater_short, trot, arms_hip arming_sword: 7.9 cm off at the nearest (tick 50)
[FAIL] GB1 :: heater_short, gallop, arms_hip arming_sword: 8.3 cm off at the nearest (tick 100)
[FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03)
[FAIL] GB1 :: buckler, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
[FAIL] GB1 :: buckler, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
[FAIL] GB1 :: buckler, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
[FAIL] GB1 :: longsword, run, arms_back bastard_longsword: 6.5 cm off at the nearest (tick 0)
[FAIL] GB2 :: longsword, run, arms_back bastard_longsword: its middle 12.6 cm off (tick 0), socket (0.0, 0.0, -0.04)
[FAIL] GB1 :: longsword, sit, arms_back bastard_longsword: 8.0 cm off at the nearest (tick 70)
[FAIL] GB2 :: longsword, sit, arms_back bastard_longsword: its middle 13.6 cm off (tick 25), socket (0.0, 0.42, 0.04)
[FAIL] GB2 :: great_sword, back, arms_back bastard_longsword: its middle 12.4 cm off (tick 0), socket (0.0, 0.0, -0.04)
[FAIL] GB1 :: great_sword, swim, arms_back bastard_longsword: 8.1 cm off at the nearest (tick 120)
[FAIL] GB2 :: great_sword, swim, arms_back bastard_longsword: its middle 12.3 cm off (tick 120), socket (0.0, 0.0, -0.04)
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
[FAIL] GB1 :: bow_and_kite, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
[FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 15.4 cm off (tick 5), socket (0.0, 0.0, 0.0)
[FAIL] GB1 :: bow_and_kite, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
[FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 14.7 cm off (tick 20), socket (0.0, 0.0, 0.0)
[FAIL] GB1 :: bow_and_kite, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
[FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 15.1 cm off (tick 295), socket (0.0, 0.0, 0.0)
[FAIL] GB1 :: dane_and_heater, stand, arms_back great_dane_axe: 6.2 cm off at the nearest (tick 0)
[FAIL] GB1 :: dane_and_heater, back, arms_back great_dane_axe: 6.3 cm off at the nearest (tick 20)
[FAIL] GB1 :: dane_and_heater, swim, arms_back great_dane_axe: 8.2 cm off at the nearest (tick 120)
[FAIL] GB1 :: dane_and_heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
[FAIL] GB1 :: dane_and_heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
[FAIL] GB1 :: dane_and_heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
[FAIL] GB3 :: recurve_bow taken from under it: 15.5 cm from where it hung
[FAIL] GB3 :: crossbow hung under it: 14.4 cm from where a board laid over it hangs
[FAIL] GB3 :: crossbow taken from under it: 61.3 cm from where it hung
```

## Red
- `test_gear_on_back` rc 1, 141 s, 0 SCRIPT ERROR, peak 3546 MB, 1 beside at start
    - [FAIL] GB1 :: crossbow_and_heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
    - [FAIL] GB1 :: crossbow_and_heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
    - [FAIL] GB1 :: crossbow_and_heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
    - [FAIL] GB2 :: crossbow, sit, stow_back recurve_bow: its middle 14.4 cm off (tick 15), socket (0.0, 0.21, 0.04)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, run, arms_hip arming_sword: 7.6 cm off at the nearest (tick 145)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, sprint, arms_hip arming_sword: 8.1 cm off at the nearest (tick 20)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, arms_hip arming_sword: 8.0 cm off at the nearest (tick 90)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
    - [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, swim, arms_hip arming_sword: 7.4 cm off at the nearest (tick 35)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, trot, arms_hip arming_sword: 12.7 cm off at the nearest (tick 50)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
    - base fab4e31a8: still to run
- `test_gear_between_ticks` rc 1, 60 s, 0 SCRIPT ERROR, peak 3581 MB, 1 beside at start
    - [FAIL] GT1 :: is dressed anew as he runs, arms_back: 4.5 cm off (Weapon_bastard_longsword)
    - [FAIL] GT1 :: is dressed anew as he runs, shield_back: 4.5 cm off (Shield_heater_shield)
    - [FAIL] GT1 :: is dressed anew as he runs, arms_hip: 4.5 cm off (Scabbard)
    - [FAIL] GT1 :: is dressed anew as he runs, stow_hip: 4.5 cm off (Weapon_arming_sword)
    - [FAIL] GT1 :: seen through his own eyes and back, arms_back: 4.5 cm off (Weapon_great_dane_axe)
    - [FAIL] GT1 :: seen through his own eyes and back, shield_back: 4.5 cm off (Shield_heater_shield)
    - [FAIL] GT1 :: seen through his own eyes and back, arms_hip: 4.5 cm off (Scabbard)
    - [FAIL] GT1 :: seen through his own eyes and back, stow_hip: 4.5 cm off (Weapon_arming_sword)
    - base fab4e31a8: still to run
- `test_arms_worn` rc 1, 40 s, 0 SCRIPT ERROR, peak 3222 MB, 0 beside at start
    - [FAIL] crossbow is not sunk into him -- 0.096 m
    - base fab4e31a8: green 34 s
- `test_bow_on_his_back` rc 2, 163 s, 0 SCRIPT ERROR, peak 4766 MB, 1 beside at start
    - [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him)
    - [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow)
    - base fab4e31a8: RED too (rc 2): [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him) // [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow) 167 s
- `test_at_ease` rc 1, 183 s, 0 SCRIPT ERROR, peak 3562 MB, 1 beside at start
    - [FAIL] robe, crossbow : stand, he puts away: the right hand does not jump -- 14.4 cm in a tick (tick 158, reach 0.65)
    - base fab4e31a8: green 197 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_weapon_fit | 6333e78fd | pass | 48 | 3.5 | 0 |
| test_every_script_loads | 6333e78fd | pass | 141 | 3.2 | 0 |
| test_climb_out | 6333e78fd | pass | 259 | 3.5 | 0 |
| test_shoulder_closed | 6333e78fd | pass | 406 | 3.6 | 0 |
