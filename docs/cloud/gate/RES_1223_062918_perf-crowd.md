# Result 1223_062918_perf-crowd (partial, 06:33 UTC, by GT5; 1 of 5)
- branch: claude/prod-perf-fauna @ 6b9b2aab; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_settlement_actors | PASS | 37 | 1.5 | 0 | 0 |

Still to come: test_settlement_doors, test_settlement_reasons, test_walk_smooth, test_herds_unseen

## Notes
- Run on the branch tip 6b9b2aab (2f5cbb64 plus the mend of test_herds_unseen); test_herds_unseen added by GT5 for its first run there.
