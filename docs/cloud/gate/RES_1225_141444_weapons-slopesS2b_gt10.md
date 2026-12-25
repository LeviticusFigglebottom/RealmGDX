# Result 1225_141444_weapons-slopesS2b_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 9a2d7579; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 14:36 UTC, whole, nine suites.** No import is needed.

**The two red rows, neither from the slopes' work:**
- test_awareness_eye AE8 (the feedback line lies over the eye at the smallest and largest text): cured by 43057531b8 on T's side, which batch 9 holds (green on 9ea60e94) and this branch does not.
- test_shut_leaf, SLP planted, "a leaf felt as thin as it is: 0 ways lead through": the planted fault finds nothing to show in the doors this run drew. The same row was red on 5a01a191; the rows about the real leaf are green, 7 of 7.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_vault_way_up | 9a2d7579 | pass | 134 | 4.8 | 0 |
| test_dg_ways_ground_e2e | 9a2d7579 | pass | 331 | 4.8 | 0 |
| test_shot_as_drawn | 9a2d7579 | pass | 317 | 4.4 | 0 |
| test_house_back [--fixed-fps 60] | 9a2d7579 | pass | 44 | 3.1 | 0 |
| test_slip_out [--fixed-fps 60] | 9a2d7579 | pass | 257 | 3.1 | 0 |
| test_shut_leaf | 9a2d7579 | **FAIL** rc=1 | 148 | 3.5 | 0 |
| test_awareness_eye | 9a2d7579 | **FAIL** rc=1 | 122 | 4.2 | 0 |
| test_pressed_home | 9a2d7579 | pass | 40 | 3.1 | 0 |
| test_step_room | 9a2d7579 | pass | 42 | 3.1 | 0 |

**test_shut_leaf** @ 9a2d7579 (rc=1, 148 s)
```
  [FAIL] SLP planted, a leaf felt as thin as it is: 0 ways lead through
SUMMARY: 7 passed, 1 failed
```

**test_awareness_eye** @ 9a2d7579 (rc=1, 122 s)
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["feedback (ActionFeedbackBanner) x awareness (AwarenessEye)"]]
```
