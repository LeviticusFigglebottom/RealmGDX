# Result 0101_062512_quests-zo_gt3 (FINAL, 06:30 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 5eb1be25a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_one_truth

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_one_truth | PASS | 165 | 4.7 | 1 |
| test_task_card_live | **red** | 129 | 4.7 | 1 |

test_task_card_live:
```
  FAIL: TK2 the second one comes after the first
  FAIL: TK4 Esc sends it away, and no pause menu opens
  FAIL: TK3 the next click is a blow again
  FAIL: TK4 the journal's key opens the journal
```
