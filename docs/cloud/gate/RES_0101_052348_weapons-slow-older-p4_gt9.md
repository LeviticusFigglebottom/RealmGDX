# Result 0101_052348_weapons-slow-older-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-slow-older @ cbafa597; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 05:45 UTC: probe_gear_slow_ride.** What is not named here is free.

**Numbers, no verdict (the lines say [FAIL] only so that they stand out).** On the older code, in frames of 45 to 260 ms, nothing flies off: every piece is 0.0 cm off its place in every part, the shield stands 23.9 cm behind his trunk all the way, riding, striking from the saddle, getting off and running. The sheath moves most, 2.8 to 32.9 cm behind the trunk (most when he runs on foot the first time). So this probe does not bring the owner's complaint about.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_gear_slow_ride | cbafa597 | pass | 267 | 5.4 | 0 |

probe_gear_slow_ride @ cbafa597, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== horse gear and fighting from the saddle, from New Journey ==
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [FAIL] PLAY kit :: left hand heater_shield, right Weapon_arming_sword:<Node3D#3930918560073>
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY long frames, rides, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 3.8 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip :: off 0.0 cm (Scabbard, 2.6 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY long frames, rides, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 2.6 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 1.6 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY long frames, gets off, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 23.1 cm
  [FAIL] PLAY long frames, gets off, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 11.7 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 6.2 cm
  [FAIL] PLAY long frames, runs on foot, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 4.8 to 32.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 9.0 to 18.2 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 2.4 m/s); behind his trunk -4.5 to 9.5 cm
  [FAIL] PLAY long frames, rides, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip :: off 0.0 cm (Scabbard, 1.3 m/s); behind his trunk 2.8 to 24.4 cm
  [FAIL] PLAY long frames, rides, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 1.3 m/s); behind his trunk 4.6 to 12.5 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.8 m/s); behind his trunk -5.9 to 6.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, shield_back :: off 0.0 cm (Shield_heater_shield, 2.5 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.7 to 22.8 cm
  [FAIL] PLAY long frames, strikes from the saddle, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 11.4 to 11.4 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 2.1 m/s); behind his trunk -3.8 to 6.1 cm
  [FAIL] PLAY long frames, rides on after it, shield_back :: off 0.0 cm (Shield_heater_shield, 9.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip :: off 0.0 cm (Scabbard, 9.6 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY long frames, rides on after it, stow_hip :: off 0.0 cm (Weapon_arming_sword, 9.6 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 8.4 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY long frames, gets off, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 4.7 to 20.8 cm
  [FAIL] PLAY long frames, gets off, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 8.9 to 10.1 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.6 to 5.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 5.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip :: off 0.0 cm (Scabbard, 4.8 m/s); behind his trunk 4.8 to 20.8 cm
  [FAIL] PLAY long frames, runs on foot, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 4.8 m/s); behind his trunk 9.0 to 10.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.0 m/s); behind his trunk -4.5 to 5.1 cm
  [FAIL] PLAY others till the ride, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=3 failed=0
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
