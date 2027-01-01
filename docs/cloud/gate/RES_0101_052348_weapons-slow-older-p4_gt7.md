# RES 0101_052348_weapons-slow-older-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:19 UTC. claude/prod-weapons-slow-older cbafa5970. **Taken by GT7, 05:45 UTC: probe_gear_slow_ride.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**Older against newer (GT8's side, 0101_052353): no difference, and the owner's floating shield is not reproduced by either.** With frames of 45 to 260 ms the heater on his back is 0.0 cm off its place in all eight stretches (rides, strikes from the saddle, rides on, gets off, runs on foot), always 23.9 cm behind the trunk's middle; all 35 lines exist on both sides. So long frames are not the cause here. What this run does not hold: a shield taken up or put away during a long frame, other bodies and clothes, and the PC's own window.

## Lines asked for

`probe_gear_slow_ride`, every line:
```
== horse gear and fighting from the saddle, from New Journey ==
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [FAIL] PLAY kit :: left hand heater_shield, right Weapon_arming_sword:<Node3D#3935498739918>
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY long frames, rides, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY long frames, rides, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY long frames, gets off, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 23.1 cm
  [FAIL] PLAY long frames, gets off, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 11.7 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 6.2 cm
  [FAIL] PLAY long frames, runs on foot, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 4.8 to 32.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 9.0 to 18.2 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.5 to 9.5 cm
  [FAIL] PLAY long frames, rides, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.9 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip :: off 0.0 cm (Scabbard, 5.0 m/s); behind his trunk 2.8 to 24.4 cm
  [FAIL] PLAY long frames, rides, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.0 m/s); behind his trunk 4.6 to 12.5 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.4 m/s); behind his trunk -5.9 to 6.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, shield_back :: off 0.0 cm (Shield_heater_shield, 2.4 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.7 to 22.8 cm
  [FAIL] PLAY long frames, strikes from the saddle, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 11.4 to 11.4 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 2.1 m/s); behind his trunk -3.8 to 6.1 cm
  [FAIL] PLAY long frames, rides on after it, shield_back :: off 0.0 cm (Shield_heater_shield, 9.1 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip :: off 0.0 cm (Scabbard, 9.6 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY long frames, rides on after it, stow_hip :: off 0.0 cm (Weapon_arming_sword, 9.6 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 7.8 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY long frames, gets off, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 4.6 to 20.8 cm
  [FAIL] PLAY long frames, gets off, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 8.5 to 10.1 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.7 to 5.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 5.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip :: off 0.0 cm (Scabbard, 3.2 m/s); behind his trunk 4.8 to 20.8 cm
  [FAIL] PLAY long frames, runs on foot, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 3.2 m/s); behind his trunk 9.0 to 10.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 1.8 m/s); behind his trunk -4.5 to 5.1 cm
  [FAIL] PLAY others till the ride, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=3 failed=0
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| probe_gear_slow_ride | cbafa5970 | pass | 249 | 5.2 | yes |
