# RES 0101_022201_t-player2-lives-p4_gt7
- **in work, 2 to go**, GT7, 2027-01-01 03:17 UTC. claude/cloud-t-as-player-p4 eb1142ca4. **Taken by GT7, 02:24 UTC: test_life_family_home, test_life_law, test_w_ledger_law, test_life_skills, test_life_factions, test_fix_crime, test_fix_forge, test_fix_lessons.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 5 suites.

## Red
- `test_life_skills` rc 1, 209 s, 0 SCRIPT ERROR, peak 5168 MB, 1 beside at start
    - FAIL SK10 quick load puts back skills, smithing, purse and lessons as saved; no toasts from the load; the felt numbers are back  [moved=false bound_back=true toasts_after_load=[] saved={ "blade_xp": 1170, "short_xp": 27, "craft": 41.5, "coin": 96, "taken": 1, "spent": 60 } back={ "blade_xp": 1170, "short_xp": 27, "craft": 41.5, "coin": 96, "taken": 1, "spent": 60 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_life_family_home | eb1142ca4 | pass | 312 | 5.2 | yes |
| test_life_law | eb1142ca4 | pass | 479 | 5.3 | yes |
| test_w_ledger_law | eb1142ca4 | pass | 368 | 5.3 | 0 |
| test_life_skills -- REALM_TEST_AS_BEFORE=1 | eb1142ca4 | pass | 173 | 5.1 | yes |
| test_fix_crime | eb1142ca4 | pass | 269 | 5.0 | yes |
| test_fix_forge | eb1142ca4 | pass | 143 | 5.0 | 0 |
