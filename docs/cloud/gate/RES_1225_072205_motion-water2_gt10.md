# Result 1225_072205_motion-water2_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-motion-water @ 932b1774; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 07:22 UTC: test_line_climb, test_slip_out.** What is not named here is free.
not run: test_ladder_in_play  green on 932b1774; test_site_ladders  green on 932b1774, nothing that reaches them changed (seen.py).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_line_climb | 932b1774 | **FAIL** rc=1 | 84 | 3.1 | 0 |

**test_line_climb** @ 932b1774 (rc=1, 84 s)
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
```
