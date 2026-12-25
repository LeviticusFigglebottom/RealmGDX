# Result 1225_041751_perf-ring (part, 1 to come, by GT6)
- branch: claude/prod-perf-ring @ a753bf80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 04:18 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | a753bf80 | **FAIL** rc=1 | 213 | 5.3 | 0 |

**test_region_far** @ a753bf80 (rc=1, 213 s)
```
FAIL right after the build sky stands under the mountains in 256 of 256 directions, and the card stays
FAIL in the frame the card lifts there is land up to the mountains in all 256 directions (open: 256)
REGION FAR: 2 FAILED (35 checks)
```
