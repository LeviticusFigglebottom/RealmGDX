# RES 1225_115507_perf-same1_gt7
- **in work, 1 to go**, GT7, 2026-12-25 13:03 UTC. claude/prod-perf-plan-cmp bd52a9de5. **Taken by GT7, 12:38 UTC: test_place_asks.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_place_asks | bd52a9de5 | pass | 113 | 3.1 | 0 |
| plan_cmp -- old 3 to 5 | ? | pass | 287 | 3.1 | 0 |
| plan_cmp -- old 6 to 8 | ? | pass | 279 | 3.1 | 0 |
