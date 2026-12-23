# Result 1223_105442_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-forms @ 21d79ba3e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_rooms_owed is run on the newer 58325f1f (1223_110312) and not here.

**data_tools: 96 gates pass, 3 fail; save_audit and op_lint are green again, the harbour's and door_fit's nouns are gone.**
- theme_lint (tests and check): `game/world/structures/people_halls.gd`, 24 times the word "iron" in code (lines 176, 183, 311, 532, 558 to 560, 573, 629 to 648, 739, 757 to 760, 1129 ...), baseline 0.
- mod_lint `test_spec_covers_every_open_data_file`: three open data files have no spec, the first `themes/fantasy/structures/boats.json`.

test_region_landforms is green.

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1455 | 2.1 | 3 |
| test_harbour.on_58325f1f | PASS | 168 | 2.0 | 2 |
| test_people_walls.on_58325f1f | PASS | 25 | 0.3 | 2 |
| test_region_landforms | PASS | 194 | 2.7 | 3 |
| test_region_necropolis.on_58325f1f | PASS | 60 | 1.9 | 2 |
| test_region_sites.on_58325f1f | PASS | 165 | 2.8 | 3 |

data_tools:
```
=================================== FAILURES ===================================
FAILED tools/theme_lint/tests/test_theme_lint.py::test_repo_baseline_holds - ...
-- FAIL: theme_lint tests (17 s)
-- FAIL: theme_lint check (no new hardcoded theme nouns/palettes) (6 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
-- FAIL: mod_lint tests (225 s)
FAILED: theme_lint tests
FAILED: theme_lint check (no new hardcoded theme nouns/palettes)
FAILED: mod_lint tests
```
