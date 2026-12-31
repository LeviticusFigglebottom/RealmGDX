# Result 1231_212323_quests-w_gt8 (FINAL, 22:33 UTC, by GT8)
- branch: claude/prod-quests-perf-trial1-p4@3726d4e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_orientation_card_moves_on | PASS | 0 | 186 | 0 | 0 |
| test_orientation_line | PASS | 0 | 68 | 0 | 0 |
| test_orientation_live | PASS | 0 | 358 | 0 | 0 |
| test_orientation_save_and_multislot | PASS | 0 | 76 | 0 | 1 |
| test_own_past | **FAIL** | 4 | 785 | 0 | 0 |
| test_wagon_and_boy | PASS | 0 | 229 | 0 | 0 |

**test_orientation_card_moves_on** (rc=0, 186 s)
```
```

**test_orientation_line** (rc=0, 68 s)
```
```

**test_orientation_live** (rc=0, 358 s)
```
```

**test_orientation_save_and_multislot** (rc=0, 76 s)
```
```

**test_own_past** (rc=4, 785 s)
```
  [FAIL] OP3 he has said that he goes -- { "heard": 1, "spoke": 1 }
  [FAIL] OP3 the row is on the page, and they do not begin with it -- [["scene:row:bed", "scene:row:go_late", "scene:row:no", "farewell"], "You\'re back. Sit down."]
  [FAIL] OP3 and their own page is there again -- ["scene:row:bed", "scene:row:go_late", "scene:row:no", "farewell"]
  [FAIL] OP8 and nobody of the walked town says he owes them too -- [[], "marta_quillfeather"]
```

**test_wagon_and_boy** (rc=0, 229 s)
```
```

**Taken by GT8, 21:31 UTC: test_wagon_and_boy, test_orientation_line, test_orientation_card_moves_on, test_orientation_save_and_multislot, test_orientation_live, test_own_past.** What is not named here is free.

**test_own_past: the same four rows red (OP3 three, OP8 one) as on 76dd2bb5, and cured on a741b1bf** (all green there, GT6, RES_1231_220901_quests-ii_gt6). This trial 3726d4e5 is older than the cure; nothing of perf's join shows in it. The other five suites are green, so the join with perf brings nothing red here.

