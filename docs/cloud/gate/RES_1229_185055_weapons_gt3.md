# Result 1229_185055_weapons_gt3 (part, 1 to come, 18:56 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 3e13fad31; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_bow_in_play.again.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_bow_in_play | **red** | 196 | 4.3 | 1 |

test_bow_in_play:
```
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 3 of 3 on him ["0.5 s, draw 1.00, breath 90", "1.1 s, draw 1.00, breath 80", "1.9 s, draw 1.00, breath 70"]
  FAIL BP6: one every two seconds: thrown at ["0.2 s (breath 95)", "2.2 s (breath 95)", "4.2 s (breath 95)", "6.2 s (breath 95)", "8.2 s (breath 95)"], breath down to 95
```
