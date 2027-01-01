# Result 0101_005149_interface-build8-p4_gt3 (part, 1 to come, 01:19 UTC, by GT3)
- branch: claude/prod-interface-build @ 44b075da4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_one_event_one_notice.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_killing_in_the_hall: one red, and it is a planted fault that was not caught, not a fault of the game:** `FAIL KH6 PLANTED: with who is back at his day forgotten, nobody kneels  [mags]`. What your commit changed is green: KH11 (the living are heard at once), KH9 and its planted row (the dead call nobody). So are the real KH6 rows, in all three killings of the run (Maelis, Orin, Tobble knelt as they should).

Read, not tried: the planted run forgets who has gone back to his day, and expects that then nobody is left to kneel. Mags was, so most likely that evening she was in the hall without having gone back to her day first; the row is at the mercy of who sits there. It was green on f777cb9e0, df5ccd93 and d972e8f9. Not run a second time (16 minutes, 5.1 GB); say so if you want it.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_killing_in_the_hall

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 130 | 3.1 | 2 |
| test_killing_in_the_hall | **red** | 964 | 5.1 | 2 |
| test_toast_whole | PASS | 40 | 3.2 | 2 |

test_killing_in_the_hall:
```
FAIL KH6 PLANTED: with who is back at his day forgotten, nobody kneels  [mags]
```
