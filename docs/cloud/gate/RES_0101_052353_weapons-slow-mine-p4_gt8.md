# Result 0101_052353_weapons-slow-mine-p4_gt8 (FINAL, 05:58 UTC, by GT8)
- branch: claude/prod-weapons-slow-mine@d15f401f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_gear_slow_ride | PASS | 0 | 310 | 0 | 2 |

**probe_gear_slow_ride** (rc=0, 310 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== horse gear and fighting from the saddle, from New Journey ==
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [FAIL] PLAY kit :: left hand heater_shield, right Weapon_arming_sword:<Node3D#3878271655451>
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY long frames, rides, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 1.2 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY long frames, rides, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 1.2 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY long frames, gets off, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 23.1 cm
  [FAIL] PLAY long frames, gets off, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 11.7 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip_r :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk -4.2 to 6.2 cm
  [FAIL] PLAY long frames, runs on foot, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 5.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 4.8 to 33.3 cm
  [FAIL] PLAY long frames, runs on foot, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 9.0 to 18.4 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.5 to 10.3 cm
  [FAIL] PLAY long frames, rides, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 3.4 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip :: off 0.0 cm (Scabbard, 1.0 m/s); behind his trunk 2.8 to 24.4 cm
  [FAIL] PLAY long frames, rides, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 1.0 m/s); behind his trunk 4.6 to 12.5 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.2 m/s); behind his trunk -5.9 to 6.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip :: off 0.0 cm (Scabbard, 9.4 m/s); behind his trunk 4.4 to 24.3 cm
  [FAIL] PLAY long frames, strikes from the saddle, stow_hip :: off 0.0 cm (Weapon_arming_sword, 9.4 m/s); behind his trunk 8.1 to 12.4 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.8 to 6.8 cm
  [FAIL] PLAY long frames, rides on after it, shield_back :: off 0.0 cm (Shield_heater_shield, 2.2 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 3.4 to 24.3 cm
  [FAIL] PLAY long frames, rides on after it, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 5.9 to 12.5 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -5.5 to 6.8 cm
  [FAIL] PLAY long frames, gets off, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 4.3 to 20.8 cm
  [FAIL] PLAY long frames, gets off, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 8.0 to 10.1 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.8 to 5.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip :: off 0.0 cm (Scabbard, 3.2 m/s); behind his trunk 4.8 to 20.8 cm
  [FAIL] PLAY long frames, runs on foot, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 3.2 m/s); behind his trunk 9.0 to 10.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.0 m/s); behind his trunk -4.5 to 5.1 cm
  [FAIL] PLAY others till the ride, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=3 failed=0
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 05:45 UTC: probe_gear_slow_ride.** What is not named here is free.

**On d15f401f nothing leaves him in long frames: every row says "off 0.0 cm"**, riding, striking from the saddle, riding on, getting off and running; the shield stands 23.9 cm behind his trunk in all of the last ones. The `[FAIL]` before each line is the probe's way to print, its exit code is 0. Newer: 0101_055735 (mine2) and 0101_055731 (older2).

