# Result 1231_181100_weapons-p8b_gt5 (final, 18:52 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-31 18:15 UTC
- branch: claude/prod-weapons-p8 @ 66d2d4b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_whole_or_gone | **red** (exit 1) | 104 | 3.4 | 0 | 0 |

Nothing to come here.

### test_whole_or_gone: failing lines
```
  [FAIL] WG4 :: a host without one: 1 ticks, the worst: 0.75 m, looks round on the stair after 0.10 s, own view 0.00, faded 0.00, arm 0.72
```

## Notes
- test_whole_or_gone: 10 of 11 green, against 7 on 0d01e58d. Left is WG4 in the host without a view of its own: one leap of 0.75 m (0.45 allowed), as he looks round on the stair.
- 66d2d4b0 is replaced by 1724f09a (1231_184457_weapons-p8c); the open rows go on there.
