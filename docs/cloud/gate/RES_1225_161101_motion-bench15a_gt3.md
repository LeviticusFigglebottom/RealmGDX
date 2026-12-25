# Result 1225_161101_motion-bench15a_gt3 (part, 1 to come, 16:26 UTC, by GT3)
- branch: claude/prod-motion-bench @ 6b35775d9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_take_seat_e2e.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_take_seat is green, all rows.** TS1, TS6, TS8, TS13:
    [PASS] TS1 :: from (0.3, 0.0, 2.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.039 m
    [PASS] TS1 :: from (1.9, 0.0, 0.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.038 m, his eyes 0.039 m
    [PASS] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.031 m, his eyes 0.031 m
    [PASS] TS13 :: one foot is on the floor all the way over and back, or he is on the seat: 0.014 m over it at worst (getting up at 0.45), 0.022 m in it
    [PASS] TS13 :: planted, he floats, and the row sees it: 0.216 m
    [PASS] TS6 :: before a table: sat true, stands at (0.0, 0.01, -0.66)
    [PASS] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325), there he stands at (0.030426, -0.002722, -0.755325)
    [PASS] TS6 :: hemmed in: stands at (0.299988, 0.007916, -1.640065), came from (0.299988, -0.002722, -1.6)

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_take_seat | PASS | 156 | 3.1 | 1 |
