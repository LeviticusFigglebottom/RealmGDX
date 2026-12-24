# Result 1224_011458_one-playtest3_f (part, 6 to come, 01:35 UTC, by GT3)
- branch: claude/pc-playtest3 @ 647215013; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_enlist_absent, test_enlist_fell

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1055 | 2.1 | 3 |
| test_enlist_absent | PASS | 173 | 3.3 | 2 |
| test_enlist_fell | PASS | 226 | 3.3 | 2 |
| test_m6_integrated | PASS | 41 | 2.1 | 3 |
| test_ui_safe_zone | PASS | 46 | 2.4 | 3 |

data_tools:
```
-- FAIL: fork_drift doc check (--no-git) (6 s)
-- FAIL: voice_lint check (VOICE.md 7: no new findings per file) (8 s)
=================================== FAILURES ===================================
copy_write_lint: FAIL, 1
FAILED tools/copy_write_lint/tests/test_copy_write_lint.py::test_the_game_is_clean
-- FAIL: copy_write_lint tests (3 s)
copy_write_lint: FAIL, 1
-- FAIL: copy_write_lint check (no write lost in a cast) (3 s)
=================================== FAILURES ===================================
FAILED tools/l10n_lint/tests/test_key_usage.py::test_repo_is_clean - Assertio...
-- FAIL: l10n_lint tests (9 s)
-- FAIL: l10n key_usage (B9: every en_ui key used or allow-listed) (2 s)
FAILED: fork_drift doc check (--no-git)
FAILED: voice_lint check (VOICE.md 7: no new findings per file)
FAILED: copy_write_lint tests
FAILED: copy_write_lint check (no write lost in a cast)
FAILED: l10n_lint tests
FAILED: l10n key_usage (B9: every en_ui key used or allow-listed)
```
