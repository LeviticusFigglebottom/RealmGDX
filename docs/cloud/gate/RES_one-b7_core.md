# RES one-b7_core
- **in work, 313 to go**, GT7, 2026-12-25 04:22 UTC. claude/pc-country-b7 **b94740585** (batch 7, taken by the lead; nobody asked, this fills the gaps between requests by the brief's rule for an empty queue). Its core profile has 855 suites; seen.py calls 843 of 855 RUN: 192 have no green row on any commit it knows, 123 changed themselves since, 528 only stand behind new libraries or other causes. **Only the first two kinds run here, 315 suites, the never green first;** the others wait for a sha that is named final. Rows are free for any runner from the bottom, if named.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| lint_player_singleton | b94740585 | pass | 2 | 0.0 | 0 |
| test_barrow_by_world | b94740585 | pass | 72 | 3.4 | 0 |
