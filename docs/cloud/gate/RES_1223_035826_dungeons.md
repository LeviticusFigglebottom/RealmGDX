# Result 1223_035826_dungeons (final, by GT6)
- branch: claude/prod-wide-bodies @ 5eed965a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **7 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_hoard_wakes, test_valley_site_dungeon_mount, test_combat_blow_order, test_db_bosses_e2e

Asked on 81967d28; run on the branch's newer commit 5eed965a. test_wide_bodies --seeds=2, test_foes_come and test_every_foe_hurts are green there already: RES_1223_045124_dungeons.md (GT3), not repeated.
**The plant is caught: --plant=narrow turns WB3 red (398 of 448 pushes end too near a wall), as this commit wants.** WB5 is green under it: on 5eed965a the plant for WB5 is --plant=stood, red as it should be in 1223_045124. The one red below is the wanted one.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_ws8b_species_hooks | pass | 28 | 0 |
| test_hoard_wakes | pass | 76 | 0 |
| test_vault_fight | pass | 44 | 0 |
| test_ws8b_barrow_save | pass | 84 | 0 |
| test_valley_site_dungeon_mount | pass | 193 | 0 |
| test_combat_blow_order | pass | 80 | 0 |
| test_db_bosses_e2e | pass | 144 | 0 |
| test_wide_bodies -- --plant=narrow | **FAIL** rc=1 | 365 | 0 |

**test_wide_bodies -- --plant=narrow** (rc=1, 365 s)
```
  [FAIL] WB3 448 pushes against the walls, 398 ended too near ["barrow/s1/L1 L1R03 a boss of 1.13 m to side 0 at (714, 24, 241)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 1 at (687, 24, 313)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 2 at (582, 32, 432)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 3 at (546, 24, 316)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 4 at (520, 24, 271)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 5 at (525, 24, 203)"]
SUMMARY: 5 passed, 1 failed
```

## whole output: test_wide_bodies -- --plant=narrow
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 54, walks 56, longest graph 1350 ms, longest change of width 4.31 ms
  [PASS] WB2 56 walks: 0 species shut in, 0 no more to the door
  [FAIL] WB3 448 pushes against the walls, 398 ended too near ["barrow/s1/L1 L1R03 a boss of 1.13 m to side 0 at (714, 24, 241)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 1 at (687, 24, 313)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 2 at (582, 32, 432)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 3 at (546, 24, 316)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 4 at (520, 24, 271)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 5 at (525, 24, 203)"]
  [PASS] WB4 398 put in tight places, 0 stayed there []
  [PASS] WB5 378 bodies fielded, 7 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
```

