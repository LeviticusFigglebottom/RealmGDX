# Result 1225_205117_final-a-gt3_gt3 (final, 22:12 UTC, by GT3)
- branch: claude/cloud-z-final @ 86ae59887; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**country_kept, every_script_loads, place_worth, wide_bodies green. data_tools 109 of 112: one real cause, a line of a list, nothing of the game. closed_in_the_valley: all nine rows of the game green, only the planted row is red.**

**data_tools**
- `test_list_guard` and its tests (2 gates) are RED and the joins did it: plain 2671836802 has 0 findings, 86ae5988 has one, "G5 tests/ui/test_pages_new_day.gd stands in no list". Cause: `tools/ci/run_godot_headless_ci.ps1:1179`, the row named test_pages_new_day starts `test_pages_ahead.gd` (from f695b909af, claude/prod-perf-pagesday). Cure, tried in a scratch copy: name `res://tests/ui/test_pages_new_day.gd` there; then 0 findings and 7 of 7. Not pushed: I hold no code. Until then whoever runs that row by its name runs the wrong test; GT9 ran the right file by hand and it is green on 4efd5919 (part g).
- `audio_audit tests` is red in the full run only because this fresh box had no scipy (ModuleNotFoundError). With scipy, same tree, by itself: 25 passed. The one row of ui_art that was left out for the same reason passes too.

**test_closed_in_the_valley**, the repeat of GT8's red: CV1 and CV2 (closed after 1, 3 and 8 s: ends with 0, nothing left at work) are green here again. CV3, the planted fault, is red, and for another reason than a fast miss: the planted game printed no end and stood still for over 13 minutes, its main thread and its four workers all waiting (no CPU used). **I stopped that child by hand**, so its row and the 1311 s of the suite are not the test's own; its log so far says nothing of the pool. Only the plant leaves the sheets at work; the game's own way of closing does not.

test_place_worth: the "SCRIPT ERROR" its log holds is only the wording of its row WO7. test_country_settings, test_quit_while_loading and the first run of test_closed_in_the_valley are GT8's.

**The plant of closed_in_the_valley, six times more, each by itself (`-- after=1.0 --planted`, two at a time, a limit of 200 s):** 6 of 6 print "CLOSED after 1.0 s: 2 sheets", "LEFT 2" and then never end; none gets as far as the engine's word about the pool. So on this box CV3 is red each time because the planted game hangs, not by chance. Not measured: the same on plain 2671836802, so whether it is new is open. For the next session: CV3 should give its child a time limit and count "hangs" as found, too.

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
