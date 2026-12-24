# Result 1224_180301_dungeons (complete, by GT6)
- branch: claude/prod-puzzles-by-hand @ 162dd335; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 24 December 18:04 UTC, before everything. `pure` runs exactly as asked over all places; s1_ to s6_ with REALM_PZ_QUICK=1 as well, which plays the same places in PH6 and only leaves out what `pure` does in full.

**test_site_puzzles:** every row of content is green, the new S12 and F12 (star dials) too. Red is only T1, the time of the test itself, 90 s allowed: 94.8 s with three games beside, 94.9 s with two, so other games are not the cause on this box. The whole suite took 114 s on 6b6113f8 at GT8 and 128 s here; the 2000 and more throws of the new S12 are part of the clock now. It depends on the machine: a number, no verdict on the puzzles. If the PC is near 90 s too, the limit or the number of throws wants another look.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_puzzles | 162dd335 | **FAIL** rc=1 | 128 | 2.0 | 0 |
| test_site_puzzles_by_hand (pure) | 162dd335 | pass | 609 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s1_) | 162dd335 | pass | 199 | 2.8 | 0 |
| test_site_puzzles_by_hand (only_s2_) | 162dd335 | pass | 346 | 2.8 | 0 |
| test_site_puzzles_by_hand (only_s3_) | 162dd335 | pass | 237 | 2.8 | 0 |
| test_site_puzzles_by_hand (only_s4_) | 162dd335 | pass | 277 | 2.8 | 0 |
| test_site_puzzles_by_hand (only_s5_) | 162dd335 | pass | 361 | 3.0 | 0 |
| test_site_puzzles_by_hand (only_s6_) | 162dd335 | pass | 295 | 2.8 | 0 |
| test_site_puzzles (two_games_beside) | 162dd335 | **FAIL** rc=1 | 128 | 2.0 | 0 |

**test_site_puzzles** @ 162dd335 (rc=1, 128 s)
```
  [PASS] [F1] planted: an unsolvable mirror grid is rejected -- ["SOLUTION_FAILS:t_beam:logic", "UNSOLVABLE:t_beam", "NO_LOGIC_WAY:t_beam", "LOGIC_UNSOLVABLE:t_beam"]
  [FAIL] [T1] runtime under 90 s -- 94770 ms
```

**test_site_puzzles (two_games_beside)** @ 162dd335 (rc=1, 128 s)
```
  [PASS] [F1] planted: an unsolvable mirror grid is rejected -- ["SOLUTION_FAILS:t_beam:logic", "UNSOLVABLE:t_beam", "NO_LOGIC_WAY:t_beam", "LOGIC_UNSOLVABLE:t_beam"]
  [FAIL] [T1] runtime under 90 s -- 94862 ms
```

test_site_puzzles (two_games_beside) @ 162dd335, lines asked for:
```
  [FAIL] [T1] runtime under 90 s -- 94862 ms
```
