# Result 1225_082714_motion-water4_gt5 (partial, 08:53 UTC, by GT5; 4 of 8)
- taken by GT5, 2026-12-25 08:28 UTC
- branch: claude/prod-motion-water @ 41a262ad; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_swim_pose | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_climb_out | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_swim_and_needs | PASS | 43 | 2.8 | 320 | 0 |
| test_line_climb | **red** (exit 1) | 1 | 0.0 | 1 | 0 |

Still to come: test_coverage, test_leap_out, test_shoulder_closed, test_figure_bones

### test_swim_pose: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

### test_climb_out: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

### test_line_climb: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

## Notes
- test_test_coverage: there is no suite of that name; test_coverage (game/dialogue/tests) is taken for it. If another was meant, name it here.
