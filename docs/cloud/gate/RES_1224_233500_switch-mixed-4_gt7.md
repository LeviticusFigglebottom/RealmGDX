# RES 1224_233500_switch-mixed-4_gt7
- **FINAL**, GT7, 2026-12-25 20:13 UTC. claude/pc-country-on 4d04747b0 since 00:06 UTC, claude/cloud-t-switch d7bfed25c before (T, INBOX; every row says its commit), REALM_REGION unset (the open country ON). **Taken by GT7, 01:08 UTC the last of them: test_valley_load_stress_long.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_valley_load_stress_long | 4d04747b0 | pass | 653 | 4.3 | yes |
