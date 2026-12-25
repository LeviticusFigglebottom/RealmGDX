# Result 1225_161104_motion-bench15b_gt10 (complete, by GT10)
- branch: claude/prod-motion-bench @ 6b35775d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 16:20 UTC, whole.** No import is needed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_take_seat | 6b35775d | pass | 152 | 3.2 | 0 |
| test_take_seat_e2e | 6b35775d | pass | 221 | 4.7 | 0 |

test_take_seat @ 6b35775d, lines asked for:
```
  [PASS] TS1 :: from (0.3, 0.0, 2.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.039 m
  [PASS] TS1 :: from (1.9, 0.0, 0.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.038 m, his eyes 0.039 m
  [PASS] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.031 m, his eyes 0.031 m
  [PASS] TS13 :: one foot is on the floor all the way over and back, or he is on the seat: 0.014 m over it at worst (getting up at 0.45), 0.022 m in it
  [PASS] TS13 :: planted, he floats, and the row sees it: 0.216 m
  [PASS] TS6 :: before a table: sat true, stands at (0.0, 0.01, -0.66)
  [PASS] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325), there he stands at (0.030426, -0.002722, -0.755325)
  [PASS] TS6 :: hemmed in: stands at (0.299988, 0.007916, -1.640065), came from (0.299988, -0.002722, -1.6)
```
