# Result 1223_045124_dungeons (part, 05:08 UTC, by GT3; --seeds=2 still runs)
- branch: claude/prod-wide-bodies @ 5eed965a; Linux headless, up to 3 other jobs beside, no SCRIPT ERROR.
- **--plant=stood: WB5 red as asked** (7 wide ones stand too near a wall and are not named).
- **test_foes_come (404 s) and test_every_foe_hurts (95 s) green.**

## --plant=stood
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 54, walks 56, longest graph 1294 ms, longest change of width 1.26 ms
  TOO TIGHT for its width, goes narrower: canyon_wyvern in ["dragon_roost/s1/L1 L1R03 (goes as one of 12 cells, wants 15)"]
  SQUEEZED lava_depth/s1/L0 L0R04 ["salamander_drake"]: 1 of 122 steps
  [PASS] WB2 56 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 448 pushes against the walls, 0 ended too near []
  [PASS] WB4 400 put in tight places, 0 stayed there []
  [FAIL] WB5 378 bodies fielded, 7 wide ones, 7 stand too near a wall and are not named ["spire/s1/L0 site_0/L0R02/crystal_golem#0", "spire/s1/L0 site_0/L0R02/crystal_golem#1", "spire/s1/L0 site_0/L0R02/crystal_golem#2", "spire/s1/L3 site_3/L3R01/crystal_golem#0", "spire/s1/L3 site_3/L3R01/crystal_golem#1", "spire/s1/L5 site_5/L5R01/crystal_golem#0"]
SUMMARY: 5 passed, 1 failed
```
