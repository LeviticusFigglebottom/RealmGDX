# Result 1224_193655_weapons_gt3 (part, 1 to come, 19:53 UTC, by GT3)
- branch: claude/prod-weapons-aim @ 295be02a1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_shot_as_drawn, test_yard_lessons_near

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arms_worn | PASS | 5 | 0.3 | 3 |
| test_at_ease | PASS | 288 | 2.1 | 3 |
| test_shot_as_drawn | PASS | 455 | 3.3 | 3 |
| test_yard_lessons_near | **red** | 668 | 3.2 | 3 |

test_yard_lessons_near:
```
  [FAIL] YN5 fp: pressed looking past him and turned onto him, it strikes at { 1.0: false, 2.0: true, 4.0: false } m
  [FAIL] YN5 fp: turned away before it leaves, it goes where he looks (13 degrees off) and spares him
SUMMARY: 34/36 PASS, 2 FAIL
```
