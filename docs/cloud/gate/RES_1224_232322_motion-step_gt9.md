# Result 1224_232322_motion-step_gt9 (complete, by GT9)
- branch: claude/prod-motion-step @ 23995eeb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 23:24 UTC, all three.**

**test_step_slopes, six rows red, one pattern, SS2 at the steepest slant only:** pressed 1.0 rad (57 degrees) aslant, he comes 0.01 m up the stair, the kerb and the low bank, walking and running alike. Straight on and at 0.5 rad to either side he climbs all three. So a step taken at a sharp slant is refused now, likely because the ground asked for lies, from there, beside the edge, not on top of it. SS1 is whole (50 degrees and more: nobody gets up, walking, running or jumping), SS3's plant is caught, and "stair on a slope" is green at every slant.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_step_slopes [--fixed-fps 60] | 23995eeb | **FAIL** rc=1 | 205 | 2.5 | 0 |
| test_slip_out [--fixed-fps 60] | 23995eeb | pass | 334 | 2.5 | 0 |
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
