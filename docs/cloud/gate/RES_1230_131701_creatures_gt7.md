# RES 1230_131701_creatures_gt7
- **in work, 3 to go**, GT7, 2026-12-30 13:22 UTC. claude/prod-creatures-b12-lords ffe5b2422. **Taken by GT7, 13:17 UTC: test_every_script_loads, test_lord_bodies, test_vault_warden_body, test_db_bosses_unit, test_db_boss_duels.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_lord_bodies` rc 1, 60 s, 0 SCRIPT ERROR, peak 3248 MB, 1 beside at start
    - [FAIL] TOLD :: a quick blow is told by the body: it stands clear 0.4 s before it strikes - 71 strokes; ["smugglers rear of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.74 s: 0.30", "boss_bandit_captain blow of 0.63 s: 0.37", "boss_barrow_king rear of 0.63 s: 0.38", "boss_cult_hierophant rear of 0.63 s: 0.38", "boss_deep_serpent rear of 0.63 s: 0.38", "boss_ember_wyrm rear of 0.63 s: 0.38", "boss_ember_wyrm rear2 o

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | ffe5b2422 | pass | 121 | 3.2 | 0 |
