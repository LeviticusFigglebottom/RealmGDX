# Result 0101_075000_mq-ledger_gt3 (part, 1 to come, 16:08 UTC, by GT3)
- branch: claude/cloud-mq-ledger @ 2aa476b3e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_valley_named.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**data_tools on 2aa476b3ee: red in three checks, all from the new file place_askers.json; every other check green.**

1. quest_sides: a text names a side of the sky. `data/quests/place_askers.json`, reasons.stolen_livestock.ask: "The whole south pasture was empty in the morning. ..."
2. mod_lint tests, test_spec_covers_every_open_data_file: place_askers.json (two places, one of them themes/prehistoric/quests/) is not in the spec.
3. mod_lint parity fixture is stale: `python3 tools/mod_lint/tests/gen_expected.py` (test_expected_fixture_is_current is the same).

test_errands and test_every_script_loads green; test_valley_named and test_pleas_board to come. test_first_hour stands in no file of this tree.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 2098 | 3.0 | 2 |
| test_errands | PASS | 40 | 3.3 | 2 |
| test_every_script_loads | PASS | 120 | 3.4 | 2 |
| test_pleas_board | PASS | 96 | 3.5 | 2 |

data_tools:
```
-- FAIL: quest_sides check (no quest text names a side of the sky) (0 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
FAILED tools/mod_lint/tests/test_mod_lint.py::test_expected_fixture_is_current
-- FAIL: mod_lint tests (727 s)
-- FAIL: mod_lint parity fixture --check (0 s)
FAILED: quest_sides check (no quest text names a side of the sky)
FAILED: mod_lint tests
FAILED: mod_lint parity fixture --check
```
