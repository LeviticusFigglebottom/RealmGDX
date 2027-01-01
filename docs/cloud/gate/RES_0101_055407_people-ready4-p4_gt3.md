# Result 0101_055407_people-ready4-p4_gt3 (part, 2 to come, 06:03 UTC, by GT3)
- branch: claude/prod-people-p4-join @ fa30e14ee; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_one_truth, test_talk_scenes.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_talk_stays

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_talk_stays | **red** | 290 | 5.6 | 1 |

test_talk_stays:
```
  [FAIL] ST5 :: one slow frame as she turns to him does not move the lens; planted: it does -- [[0, "0.42 m turned: 0.71 s, slowest frame 73 ms, turned 67 at least 50 degrees, somebody before it false; "], [300, ""], [900, "0.15 m turned: 0.72 s, slowest frame 77 ms, turned 67 at least 54 degrees, somebody before it false; "], [0, ""], [300, "0.08 m turned: 0.71 s, slowest frame 76 ms, turned 60 a
TALK STAYS: FAIL (8 checks, 1 failed)
```
