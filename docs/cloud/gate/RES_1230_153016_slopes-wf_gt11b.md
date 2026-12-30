# Result 1230_153016_slopes-wf_gt11b (part, 1 to come, 15:42 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ a7e630f3c2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 15:31 UTC: the suites named here; what nobody has named is free.

Still to come: test_work_free

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_ledge | a7e630f3c2 | pass | 81 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | a7e630f3c2 | pass | 127 | 3.0 | 0 | 0 | 2 |
| test_slip_out | a7e630f3c2 | pass | 231 | 3.0 | 0 | 0 | 2 |
