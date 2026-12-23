# Result 1223_035826_dungeons, test_wide_bodies (final, by GT3; the other suites stand in RES_1223_035826_dungeons_b.md)
- branch: claude/prod-wide-bodies @ 81967d28; Linux headless, up to 3 other jobs beside, no SCRIPT ERROR; whole outputs below.
- **--seeds=2 is red in one row: WB2, one walk no longer reaches the door of the level** (named below); WB1, WB3, WB4 and WB5 green. 926 s.
- **--plant=narrow: WB3 red as asked (398 of 448 pushes end too near a wall), but WB5 stays GREEN** (0 stand too near and are not named), so the plant does not test WB5. 361 s.

## --seeds=2
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 135, walks 132, longest graph 2130 ms, longest change of width 2.05 ms
  TOO TIGHT for its width, goes narrower: canyon_wyvern in ["dragon_roost/s1/L1 L1R03 (goes as one of 12 cells, wants 15)", "dragon_roost/s2/L1 L1R03 (goes as one of 12 cells, wants 15)"]
  NO MORE TO THE DOOR of the level: salamander_drake from ["lava_depth/s1/L0 L0R04 (14.1 m before it, at (149, 40, 817))"]
  [FAIL] WB2 132 walks: 0 species shut in, 1 no more to the door
  [PASS] WB3 1056 pushes against the walls, 0 ended too near []
  [PASS] WB4 936 put in tight places, 0 stayed there []
  [PASS] WB5 1208 bodies fielded, 41 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
```

## --plant=narrow
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 54, walks 56, longest graph 1408 ms, longest change of width 2.60 ms
  [PASS] WB2 56 walks: 0 species shut in, 0 no more to the door
  [FAIL] WB3 448 pushes against the walls, 398 ended too near ["barrow/s1/L1 L1R03 a boss of 1.13 m to side 0 at (714, 24, 241)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 1 at (687, 24, 313)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 2 at (582, 32, 432)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 3 at (546, 24, 316)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 4 at (520, 24, 271)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 5 at (525, 24, 203)"]
  [PASS] WB4 398 put in tight places, 0 stayed there []
  [PASS] WB5 378 bodies fielded, 7 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
```
