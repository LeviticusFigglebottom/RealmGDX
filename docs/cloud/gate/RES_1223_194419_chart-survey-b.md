# Result 1223_194419_chart-survey-b (complete, by GT6)
- branch: claude/prod-ui-chart-survey @ 77dd33db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Superseded by 1224_005753_chart-survey (305f912a), which GT3 runs. GT6 stopped here; the rows below are 77dd33db's.**

test_map_truth on 77dd33db: MT3 is red (the Flagon has no name on the chart as it opens), and then the test reads `flagon["at"]` of an empty dictionary (test_map_truth.gd:215), a SCRIPT ERROR after which it never ends. GT6 stopped it after 1096 s. MT7 to MT11 were not reached. A guard in the test (skip the click when `flagon` is empty) would let it end by itself.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_truth | 77dd33db | **FAIL** rc=-15 | 1096 | 3.3 | 1 |
| test_hud_layout | 77dd33db | pass | 32 | 2.3 | 0 |
| test_item_loop | 77dd33db | pass | 36 | 2.3 | 0 |
| test_player_screens [--fixed-fps 30] | 77dd33db | pass | 36 | 2.1 | 0 |

**test_map_truth** @ 77dd33db (rc=-15, 1096 s)
```
CHECK FAIL MT3: the Flagon stands on the chart by its name as it opens 
SCRIPT ERROR: Invalid access to property or key 'at' on a base object of type 'Dictionary'.
```
