# Result 0101_062512_quests-zo_gt3 (FINAL, 06:33 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 5eb1be25a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL on 5eb1be25a9: test_one_truth green, whole (OT8 with it). test_task_card_live red in four checks.** It was green on ac61d05045 (GT3, 06:10 UTC, the test before its change).
```
PASS: TK1 the journal takes the task
PASS: TK1 and it comes up, word for word (A new task / Wilkin's Wagon)
PASS: TK1 once, with one chime (1)
PASS: TK1 no toast says it as well (1, 1)
PASS: TK7 it takes the letters' size from his settings
PASS: TK7 (1600, 900) at 1.00: [P: (480.0, 194.0), S: (640.0, 332.0)] stands whole on (1600.0, 900.0)
PASS: TK7 it takes the letters' size from his settings
PASS: TK7 (914, 514) at 1.75: [P: (137.0, 119.0), S: (640.0, 332.0)] stands whole on (914.0, 514.0)
PASS: TK5 he walks while it is up (4.9 m)
PASS: TK5 and then it is gone by itself (8.8 s more)
PASS: TK2 over a talk it waits
PASS: TK2 and comes when the talk is over, with the new aim
PASS: TK2 a page hides it, and it comes back
PASS: TK2 a step he is past does not come after the newer one ["", "Go to bed."]
PASS: TK3 a click sends it away
PASS: TK3 and the sword stays where it is (0)
FAIL: TK2 the second one comes after the first
FAIL: TK4 Esc sends it away, and no pause menu opens
FAIL: TK3 the next click is a blow again
FAIL: TK4 the journal's key opens the journal
PASS: TK6 no card stands in the corner
```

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
