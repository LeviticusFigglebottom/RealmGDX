# Result 1230_024610_weapons-round2e_gt6 (complete, by GT6)
- branch: claude/prod-weapons-round2-1229 @ 8c6b775f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_defeat_frame, test_fix_defeat, 02:49 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_defeat_frame | 8c6b775f | **FAIL** rc=1 | 233 | 4.8 | 0 |
| test_fix_defeat | 8c6b775f | pass | 572 | 4.8 | 0 |

**test_defeat_frame** @ 8c6b775f (rc=1, 233 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 113 ms, clock 221 ms, an hour's step 0.1 ms]
```
