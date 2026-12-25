# Result 1225_072205_motion-water2_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ 932b1774; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 07:22 UTC: test_line_climb, test_slip_out.** What is not named here is free.
not run: test_ladder_in_play  green on 932b1774; test_site_ladders  green on 932b1774, nothing that reaches them changed (seen.py).

**test_line_climb, 16 of 17: LC5 and nothing else, the old row with the old numbers** (2.23 m when the stick is let go, 2.43 m 0.6 s later; less than 0.20 allowed). GT3 and GT6 have the very same two numbers on this branch, and it was red before the branch as well (dcf7410c3). The bound sits on the edge of what he does every time; a rung (0.25 m), as GT3 proposed, would settle it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_line_climb | 932b1774 | **FAIL** rc=1 | 84 | 3.1 | 0 |
| test_slip_out [--fixed-fps 60] | 932b1774 | **FAIL** rc=1 | 277 | 3.1 | 0 |

**test_line_climb** @ 932b1774 (rc=1, 84 s)
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
```

**test_slip_out [--fixed-fps 60]** @ 932b1774 (rc=1, 277 s)
```
FAIL SO2 planted: with the way not asked for 19 are through, some at every kind of thing; not at: ["slope"]
SLIP OUT FAIL, 1 fails
```
