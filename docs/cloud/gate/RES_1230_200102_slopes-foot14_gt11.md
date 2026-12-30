# Result 1230_200102_slopes-foot14_gt11 (part, 2 to come, 20:10 UTC, by GT11)
- branch: claude/prod-slopes-falls @ edb4bd56; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 20:06 UTC: both suites.**

Still to come: test_falls_footing, test_falls_rim (again)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_falls_rim | edb4bd56 | **FAIL** rc=1 | 145 | 4.3 | 0 | 0 | 2 |

**test_falls_rim** @ edb4bd56 (rc=1, 145 s)
```
FAIL FR6 planted, told only so far as a metre and a half from the river's line: 0 places
test_falls_rim: 1 FAILED
```
