# Result 1230_122859_perf-wake1_gt4 (part, 12:46 UTC, 1 to come)
- branch: claude/prod-perf-wake; run on 8427cfcb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_player_screens | --fixed-fps 30 | PASS | 59 | 3.0 | 0 | - | 8427cfcb |
| test_pages_ahead | - | PASS | 188 | 4.4 | 0 | - | 8427cfcb |
| test_hub_window_rule | - | RED (exit 12) | 62 | 3.1 | 0 | - | 8427cfcb |
| test_pages_after_load | - | PASS | 359 | 4.7 | 0 | - | 8427cfcb |

test_hub_window_rule, the failing lines:
```
  [FAIL] 1280x720: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the window rectangle is the same on all ten tabs ([P: (477.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the page area is one rectangle on all ten tabs ([P: (513.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1440x900: the window rectangle is the same on all ten tabs ([P: (130.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the header and the tab row do not move between tabs -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the page area is one rectangle on all ten tabs ([P: (166.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
HUB_WINDOW_RULE_SUMMARY: passed=20 failed=12
```

To come: test_town_inn_bed
