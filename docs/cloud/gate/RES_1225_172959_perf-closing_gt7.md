# RES 1225_172959_perf-closing_gt7
- **in work, 2 to go**, GT7, 2026-12-25 17:46 UTC. claude/prod-perf-orphans 9a202aef1. **Taken by GT7, 17:35 UTC: test_every_script_loads, test_closed_in_the_valley, test_closed_in_the_valley:--planted.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 9a202aef1 | pass | 199 | 3.1 | 0 |
