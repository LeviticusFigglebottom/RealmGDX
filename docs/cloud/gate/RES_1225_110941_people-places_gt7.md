# RES 1225_110941_people-places_gt7
- **in work, 2 to go**, GT7, 2026-12-25 11:50 UTC. claude/prod-people-places 8faaa7444. **Taken by GT7, 11:20 UTC: test_every_script_loads, test_place_looks, test_said_gestures, test_court_day, test_court_day_keys, test_assembly, test_in_stocks, test_trouble, test_greetings, test_hamlet_people_names, test_seats, test_skirts, test_m2_fixes, test_grammar_fixes, test_place_folk, test_elbows, test_arm_clear, test_home_land, test_shipped_cache, test_npc_kits.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **17 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 4 suites.

## Red
- `test_court_day` rc 1, 225 s, 0 SCRIPT ERROR, peak 4378 MB, 1 beside at start
    - [FAIL] [D1] a case chosen at the bench is called; nobody stands there yet, nothing can be judged -- called, moved 0.64, card false

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 8faaa7444 | pass | 163 | 3.1 | 0 |
| test_place_looks | 8faaa7444 | pass | 129 | 3.0 | 0 |
| test_said_gestures | 8faaa7444 | pass | 50 | 3.1 | 0 |
| test_assembly | 8faaa7444 | pass | 58 | 3.1 | 0 |
| test_in_stocks | 8faaa7444 | pass | 52 | 3.1 | 0 |
| test_court_day_keys | 8faaa7444 | pass | 455 | 4.8 | yes |
| test_greetings | 8faaa7444 | pass | 56 | 3.1 | 0 |
| test_hamlet_people_names | 8faaa7444 | pass | 50 | 3.1 | 0 |
| test_seats | 8faaa7444 | pass | 73 | 3.1 | 0 |
| test_trouble | 8faaa7444 | pass | 145 | 4.2 | yes |
| test_grammar_fixes | 8faaa7444 | pass | 52 | 3.1 | 0 |
| test_skirts | 8faaa7444 | pass | 143 | 3.1 | 0 |
| test_elbows | 8faaa7444 | pass | 119 | 3.2 | 0 |
| test_place_folk | 8faaa7444 | pass | 147 | 3.1 | 0 |
| test_arm_clear | 8faaa7444 | pass | 66 | 3.1 | 0 |
| test_m2_fixes | 8faaa7444 | pass | 363 | 5.3 | yes |
| test_npc_kits | 8faaa7444 | pass | 48 | 3.1 | 0 |
