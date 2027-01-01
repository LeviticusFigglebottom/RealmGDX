# Result 0101_055731_weapons-slow-older2-p4_gt8 (FINAL, 06:12 UTC, by GT8)
- branch: claude/prod-weapons-slow-older2@ea416092; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_gear_slow_ride | PASS | 0 | 283 | 0 | 2 |

**probe_gear_slow_ride** (rc=0, 283 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== horse gear and fighting from the saddle, from New Journey ==
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [FAIL] PLAY kit :: left hand heater_shield, right Weapon_arming_sword:<Node3D#3929425387596>
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY long frames, rides, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip :: off 0.0 cm (Scabbard, 5.4 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY long frames, rides, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.4 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY long frames, rides, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 0, shield_back :: off 13.1 cm (Shield_heater_shield, skin not listed, 7.8 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 0, arms_hip :: off 12.8 cm (Scabbard, skin not listed, 7.8 m/s); behind his trunk 3.9 to 24.5 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 0, stow_hip :: off 12.8 cm (Weapon_arming_sword, skin not listed, 7.8 m/s); behind his trunk 7.1 to 12.6 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 0, arms_hip_r :: off 13.4 cm (Scabbard, skin not listed, 7.8 m/s); behind his trunk -5.1 to 7.0 cm
  [FAIL] PLAY long frames, gets off, 0, shield_back :: off 0.0 cm (Shield_heater_shield, skin not listed, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip :: off 0.0 cm (Scabbard, skin not listed, 0.0 m/s); behind his trunk 5.2 to 22.5 cm
  [FAIL] PLAY long frames, gets off, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, skin not listed, 0.0 m/s); behind his trunk 10.1 to 11.2 cm
  [FAIL] PLAY long frames, gets off, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, skin not listed, 0.0 m/s); behind his trunk -4.2 to 5.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip :: off 0.0 cm (Scabbard, 5.0 m/s); behind his trunk 4.8 to 33.4 cm
  [FAIL] PLAY long frames, runs on foot, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.0 m/s); behind his trunk 9.0 to 18.5 cm
  [FAIL] PLAY long frames, runs on foot, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.0 m/s); behind his trunk -4.5 to 10.6 cm
  [FAIL] PLAY long frames, rides, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 9.4 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip :: off 0.0 cm (Scabbard, 10.1 m/s); behind his trunk 2.9 to 24.6 cm
  [FAIL] PLAY long frames, rides, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 10.1 m/s); behind his trunk 4.7 to 12.6 cm
  [FAIL] PLAY long frames, rides, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 9.7 m/s); behind his trunk -5.9 to 7.0 cm
  [FAIL] PLAY long frames, strikes from the saddle, shield_back :: off 0.0 cm (Shield_heater_shield, 8.3 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 2.8 to 24.4 cm
  [FAIL] PLAY long frames, strikes from the saddle, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 4.5 to 12.5 cm
  [FAIL] PLAY long frames, strikes from the saddle, arms_hip_r :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk -5.9 to 6.9 cm
  [FAIL] PLAY long frames, rides on after it, shield_back :: off 0.0 cm (Shield_heater_shield, 3.8 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip :: off 0.0 cm (Scabbard, 9.0 m/s); behind his trunk 2.8 to 24.6 cm
  [FAIL] PLAY long frames, rides on after it, stow_hip :: off 0.0 cm (Weapon_arming_sword, 9.0 m/s); behind his trunk 4.6 to 12.6 cm
  [FAIL] PLAY long frames, rides on after it, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 4.4 m/s); behind his trunk -5.9 to 6.9 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 1, shield_back :: off 21.2 cm (Shield_heater_shield, skin not listed, 12.2 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 1, arms_hip :: off 20.9 cm (Scabbard, skin not listed, 12.2 m/s); behind his trunk 2.8 to 24.1 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 1, stow_hip :: off 20.9 cm (Weapon_arming_sword, skin not listed, 12.2 m/s); behind his trunk 4.6 to 12.3 cm
  [FAIL] PLAY PLANTED, his body drawn anew at a ride, 1, arms_hip_r :: off 21.3 cm (Scabbard, skin not listed, 12.2 m/s); behind his trunk -5.9 to 6.7 cm
  [FAIL] PLAY long frames, gets off, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 23.4 cm
  [FAIL] PLAY long frames, gets off, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 11.9 cm
  [FAIL] PLAY long frames, gets off, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 6.4 cm
  [FAIL] PLAY long frames, runs on foot, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 5.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip :: off 0.0 cm (Scabbard, 5.0 m/s); behind his trunk 4.8 to 20.8 cm
  [FAIL] PLAY long frames, runs on foot, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.0 m/s); behind his trunk 9.0 to 10.1 cm
  [FAIL] PLAY long frames, runs on foot, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.0 m/s); behind his trunk -4.5 to 5.1 cm
  [FAIL] PLAY others till the ride, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [FAIL] PLAY saw, long frames, rides, 0 :: 241 frames, smoothed 241, moved by it 206 (at most 20.0 cm), his skin in the list 241, the near body 0
  [FAIL] PLAY saw, PLANTED, his body drawn anew at a ride, 0 :: 96 frames, smoothed 96, moved by it 85 (at most 17.1 cm), his skin in the list 32, the near body 0
  [FAIL] PLAY saw, long frames, gets off, 0 :: 75 frames, smoothed 75, moved by it 0 (at most 0.0 cm), his skin in the list 72, the near body 0
  [FAIL] PLAY saw, long frames, runs on foot, 0 :: 355 frames, smoothed 355, moved by it 102 (at most 8.4 cm), his skin in the list 355, the near body 0
  [FAIL] PLAY saw, long frames, rides, 1 :: 241 frames, smoothed 241, moved by it 206 (at most 20.0 cm), his skin in the list 241, the near body 0
  [FAIL] PLAY saw, long frames, strikes from the saddle :: 120 frames, smoothed 120, moved by it 47 (at most 19.4 cm), his skin in the list 120, the near body 0
  [FAIL] PLAY saw, long frames, rides on after it :: 248 frames, smoothed 248, moved by it 109 (at most 21.8 cm), his skin in the list 248, the near body 0
  [FAIL] PLAY saw, PLANTED, his body drawn anew at a ride, 1 :: 96 frames, smoothed 96, moved by it 81 (at most 21.1 cm), his skin in the list 44, the near body 0
  [FAIL] PLAY saw, long frames, gets off, 1 :: 75 frames, smoothed 75, moved by it 1 (at most 0.4 cm), his skin in the list 75, the near body 0
  [FAIL] PLAY saw, long frames, runs on foot, 1 :: 141 frames, smoothed 141, moved by it 88 (at most 10.3 cm), his skin in the list 141, the near body 0
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=3 failed=0
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 05:59 UTC: probe_gear_slow_ride.** What is not named here is free.

**Old against new, both on this box, one after the other (new: 678aacd2, 0101_055735).** In the eight planted rows, where his body is drawn anew during a ride, everything that hangs on him is 12.8 to 21.3 cm off on the old code (ea416092): shield, scabbard, sword and dagger together, at 7.8 and 12.2 m/s, "skin not listed". On the new code the same rows say 0.0. In the other 32 rows both say 0.0. So the fault of the old code is the redrawn body at speed, not the long frames by themselves, and the new code has it cured.

