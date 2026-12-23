# Result 1223_061124_dungeons (part, 7 to come, by GT6)
- branch: claude/prod-hoard-call @ 507462ce; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **5 pass, 1 red, 7 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_barrow_end, test_barrow_end -- plant=asleep, test_hoard_wakes

The plant asleep of test_barrow_end is caught as wanted (BE9); its plain run and test_hoard_wakes are green; op_lint, lambda_lint and theme_lint are green.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| lambda_lint | pass | 6 | 0 |
| theme_lint check | pass | 6 | 0 |
| op_lint | pass | 64 | 0 |
| test_barrow_end | pass | 92 | 0 |
| test_barrow_end -- plant=asleep | **FAIL** rc=1 | 98 | 0 |
| test_hoard_wakes | pass | 98 | 0 |

**test_barrow_end -- plant=asleep** (rc=1, 98 s)
```
  [FAIL] BE9 opened: heard [], he rises: false; opened again: 0 more
SUMMARY test_barrow_end: 10 passed, 1 failed
```

