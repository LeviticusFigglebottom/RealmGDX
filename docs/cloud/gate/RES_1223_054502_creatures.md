# Result 1223_054502_creatures (final, 06:06 UTC, by GT3; 8 of 8)
- branch: claude/prod-lord-probe @ 6cc5e994; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_db_bosses_unit | PASS | 26 | 1.8 |
| test_lord_bodies | PASS | 6 | 0.4 |
| test_lord_fights | **red** | 163 | 2.4 |
| test_creatures | **red** | 105 | 0.3 |
| test_dungeon_roost | **red** | 30 | 1.0 |
| test_roost_beast | PASS | 66 | 2.4 |
| test_db_trophy | PASS | 155 | 2.5 |
| test_db_boss_duels | **red** | 664 | 3.6 |

test_lord_fights:
```
[FAIL] forge_thrall: LF3 the drawn stroke reaches as far as the blow hurts -- ["plain shown 2.4 allowed 3.3", "sweep shown 4.0 allowed 3.3", "false>sweep shown 4.0 allowed 3.3"]
[FAIL] den_mother: LF3 the drawn stroke reaches as far as the blow hurts -- ["plain shown 2.4 allowed 3.4", "heavy shown 2.6 allowed 3.4"]
[FAIL] deep_serpent: LF4 his hall holds him -- 13.1 x 5.0 m; he 3.80 high, 5.69 to a side (size 1.00)
[FAIL] deep_serpent: LF3 the drawn stroke reaches as far as the blow hurts -- ["plain shown 4.4 allowed 5.7", "heavy shown 4.8 allowed 5.7"]
[FAIL] naga_oracle: LF3 the drawn stroke reaches as far as the blow hurts -- ["plain shown 0.8 allowed 2.4", "sweep shown 4.4 allowed 2.4", "false>sweep shown 4.4 allowed 2.4"]
[FAIL] obsidian_warden: LF3 the drawn stroke reaches as far as the blow hurts -- ["plain shown 2.0 allowed 2.6"]
[FAIL] bog_hag: LF4 his hall holds him -- 14.0 x 3.6 m; he 4.54 high, 2.84 to a side (size 1.00), low
[FAIL] bog_hag: LF3 the drawn stroke reaches as far as the blow hurts -- ["plain shown 2.1 allowed 2.8", "heavy shown 3.6 allowed 2.8", "false>heavy shown 3.6 allowed 2.8"]
SUMMARY: 56/64 PASS, 8 FAIL
```

test_creatures:
```
[FAIL] FLOOR :: boss_bog_hag: no part of it is in the ground - lowest -365.9 mm ["walk: root78_r_4 231 mm", "run: root78_r_4 334 mm", "rear2: root38_l_4 313 mm", "feint: root38_l_4 355 mm", "reel: root38_r_4 366 mm", "signature: root38_l_4 311 mm", "dead: bell 121 mm"]
[FAIL] MIRROR :: boss_den_mother: left and right are one shape reflected - 15 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 4.5334 voxels
[FAIL] FLOOR :: boss_den_mother: no part of it is in the ground - lowest -419.2 mm ["rear2: mantle 419 mm", "strike2: mantle 419 mm", "feint: mantle 419 mm", "reel: body 352 mm"]
[FAIL] FLOOR :: boss_forge_thrall: no part of it is in the ground - lowest -244.5 mm ["rear2: anvil 152 mm", "reel: body 245 mm", "signature: chain3 174 mm", "dead: fist2_r 117 mm"]
[FAIL] FLOOR :: boss_obsidian_warden: no part of it is in the ground - lowest -525.1 mm ["rear2: skirt_l 185 mm", "strike2: skirt_l 185 mm", "feint: skirt_l 185 mm", "reel: skirt_l 525 mm"]
[FAIL] FLOOR :: boss_pillar_troll: no part of it is in the ground - lowest -103.9 mm ["dead: capital 104 mm"]
[FAIL] BAKED :: every creature is baked from its present data - 138 baked, stale ["boss_deep_serpent", "boss_den_mother", "boss_goblin_warchief", "boss_naga_oracle"] (run tools/creatures/bake_creatures.gd)
```

test_dungeon_roost:
```
[FAIL] [RO2] seed 1: clear 25.9 m across, built in 3330 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:207<208"]
SUMMARY: 17/18 PASS, 1 FAIL
```

test_db_boss_duels:
```
[FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 27%", "gaoler/dodge:fell boss 6%", "grey_lady/dodge:fell boss 7%", "grey_lady/guard:fell boss 16%"]
SUMMARY: 10/11 PASS, 1 FAIL
```

## Notes
- The commit compiles now, no SCRIPT ERROR; every red line stands above. A second run of test_lord_fights, test_creatures and test_dungeon_roost gives the same red rows, and test_db_boss_duels the same four falls to the percent.
- test_lord_fights 56 of 64: LF3 (the stroke shown against the reach of the blow) red for forge_thrall, den_mother, deep_serpent, naga_oracle, obsidian_warden and bog_hag; LF4 (the hall holds him) for deep_serpent and bog_hag.
- test_creatures 978 of 985: five FLOOR rows, one MIRROR (den_mother), and BAKED: four bodies are staler than their data (deep_serpent, den_mother, goblin_warchief, naga_oracle), to be baked again.
- test_db_boss_duels 10 of 11: DD1, four of the 25 bosses' readings fall: barrow_king by dodge (boss left at 27 %), gaoler by dodge (6 %), grey_lady by dodge (7 %) and by guard (16 %).
- test_dungeon_roost: RO2 seed 1, the fight room L2R03 is one short, 207 < 208. The suite was green on claude/prod-roost-beast 688a75c4 (1223_034918).
