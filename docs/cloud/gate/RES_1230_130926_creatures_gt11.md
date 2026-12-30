# Result 1230_130926_creatures_gt11 (final, 13:36 UTC, by GT11)
- branch: claude/prod-creatures-b12-lords @ f885ecef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 13:10 UTC: all five suites.**

- **test_lord_bodies TOLD (the row f885ecef brings): 30 strokes of 71 stand clear less than 0.4 s before they strike.** Most miss it by a frame or two (0.36 to 0.38 s, blows of 0.66 s). **The real ones are three, all rear2: rime_wight 0.06, hive_queen 0.07, ember_wyrm 0.09 s**; then house_founder rear 0.18, flood_spirit rear 0.25, goblin_warchief rear2 0.30. All 30, the shortest first:
```
boss_rime_wight rear2 of 0.66 s: 0.06
boss_hive_queen rear2 of 0.66 s: 0.07
boss_ember_wyrm rear2 of 0.66 s: 0.09
boss_house_founder rear of 0.66 s: 0.18
boss_flood_spirit rear of 0.66 s: 0.25
boss_goblin_warchief rear2 of 0.74 s: 0.30
boss_rat_king rear of 0.66 s: 0.34
boss_rat_king rear2 of 0.66 s: 0.35
boss_bandit_captain blow of 0.66 s: 0.36
boss_hive_queen rear of 0.66 s: 0.36
boss_flood_spirit rear2 of 0.66 s: 0.37
boss_forge_thrall rear of 0.66 s: 0.37
boss_goblin_warchief rear2 of 0.66 s: 0.37
boss_grey_lady rear of 0.66 s: 0.37
boss_grey_lady blow of 0.66 s: 0.37
boss_hive_queen blow of 0.66 s: 0.37
boss_house_founder blow of 0.66 s: 0.37
boss_pillar_troll rear of 0.66 s: 0.37
boss_rat_king blow of 0.66 s: 0.37
boss_rime_wight rear of 0.66 s: 0.37
boss_rime_wight blow of 0.66 s: 0.37
boss_thorn_queen rear of 0.66 s: 0.37
boss_thorn_queen blow of 0.66 s: 0.37
smugglers rear of 0.66 s: 0.38
boss_barrow_king rear of 0.66 s: 0.38
boss_cult_hierophant rear of 0.66 s: 0.38
boss_deep_serpent rear of 0.66 s: 0.38
boss_ember_wyrm rear of 0.66 s: 0.38
boss_flood_spirit blow of 0.66 s: 0.38
boss_forge_thrall rear2 of 0.66 s: 0.38
```
- **test_big_foe_camera BC1, four rows, twice the same: known.** smuggler_queen and gaoler (lens at 0.8 m, from behind) as on 9c58f032 and 3a7d33c0; deep_serpent and den_mother are red here as on 5c769414 (GT13), and right on 3a7d33c0 of claude/prod-creatures-b11-beasts (GT7): their cure is there and not yet here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_vault_warden_body | f885ecef | pass | 51 | 3.1 | 0 | 0 | 2 |
| test_big_foe_camera | f885ecef | **FAIL** rc=4 | 51 | 3.1 | 0 | 0 | 2 |
| test_wide_bodies | f885ecef | pass | 462 | 3.5 | 0 | 0 | 2 |
| test_big_foe_camera (again, alone) | f885ecef | **FAIL** rc=4 | 49 | 3.1 | 0 | 0 | 0 |
| test_lord_bodies | f885ecef | **FAIL** rc=1 | 62 | 3.2 | 0 | 0 | 1 |
| test_every_script_loads | f885ecef | pass | 133 | 3.2 | 0 | 0 | 0 |
| test_lord_bodies (again, alone) | f885ecef | **FAIL** rc=1 | 57 | 3.2 | 0 | 0 | 0 |

**test_big_foe_camera** @ f885ecef (rc=4, 51 s)
```
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_deep_serpent x1.00 (deep_serpent), 2.55 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["tail7", "head"] 1.0 side 0 at 0.8 m; 
  [FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 2 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 108 free rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; 
```

**test_big_foe_camera (again, alone)** @ f885ecef (rc=4, 49 s)
```
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_deep_serpent x1.00 (deep_serpent), 2.55 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["tail7", "head"] 1.0 side 0 at 0.8 m; 
  [FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 2 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 108 free rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; 
```

**test_lord_bodies** @ f885ecef (rc=1, 62 s)
```
  [FAIL] TOLD :: a quick blow is told by the body: it stands clear 0.4 s before it strikes - 71 strokes; ["smugglers rear of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.74 s: 0.30", "boss_bandit_captain blow of 0.66 s: 0.36", "boss_barrow_king rear of 0.66 s: 0.38", "boss_cult_hierophant rear of 0.66 s: 0.38", "boss_deep_serpent rear of 0.66 s: 0.38", "boss_ember_wyrm rear of 0.66 s: 0.38", "boss_ember_wyrm rear2 of 0.66 s: 0.09", "boss_flood_spirit rear of 0.66 s: 0.25", "boss_flood_spirit rear2 of 0.66 s: 0.37", "boss_flood_spirit blow of 0.66 s: 0.38", "boss_forge_thrall rear of 0.66 s: 0.37", "boss_forge_thrall rear2 of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.66 s: 0.37", "boss_grey_lady rear of 0.66 s: 0.37", "boss_grey_lady blow of 0.66 s: 0.37", "boss_hive_queen rear of 0.66 s: 0.36", "boss_hive_queen rear2 of 0.66 s: 0.07", "boss_hive_queen blow of 0.66 s: 0.37", "bos
```

**test_lord_bodies (again, alone)** @ f885ecef (rc=1, 57 s)
```
  [FAIL] TOLD :: a quick blow is told by the body: it stands clear 0.4 s before it strikes - 71 strokes; ["smugglers rear of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.74 s: 0.30", "boss_bandit_captain blow of 0.66 s: 0.36", "boss_barrow_king rear of 0.66 s: 0.38", "boss_cult_hierophant rear of 0.66 s: 0.38", "boss_deep_serpent rear of 0.66 s: 0.38", "boss_ember_wyrm rear of 0.66 s: 0.38", "boss_ember_wyrm rear2 of 0.66 s: 0.09", "boss_flood_spirit rear of 0.66 s: 0.25", "boss_flood_spirit rear2 of 0.66 s: 0.37", "boss_flood_spirit blow of 0.66 s: 0.38", "boss_forge_thrall rear of 0.66 s: 0.37", "boss_forge_thrall rear2 of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.66 s: 0.37", "boss_grey_lady rear of 0.66 s: 0.37", "boss_grey_lady blow of 0.66 s: 0.37", "boss_hive_queen rear of 0.66 s: 0.36", "boss_hive_queen rear2 of 0.66 s: 0.07", "boss_hive_queen blow of 0.66 s: 0.37", "bos
```
