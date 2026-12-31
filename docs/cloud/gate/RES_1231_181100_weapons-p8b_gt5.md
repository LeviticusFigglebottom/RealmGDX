# Result 1231_181100_weapons-p8b_gt5 (partial, 18:33 UTC, by GT5; 1 of 7)
- taken by GT5, 2026-12-31 18:15 UTC
- branch: claude/prod-weapons-p8 @ 66d2d4b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_whole_or_gone | **red** (exit 1) | 104 | 3.4 | 0 | 0 |

Still to come: test_tight_camera, test_rig, test_near_things, test_big_foe_camera, test_wall_camera, test_followups

### test_whole_or_gone: failing lines
```
  [FAIL] WG4 :: a host without one: 1 ticks, the worst: 0.75 m, looks round on the stair after 0.10 s, own view 0.00, faded 0.00, arm 0.72
```

## Notes
- test_whole_or_gone: 10 of 11 green, against 7 on 0d01e58d. Left is WG4 in the host without a view of its own: one leap of 0.75 m (0.45 allowed), as he looks round on the stair.
