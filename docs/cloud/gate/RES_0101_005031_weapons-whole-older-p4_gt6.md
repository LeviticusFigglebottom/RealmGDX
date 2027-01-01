# Result 0101_005031_weapons-whole-older-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-older-table @ b305c3be; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, 00:53 UTC. **What is not named here is free.**

**The older code has 115 red of 975, the new one (927d8ee8, GT8's page 1231_234952) 53 of 975. 63 rows are cured, one is new, 52 are red in both.**

| row | older b305c3be | new 927d8ee8 |
|---|---|---|
| GB1 | 27 | 26 |
| GB2 | 49 | 24 |
| GB3 | 10 | 0 |
| GB4 | 29 | 3 |

- Cured: the shield over a crossbow (heater 26 rows, kite under the cloak 25), everything about hanging and taking a thing under another (GB3, 10), one each of bow_short GB1 and bow_and_kite GB2.
- **New red:** GB2 bow_short, sneak, recurve_bow on the back: its middle 13.8 cm off (tick 20).
- Red in both and worse by 3 cm: GB4 bow_and_kite, sit: 27.8 to 30.7 cm from his back. Better: crossbow_and_kite_cloak, sit: 46.0 to 12.8; bow_short, sit: 18.7 to 13.3. The other 49 are the same within 3 mm.
- So what is left (halberd, short sword at the hip under a cloak, great axe, bow with kite shield) was there before the new code. The table takes 2 min 40, not an hour.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | b305c3be | **FAIL** rc=1 | 159 | 3.6 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ b305c3be (rc=1, 159 s)
```
  [FAIL] GB2 :: crossbow_and_heater, stand, shield_back heater_shield: its middle 49.3 cm off (tick 60), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, stand, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, walk, shield_back heater_shield: its middle 49.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, walk, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, run, shield_back heater_shield: its middle 54.0 cm off (tick 0), socket (0.0, 0.0, -0.03)
  [FAIL] GB4 :: crossbow_and_heater, run, shield_back heater_shield: its middle 56.9 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, sprint, shield_back heater_shield: its middle 49.3 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, sprint, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, back, shield_back heater_shield: its middle 49.3 cm off (tick 30), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, back, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, crouch, shield_back heater_shield: its middle 49.3 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, crouch, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, sneak, shield_back heater_shield: its middle 49.3 cm off (tick 45), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, sneak, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, sit, shield_back heater_shield: its middle 49.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, sit, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, fall, shield_back heater_shield: its middle 49.3 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, fall, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, swim, shield_back heater_shield: its middle 49.3 cm off (tick 35), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, swim, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, halt, shield_back heater_shield: its middle 49.3 cm off (tick 85), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, halt, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, trot, shield_back heater_shield: its middle 49.3 cm off (tick 145), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, trot, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, gallop, shield_back heater_shield: its middle 49.3 cm off (tick 250), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, gallop, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: its middle 47.1 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: its middle 50.8 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: its middle 47.1 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, run, shield_back kite_shield: its middle 47.1 cm off (tick 10), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, run, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: its middle 47.1 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, back, shield_back kite_shield: its middle 47.1 cm off (tick 10), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, back, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: its middle 47.1 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: its middle 50.8 cm from his back
  [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sneak, shield_back kite_shield: its middle 47.1 cm off (tick 100), socket (0.0, 0.0, 0.01)
```

table_gear_on_back [--fixed-fps 60] @ b305c3be, lines asked for:
```
  [FAIL] GB2 :: crossbow_and_heater, stand, shield_back heater_shield: its middle 49.3 cm off (tick 60), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, stand, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, walk, shield_back heater_shield: its middle 49.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, walk, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, run, shield_back heater_shield: its middle 54.0 cm off (tick 0), socket (0.0, 0.0, -0.03)
  [FAIL] GB4 :: crossbow_and_heater, run, shield_back heater_shield: its middle 56.9 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, sprint, shield_back heater_shield: its middle 49.3 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, sprint, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, back, shield_back heater_shield: its middle 49.3 cm off (tick 30), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, back, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, crouch, shield_back heater_shield: its middle 49.3 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, crouch, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, sneak, shield_back heater_shield: its middle 49.3 cm off (tick 45), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, sneak, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, sit, shield_back heater_shield: its middle 49.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, sit, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, fall, shield_back heater_shield: its middle 49.3 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, fall, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, swim, shield_back heater_shield: its middle 49.3 cm off (tick 35), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, swim, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, halt, shield_back heater_shield: its middle 49.3 cm off (tick 85), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, halt, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, trot, shield_back heater_shield: its middle 49.3 cm off (tick 145), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, trot, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_heater, gallop, shield_back heater_shield: its middle 49.3 cm off (tick 250), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_heater, gallop, shield_back heater_shield: its middle 52.3 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: its middle 47.1 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: its middle 50.8 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: its middle 47.1 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, run, shield_back kite_shield: its middle 47.1 cm off (tick 10), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, run, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: its middle 47.1 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, back, shield_back kite_shield: its middle 47.1 cm off (tick 10), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, back, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: its middle 47.1 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: its middle 50.8 cm from his back
  [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sneak, shield_back kite_shield: its middle 47.1 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, sneak, shield_back kite_shield: its middle 51.0 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 46.0 cm off (tick 0), socket (0.0, 0.02, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 50.8 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, fall, shield_back kite_shield: its middle 47.1 cm off (tick 5), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, fall, shield_back kite_shield: its middle 50.7 cm from his back
  [FAIL] GB2 :: crossbow_and_kite_cloak, swim, shield_back kite_shield: its middle 47.4 cm off (tick 15), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, swim, shield_back kite_shield: its middle 50.8 cm from his back
  [FAIL] GB1 :: crossbow_and_kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
  [FAIL] GB2 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: its middle 47.4 cm off (tick 105), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: its middle 51.0 cm from his back
  [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
  [FAIL] GB2 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: its middle 47.9 cm off (tick 105), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: its middle 51.4 cm from his back
  [FAIL] GB1 :: crossbow_and_kite_cloak, gallop, stow_hip arming_sword: 8.5 cm off at the nearest (tick 95)
  [FAIL] GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 47.9 cm off (tick 125), socket (0.0, 0.0, 0.01)
  [FAIL] GB4 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 51.7 cm from his back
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
  [FAIL] GB3 :: put away while he is at "sit": 13.4 cm from where it hung
  [FAIL] GB3 :: put away while he is at "swim": 18.1 cm from where it hung
  [FAIL] GB3 :: put away while he is at "gallop": 15.3 cm from where it hung
  [FAIL] GB3 :: taken in hand and put away over a bow eight times, the bow gone: 12.5 cm from where it hung
  [FAIL] GB3 :: great_dane_axe hung under it: 5.0 cm from where a board laid over it hangs
  [FAIL] GB3 :: great_dane_axe taken from under it: 17.5 cm from where it hung
  [FAIL] GB3 :: recurve_bow hung under it: 8.3 cm from where a board laid over it hangs
  [FAIL] GB3 :: recurve_bow taken from under it: 18.2 cm from where it hung
  [FAIL] GB3 :: crossbow hung under it: 3.6 cm from where a board laid over it hangs
  [FAIL] GB3 :: crossbow taken from under it: 21.6 cm from where it hung
```
