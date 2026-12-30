# Result 1229_225436_motion-dry-before_gt11b (whole, 02:03 UTC, by GT11's second session)
- branch: claude/cloud-mq-wishes-r29 @ 6cde800646; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken whole; the same suite on 571b95c0 (1230_001013_motion-dry2) runs beside it for the comparison.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_n_water_rules | 6cde800646 | pass | 107 | 4.3 | 0 | 0 | 1 |
