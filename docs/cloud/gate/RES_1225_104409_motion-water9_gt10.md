# Result 1225_104409_motion-water9_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ f2af7c01; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 10:44 UTC: test_leap_out, test_horse_river_country, data_tools.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_leap_out | f2af7c01 | pass | 134 | 3.2 | 0 |
| test_horse_river_country | f2af7c01 | pass | 205 | 4.6 | 0 |
| data_tools | f2af7c01 | **FAIL** rc=1 | 1272 | 2.8 | 0 |

**data_tools** @ f2af7c01 (rc=1, 1272 s)
```
-- FAIL: audio_audit tests (0 s)
-- FAIL: audio_synth kit tests (0 s)
-- FAIL: level_audit (made sounds held to data/audio/mix.json) (1 s)
-- FAIL: music_synth tests (instruments, composition, files) (0 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
-- FAIL: mod_lint tests (350 s)
=================================== FAILURES ===================================
FAILED tools/l10n_lint/tests/test_literal_lint.py::test_repo_keeps_its_baseline
-- FAIL: l10n_lint tests (28 s)
=================================== FAILURES ===================================
FAILED tools/ci/test_list_guard/tests/test_test_list_guard.py::test_repo_is_clean
-- FAIL: test_list_guard tests (planted faults) (2 s)
-- FAIL: test_list_guard (every listed test can run and end) (0 s)
-- FAIL: l10n literal_lint (A79: no new player words in code) (17 s)
FAILED: audio_audit tests
FAILED: audio_synth kit tests
FAILED: level_audit (made sounds held to data/audio/mix.json)
FAILED: music_synth tests (instruments, composition, files)
FAILED: mod_lint tests
FAILED: l10n_lint tests
FAILED: test_list_guard tests (planted faults)
FAILED: test_list_guard (every listed test can run and end)
FAILED: l10n literal_lint (A79: no new player words in code)
```
