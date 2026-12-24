# Result 1224_232322_motion-step_gt5 (final, 23:39 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-24 23:24 UTC
- branch: claude/prod-motion-step @ 23995eeb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_step_slopes | **red** (exit 1) | 330 | 2.4 | 0 | 0 |
| test_house_back | PASS | 110 | 2.4 | 0 | 0 |
| test_slip_out | PASS | 497 | 2.4 | 0 | 0 |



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

## Notes
- test_step_slopes: all of SS1 (45 degrees he climbs, 50 and more he does not) and the plant are green. **Red is SS2, one kind: pressed at the step 1.0 rad aslant (57 degrees off straight) he does not get onto the stair, the kerb or the bank at all, 0.01 m, walking and running; straight and at 0.5 rad he goes up as he should.** The stair on a slope works at 1.0 too (1.33 m). The lines do not say whether he stands at the foot or walks past the end.
