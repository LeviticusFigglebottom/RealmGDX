# Result 1225_041751_perf-ring_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-perf-ring @ a753bf80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 04:31 UTC: test_region_far, test_region_safety.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | a753bf80 | **FAIL** rc=1 | 263 | 5.4 | 0 |
| test_region_safety | a753bf80 | pass | 297 | 4.8 | 0 |

**test_region_far** @ a753bf80 (rc=1, 263 s)
```
FAIL right after the build sky stands under the mountains in 256 of 256 directions, and the card stays
FAIL in the frame the card lifts there is land up to the mountains in all 256 directions (open: 256)
REGION FAR: 2 FAILED (35 checks)
```
