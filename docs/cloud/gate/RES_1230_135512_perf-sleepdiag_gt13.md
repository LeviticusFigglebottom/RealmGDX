# Result 1230_135512_perf-sleepdiag_gt13 (finished, 14:26 UTC, by GT13)
- branch: claude/prod-perf-wakediag-8 @ 1049a83025; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 14:20 UTC: test_sleep_diag.** What is not named here is free.
- **0 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 1; runs with leaks or orphans at exit: 0

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_sleep_diag | 1049a83025 | **red, hung after a SCRIPT ERROR** | 195 | 3.0 | 1 | 1 |

### test_sleep_diag
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'String')
          at: _run (res://tests/life/test_sleep_diag.gd:37)
          GDScript backtrace (most recent call first):
```
