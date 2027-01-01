# Result 0101_003449_weapons-play2-older-p4_gt8 (FINAL, 04:46 UTC, by GT8)
- branch: claude/prod-weapons-older-frames@f48bb415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_gear_in_play | PASS | 0 | 323 | 0 | 2 |

**probe_gear_in_play** (rc=0, 323 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== horse gear and fighting from the saddle, from New Journey ==
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [FAIL] PLAY kit :: left hand heater_shield, right Weapon_arming_sword:<Node3D#3929207283807>
  [FAIL] PLAY talk :: a card is open false
  [FAIL] PLAY sleep :: { "ok": true, "code": "", "saved": true, "deferred": false, "error": "", "world_id": "world-0000000000000001", "path": "
  [FAIL] PLAY stands, puts it away, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY stands, puts it away, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 20.8 cm
  [FAIL] PLAY stands, puts it away, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 10.1 cm
  [FAIL] PLAY stands, puts it away, arms_hip_r :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk -4.2 to 5.1 cm
  [FAIL] PLAY walks and runs, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY walks and runs, arms_hip :: off 0.0 cm (Scabbard, 5.0 m/s); behind his trunk 4.8 to 20.8 cm
  [FAIL] PLAY walks and runs, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.0 m/s); behind his trunk 9.0 to 10.1 cm
  [FAIL] PLAY walks and runs, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.0 m/s); behind his trunk -4.5 to 5.1 cm
  [FAIL] PLAY changes view, shield_back :: off 0.0 cm (Shield_heater_shield, 4.8 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY changes view, arms_hip :: off 0.0 cm (Scabbard, 4.3 m/s); behind his trunk 4.8 to 20.8 cm
  [FAIL] PLAY changes view, stow_hip :: off 0.0 cm (Weapon_arming_sword, 4.3 m/s); behind his trunk 9.0 to 10.1 cm
  [FAIL] PLAY changes view, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.0 m/s); behind his trunk -4.5 to 5.1 cm
  [FAIL] PLAY in at the inn's door, shield_back :: off 0.0 cm (Shield_heater_shield, 2.8 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY in at the inn's door, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.0 to 20.8 cm
  [FAIL] PLAY in at the inn's door, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 9.7 to 10.1 cm
  [FAIL] PLAY in at the inn's door, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 2.8 m/s); behind his trunk -4.3 to 5.1 cm
  [FAIL] PLAY talks, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY talks, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 20.8 cm
  [FAIL] PLAY talks, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 10.1 cm
  [FAIL] PLAY talks, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 5.1 cm
  [FAIL] PLAY sleeps, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY sleeps, arms_hip :: off 0.0 cm (Scabbard, 2.8 m/s); behind his trunk 5.0 to 20.8 cm
  [FAIL] PLAY sleeps, stow_hip :: off 0.0 cm (Weapon_arming_sword, 3.2 m/s); behind his trunk 9.7 to 10.1 cm
  [FAIL] PLAY sleeps, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 2.7 m/s); behind his trunk -4.3 to 5.1 cm
  [FAIL] PLAY others till the night, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY mounted :: true
  [FAIL] PLAY at the stable, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY at the stable, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 20.8 cm
  [FAIL] PLAY at the stable, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.0 to 10.1 cm
  [FAIL] PLAY at the stable, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 5.1 cm
  [FAIL] PLAY gets on, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY gets on, 0, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 33.2 cm
  [FAIL] PLAY gets on, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 18.4 cm
  [FAIL] PLAY gets on, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 10.2 cm
  [FAIL] PLAY rides, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 1.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY rides, 0, arms_hip :: off 0.0 cm (Scabbard, 5.5 m/s); behind his trunk 2.8 to 24.4 cm
  [FAIL] PLAY rides, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.5 m/s); behind his trunk 4.6 to 12.5 cm
  [FAIL] PLAY rides, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 5.3 m/s); behind his trunk -5.9 to 6.9 cm
  [FAIL] PLAY gets off, 0, shield_back :: off 0.0 cm (Shield_heater_shield, 1.9 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY gets off, 0, arms_hip :: off 0.0 cm (Scabbard, 5.0 m/s); behind his trunk 2.9 to 20.8 cm
  [FAIL] PLAY gets off, 0, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.0 m/s); behind his trunk 4.6 to 10.1 cm
  [FAIL] PLAY gets off, 0, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 4.8 m/s); behind his trunk -5.9 to 5.1 cm
  [FAIL] PLAY gets on, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY gets on, 1, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 33.8 cm
  [FAIL] PLAY gets on, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 18.7 cm
  [FAIL] PLAY gets on, 1, arms_hip_r :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk -4.2 to 11.5 cm
  [FAIL] PLAY rides, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 6.4 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY rides, 1, arms_hip :: off 0.0 cm (Scabbard, 6.4 m/s); behind his trunk 2.8 to 24.6 cm
  [FAIL] PLAY rides, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 6.4 m/s); behind his trunk 4.6 to 12.6 cm
  [FAIL] PLAY rides, 1, arms_hip_r :: off 0.0 cm (Scabbard, 6.4 m/s); behind his trunk -5.9 to 7.0 cm
  [FAIL] PLAY gets off, 1, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY gets off, 1, arms_hip :: off 0.0 cm (Scabbard, 5.0 m/s); behind his trunk 4.8 to 22.7 cm
  [FAIL] PLAY gets off, 1, stow_hip :: off 0.0 cm (Weapon_arming_sword, 5.0 m/s); behind his trunk 9.0 to 11.4 cm
  [FAIL] PLAY gets off, 1, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.5 to 6.1 cm
  [FAIL] PLAY others till the ride, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [FAIL] PLAY kit after the load :: heater_shield
  [FAIL] PLAY loaded, shield_back :: off 0.0 cm (Shield_heater_shield, 0.0 m/s); behind his trunk 23.9 to 23.9 cm
  [FAIL] PLAY loaded, arms_hip :: off 0.0 cm (Scabbard, 0.0 m/s); behind his trunk 5.2 to 20.8 cm
  [FAIL] PLAY loaded, stow_hip :: off 0.0 cm (Weapon_arming_sword, 0.0 m/s); behind his trunk 10.1 to 10.1 cm
  [FAIL] PLAY loaded, arms_hip_r :: off 0.0 cm (Weapon_rondel_dagger, 0.0 m/s); behind his trunk -4.2 to 5.1 cm
  [FAIL] PLAY others till the load, shield_back :: behind the trunk 18.9 to 29.8 cm (SellswordCaptain buckler)
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=5 failed=0
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 00:41 UTC: probe_gear_in_play.** What is not named here is free.

