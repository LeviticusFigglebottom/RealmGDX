# RES 1230_131701_creatures_gt7
- **in work, 2 to go**, GT7, 2026-12-30 13:22 UTC. claude/prod-creatures-b12-lords ffe5b2422. **Taken by GT7, 13:17 UTC: test_every_script_loads, test_lord_bodies, test_vault_warden_body, test_db_bosses_unit, test_db_boss_duels.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_lord_bodies`: 374 of 375; red **TOLD, 30 of 71 strokes stand clear for less than the 0.39 s the row takes** (0.4 less a hair). They fall into two sorts:
  - **Six are really too short:** hive_queen rear2 **0.07 s**, rime_wight rear2 **0.07**, ember_wyrm rear2 **0.09**, house_founder rear **0.20**, flood_spirit rear **0.28** (all at 0.63 s), goblin_warchief rear2 0.30 (at 0.74 s).
  - The other 24 stand clear for 0.36 to 0.38 s, one or two hundredths under the bar: most lords' `rear` and `blow` at the new floor of 0.63 s, and the smugglers' `rear` at 0.66 s. One step more in `tell_s`, or 0.38 as the bar, settles all of them but the few at 0.36 and 0.37.
  - Both planted rows bite.
- `test_every_script_loads`: green.

## Red
- `test_lord_bodies` rc 1, 60 s, 0 SCRIPT ERROR, peak 3248 MB, 1 beside at start
    - [FAIL] TOLD :: a quick blow is told by the body: it stands clear 0.4 s before it strikes - 71 strokes; ["smugglers rear of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.74 s: 0.30", "boss_bandit_captain blow of 0.63 s: 0.37", "boss_barrow_king rear of 0.63 s: 0.38", "boss_cult_hierophant rear of 0.63 s: 0.38", "boss_deep_serpent rear of 0.63 s: 0.38", "boss_ember_wyrm rear of 0.63 s: 0.38", "boss_ember_wyrm rear2 o

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | ffe5b2422 | pass | 121 | 3.2 | 0 |
| test_vault_warden_body | ffe5b2422 | pass | 36 | 3.2 | 0 |
