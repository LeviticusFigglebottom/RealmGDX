# Result 0101_045657_interface-ontip2-p4_gt4 (FINAL)
- branch: claude/prod-interface-on-tip; run on 0f889f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 2

**test_goal_plate on 0f889f95 does not load: ui/tests/test_goal_plate.gd:126, `if not ok(...)`, and `ok()` returns nothing (line 23).** Nothing of it ran. A copy with that one line mended (the condition into a variable, then ok, then return) runs at once; its lines follow.
The copy with that line mended: 12 of 12 green. ontip3 (808ab223) has the same mend; the suite runs there, 0101_050203_interface-ontip3-p4.
FINAL
test_every_script_loads on 0f889f95: that one script only, mended in 808ab223 (the two commits differ in nothing else), so all else loads.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_goal_plate | - | RED (exit 1) | 3 | 0 | 1 | - | 0f889f95 |
| test_goal_plate (a copy, line 126 mended) | - | PASS | 82 | 3.5 | 0 | - | 0f889f95 |
| test_every_script_loads | - | RED (exit 1) | 274 | 3.5 | 1 | - | 0f889f95 |

test_goal_plate, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot get return value of call to "ok()" because it returns "void".
```

test_goal_plate (a copy, line 126 mended), the lines asked for:
```
ok   GP1 90 plates hold their words, of [1, 2, 3] lines  
ok   GP2 the plate follows the text size both ways  
ok   GP2 planted: a plate too small for its words is caught  
ok   GP3 the goals are found where they are written: 18 of the first line, 15 of the errands  
ok   GP3 the longest goals of the data (119 letters, 3 lines) are whole at the largest text  
ok   GP4 the feedback plate goes back to one line  
ok   GP5 the words of five plates stand on the full of their ground  
ok   GP5 planted: words in the fading rim are caught  
ok   GP6 the plates are as wide as their longest line  
ok   GP6 planted: the old width is caught  
ok   GP6 the words begin on the full ground of five plates  
ok   GP6 planted: the old room at the side is caught  
```

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot get return value of call to "ok()" because it returns "void".
FAIL ES0 4026 scripts load  [res://ui/tests/test_goal_plate.gd]
```
