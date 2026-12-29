# Result 1229_185055_weapons_gt3 (final, 19:00 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 3e13fad31; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

12 of 14. The two reds, read against the test's own limits:
- BP6, calmly: all five throws fly and each costs 5 breath, back before the next; the row wants less than 95.0 and the breath is 95 exactly. A limit missed by nothing, not a fault of the throw.
- BP3 at 30 m: every shot hits (3 of 3), but he looses only three where the row wants four; the last at 1.9 s with 70 breath, and then none for the rest of the twelve seconds. At 10 m the same twelve seconds gave ten. Why he stops is worth a look: his arrows may be used up by the rows before it, or the draw is not taken up again.
The repeat: the same two rows with the same numbers.

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_bow_in_play | **red** | 196 | 4.3 | 1 |
| test_bow_in_play.again | **red** | 200 | 4.3 | 1 |

test_bow_in_play:
```
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 3 of 3 on him ["0.5 s, draw 1.00, breath 90", "1.1 s, draw 1.00, breath 80", "1.9 s, draw 1.00, breath 70"]
  FAIL BP6: one every two seconds: thrown at ["0.2 s (breath 95)", "2.2 s (breath 95)", "4.2 s (breath 95)", "6.2 s (breath 95)", "8.2 s (breath 95)"], breath down to 95
```

test_bow_in_play.again:
```
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 3 of 3 on him ["0.5 s, draw 1.00, breath 90", "1.1 s, draw 1.00, breath 80", "1.9 s, draw 1.00, breath 70"]
  FAIL BP6: one every two seconds: thrown at ["0.2 s (breath 95)", "2.2 s (breath 95)", "4.2 s (breath 95)", "6.2 s (breath 95)", "8.2 s (breath 95)"], breath down to 95
```
