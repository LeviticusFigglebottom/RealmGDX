# Result 1224_232322_motion-step_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-motion-step @ 23995eeb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 23:24 UTC, all three.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_step_slopes [--fixed-fps 60] | 23995eeb | **FAIL** rc=1 | 205 | 2.5 | 0 |
| test_house_back [--fixed-fps 60] | 23995eeb | pass | 50 | 2.5 | 0 |

**test_step_slopes [--fixed-fps 60]** @ 23995eeb (rc=1, 205 s)
```
FAIL SS2 walking, stair: [3.01, 3.01, 3.01, 0.01] m up
FAIL SS2 walking, kerb: [1.22, 1.22, 1.22, 0.01] m up
FAIL SS2 walking, bank: [9.21, 9.21, 9.21, 0.01] m up
FAIL SS2 running, stair: [3.01, 3.01, 3.01, 0.01] m up
FAIL SS2 running, kerb: [1.22, 1.22, 1.22, 0.01] m up
FAIL SS2 running, bank: [9.2, 9.21, 9.21, 0.01] m up
STEP SLOPES FAIL, 6 fails
```
