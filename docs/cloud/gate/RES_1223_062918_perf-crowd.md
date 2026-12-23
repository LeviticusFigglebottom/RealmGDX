# Result 1223_062918_perf-crowd (final, 10:28 UTC, by GT5; 4 of 4)
- branch: claude/prod-perf-fauna @ 6b9b2aab; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_settlement_actors | PASS | 37 | 1.5 | 0 | 0 |
| test_settlement_doors | PASS | 311 | 3.4 | 0 | 0 |
| test_settlement_reasons | PASS | 182 | 2.7 | 0 | 0 |
| test_walk_smooth | PASS | 901 | 5.9 | 0 | 0 |



## Notes
- Run on the branch tip 6b9b2aab (2f5cbb64 plus the mend of test_herds_unseen). test_herds_unseen on this commit: RES_1223_063246_perf-herds2.
