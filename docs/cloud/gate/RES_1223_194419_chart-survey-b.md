# Result 1223_194419_chart-survey-b (part, 17 to come, by GT6)
- branch: claude/prod-ui-chart-survey @ 77dd33db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 17 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

Taken by GT6, 24 December 01:00 UTC.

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
