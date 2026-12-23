# Result 1223_054554_dungeons (part, 2 to come, by GT6)
- branch: claude/prod-wide-bodies @ c9b28ceb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leaks at exit: none

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_wide_bodies -- --seeds=2 | CUT by the time guard | 1501 | 0 |

**test_wide_bodies -- --seeds=2** (rc=124, 1501 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  TOLD APART ANEW: sewer/s1/L1 L1R04 0.70 m, 6 cells and then 3
  TOLD APART ANEW: sewer/s1/L1 L1R04 1.13 m, 12 cells and then 3
  TOLD APART ANEW: dragon_roost/s2/L2 L2R03 0.70 m, 6 cells and then 3
  TOLD APART ANEW: dragon_roost/s2/L2 L2R03 1.13 m, 12 cells and then 3
```

## whole output: test_wide_bodies -- --seeds=2
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  TOLD APART ANEW: sewer/s1/L1 L1R04 0.70 m, 6 cells and then 3
  TOLD APART ANEW: sewer/s1/L1 L1R04 1.13 m, 12 cells and then 3
  TOLD APART ANEW: dragon_roost/s2/L2 L2R03 0.70 m, 6 cells and then 3
  TOLD APART ANEW: dragon_roost/s2/L2 L2R03 1.13 m, 12 cells and then 3
```

