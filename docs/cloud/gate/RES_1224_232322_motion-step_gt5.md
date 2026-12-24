# Result 1224_232322_motion-step_gt5 (partial, 23:33 UTC, by GT5; 1 of 3)
- taken by GT5, 2026-12-24 23:24 UTC
- branch: claude/prod-motion-step @ 23995eeb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_step_slopes | **red** (exit 1) | 330 | 2.4 | 0 | 0 |

Still to come: test_slip_out, test_house_back

### test_step_slopes: failing lines
```
FAIL SS2 walking, stair: [3.01, 3.01, 3.01, 0.01] m up
FAIL SS2 walking, kerb: [1.22, 1.22, 1.22, 0.01] m up
FAIL SS2 walking, bank: [9.21, 9.21, 9.21, 0.01] m up
FAIL SS2 running, stair: [3.01, 3.01, 3.01, 0.01] m up
FAIL SS2 running, kerb: [1.22, 1.22, 1.22, 0.01] m up
FAIL SS2 running, bank: [9.2, 9.21, 9.21, 0.01] m up
STEP SLOPES FAIL, 6 fails
```
