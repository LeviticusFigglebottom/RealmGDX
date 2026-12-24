# Result 1224_230612_motion-ride_gt3 (final, 23:39 UTC, by GT3)
- branch: claude/prod-motion-ride @ a206c197c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_ride_beats_running on a206c197, 8 of 9: she wins well (209 s against his 393), and leaves the road at the same bend, by (487, 280).** How far, commit by commit: 10.9 m on 303d042e, 10.5 m on fc2a37b6 (GT8), 6.2 m on 67e29b01 (GT5), **5.7 m now**, at 5.8 m/s. Checking harder for a sharp turn has brought half a metre; it is one place on 2 km, and everything else is green. No second run: the row is known at that bend.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_ride_beats_running

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ride_beats_running | **red** | 870 | 3.6 | 2 |

test_ride_beats_running:
```
  [FAIL] ROAD :: she keeps to the road -- 5.7 m at (487, 280), 5.8 m/s
```
