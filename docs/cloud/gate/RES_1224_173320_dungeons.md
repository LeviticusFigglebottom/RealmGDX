# Result 1224_173320_dungeons (complete, by GT6)
- branch: claude/prod-puzzles-by-hand @ 6b6113f8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 24 December 17:35 UTC. `pure` and s1_ run exactly as asked; s2_ to s6_ with REALM_PZ_QUICK=1 as well, which plays the same places in PH6 and only leaves out what `pure` does in full for all places.

**Superseded by 1224_180301_dungeons (162dd335), which GT6 runs now.** Every part on 6b6113f8 was green here, s1_ too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_puzzles_by_hand (pure) | 6b6113f8 | pass | 883 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s1_) | 6b6113f8 | pass | 903 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s2_) | 6b6113f8 | pass | 356 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s3_) | 6b6113f8 | pass | 263 | 2.8 | 0 |
| test_site_puzzles_by_hand (only_s4_) | 6b6113f8 | pass | 299 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s5_) | 6b6113f8 | pass | 388 | 3.2 | 0 |
| test_site_puzzles_by_hand (only_s6_) | 6b6113f8 | pass | 314 | 2.9 | 0 |

