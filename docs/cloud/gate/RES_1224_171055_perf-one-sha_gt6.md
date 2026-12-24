# Result 1224_171055_perf-one-sha_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-perf-arrive @ 118f6fbc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_roadside, test_no_read_back, test_finished_houses, test_town_variants, 19:08 UTC. **What is not named here is not mine.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_roadside | 118f6fbc | pass | 62 | 2.9 | 0 |
| test_town_variants | 118f6fbc | pass | 64 | 2.4 | 0 |

