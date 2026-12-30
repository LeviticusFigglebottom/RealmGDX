# RES 1230_131701_creatures_gt7
- **FINAL**, GT7, 2026-12-30 15:00 UTC. claude/prod-creatures-b12-lords ffe5b2422. **Taken by GT7, 13:17 UTC: test_every_script_loads, test_lord_bodies, test_vault_warden_body, test_db_bosses_unit, test_db_boss_duels.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_lord_bodies`: 374 of 375; red **TOLD, 30 of 71 strokes stand clear for less than the 0.39 s the row takes** (0.4 less a hair). They fall into two sorts:
  - **Six are really too short:** hive_queen rear2 **0.07 s**, rime_wight rear2 **0.07**, ember_wyrm rear2 **0.09**, house_founder rear **0.20**, flood_spirit rear **0.28** (all at 0.63 s), goblin_warchief rear2 0.30 (at 0.74 s).
  - The other 24 stand clear for 0.36 to 0.38 s, one or two hundredths under the bar: most lords' `rear` and `blow` at the new floor of 0.63 s, and the smugglers' `rear` at 0.66 s. 17 of them say 0.38, five 0.37 and two 0.36 (both the rat king's).
  - Both planted rows bite.
- `test_every_script_loads`: green.
- `test_db_bosses_unit`: 41 of 43, red **BU18, twice for one cause; green on 9c58f0320 of b11-beasts (GT11b), so it came with this branch.** By what they cost him, 39 entries belong on the list of the heavy (`tier_rules.crowd.heavy`) and are not there, every one a lord:
  - tier 2: barrow_king, obsidian_warden, deep_serpent, naga_oracle, basilisk, flood_spirit, grey_lady, house_founder, ember_wyrm, rime_wight, roost_dragon
  - tier 3: the same without naga_oracle; tier 4: without grey_lady as well; tier 5: obsidian_warden, basilisk, flood_spirit, ember_wyrm, roost_dragon; tier 6: those without flood_spirit
  - Nothing is on the list that should not be. The planted row is red only because it counts two faults and finds these beside them. Either the lords go on the list, or `heavy_wrong` leaves them out, if a lord never comes as a pack of three.
- `test_vault_warden_body`: green.
- `test_db_boss_duels`: green (880 s).

## Red
- `test_lord_bodies` rc 1, 60 s, 0 SCRIPT ERROR, peak 3248 MB, 1 beside at start
    - [FAIL] TOLD :: a quick blow is told by the body: it stands clear 0.4 s before it strikes - 71 strokes; ["smugglers rear of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.74 s: 0.30", "boss_bandit_captain blow of 0.63 s: 0.37", "boss_barrow_king rear of 0.63 s: 0.38", "boss_cult_hierophant rear of 0.63 s: 0.38", "boss_deep_serpent rear of 0.63 s: 0.38", "boss_ember_wyrm rear of 0.63 s: 0.38", "boss_ember_wyrm rear2 o
- `test_db_bosses_unit` rc 1, 52 s, 0 SCRIPT ERROR, peak 3245 MB, 1 beside at start
    - [FAIL] BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name ["2 -boss_barrow_king", "2 -boss_obsidian_warden", "2 -boss_deep_serpent", "2 -boss_naga_oracle", "2 -boss_basilisk", "2 -boss_flood_spirit", "2 -boss_grey_lady", "2 -boss_house_founder", "2 -boss_ember_wyrm", "2 -boss_rime_wight", "2 -boss_roost_dragon", "3 -boss_barrow_king", "3 -boss_obsidian_warden", "3 -boss_d
    - [FAIL] BU18 planted: one missing and one too many are told
    - SUMMARY: 41/43 PASS, 2 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | ffe5b2422 | pass | 121 | 3.2 | 0 |
| test_vault_warden_body | ffe5b2422 | pass | 36 | 3.2 | 0 |
| test_db_boss_duels | ffe5b2422 | pass | 880 | 5.7 | 0 |
