# Result 1230_131423_perf-hubold_gt5 (final, 13:20 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 13:15 UTC
- branch: claude/prod-perf-r3-old @ 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hub_window_rule | **red** (exit 12) | 53 | 3.1 | 0 | 0 |

### test_hub_window_rule: failing lines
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
```

## Notes
- **Yes, it is old: test_hub_window_rule is red on 86ae5988, 12 of 32 rows,** the same three at each of four window sizes, and always the map tab: its page is 1408 x 644 (1304 x 644 at 1440 x 900) where the journal's is 1108 x 588. Run once: these are sizes, with no clock in them.
