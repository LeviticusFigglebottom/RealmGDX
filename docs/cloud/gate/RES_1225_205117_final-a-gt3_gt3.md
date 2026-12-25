# Result 1225_205117_final-a-gt3_gt3 (final, 22:01 UTC, by GT3)
- branch: claude/cloud-z-final @ 86ae59887; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_place_worth: the "SCRIPT ERROR 1" is only the wording of its row WO7, 0 real ones. test_country_settings, test_quit_while_loading and test_closed_in_the_valley are GT8's.
test_closed_in_the_valley: GT8 has one red row (CV3, the plant) and runs the base 2671836802; GT3 repeats it here on 86ae5988 with little beside it.

data_tools: gate "audio_audit tests" is red in the full run only because this fresh box had no scipy (ModuleNotFoundError at import). With scipy installed the same gate on the same tree: 25 passed. Not the game's.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_country_kept, test_place_worth

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 2091 | 2.8 | 2 |
| test_closed_in_the_valley | **red** | 1311 | 7.1 | 1 |
| test_country_kept | PASS | 723 | 4.7 | 0 |
| test_every_script_loads | PASS | 169 | 3.1 | 1 |
| test_place_worth | PASS | 246 | 4.5 | 1 |
| test_wide_bodies | PASS | 622 | 3.5 | 2 |

data_tools:
```
-- FAIL: audio_audit tests (0 s)
=================================== FAILURES ===================================
FAILED tools/ci/test_list_guard/tests/test_test_list_guard.py::test_repo_is_clean
-- FAIL: test_list_guard tests (planted faults) (1 s)
-- FAIL: test_list_guard (every listed test can run and end) (0 s)
FAILED: audio_audit tests
FAILED: test_list_guard tests (planted faults)
FAILED: test_list_guard (every listed test can run and end)
```

test_closed_in_the_valley:
```
FAIL CV3 planted, the sheets left at work: the engine finds [] (CLOSED after 1.0 s: 2 sheets of the map at work)
CLOSED IN THE VALLEY: FAIL (1)
```
