# Result 1230_194808_worldgen_gt3 (final, 20:33 UTC, by GT3)
- branch: claude/prod-worldgen-four-try10 @ 27cff3aa4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_dress and test_quarter_edge_places: ALL GREEN on 27cff3aa4a.** They had 1 breach and 5 faults on 6284501fce, 3 and 10 on 94544f55ee. The placement lines of try9 are GT14's.

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_quarter_edge_places | PASS | 720 | 3.2 | 2 |
| test_settlement_dress | PASS | 318 | 3.2 | 2 |
