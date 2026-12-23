# Result 1223_021203_perf-save (part, 02:49 UTC, by GT3; 6 of 16)
- branch: claude/prod-perf-savecopy @ 66e1645d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_save_behind_play | PASS | 41 | 1.4 |
| test_valley_save_behind_play | PASS | 101 | 4.4 |
| test_save_released_formats | PASS | 32 | 1.3 |
| test_save_scale_recovery_and_migration | PASS | 4 | 0.2 |
| test_save_memory | PASS | 123 | 2.8 |
| test_quests_integrated | **red** | 52 | 0.4 |

test_quests_integrated:
```
[FAIL] [M4-Q2] old_empire seed 1 y0 hash matches golden (0x70b775e428ccd866) & ChronicleView is read-only/seed-free
INTEGRATED QUESTS SUITE: FAIL (63/64 passed, failed=1, 49361 ms)
```

## Notes
- test_quests_integrated M4-Q2 is old: claude/one 53349156 and claude/prod-worldgen2 05c7bd30 have the same single red (the pinned hash 0x70b775e428ccd866 of old_empire seed 1). Nothing of this branch.
