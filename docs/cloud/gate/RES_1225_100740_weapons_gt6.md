# Result 1225_100740_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-watch @ 50e7773f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_aim_clear, 10:09 UTC. **What is not named here is free.**

**41 of 43, and the two red rows are those of e1582b82 to the digit:** both at 5 m. 20 degrees down the arrow is down after 3 looks and the row wants more than 3; 15 degrees up, what he holds is before the line in 1 of 50. Causes in RES_1225_091335_weapons_gt6.md.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_aim_clear [--fixed-fps 60] | 50e7773f | **FAIL** rc=1 | 335 | 4.7 | 0 |

**test_aim_clear [--fixed-fps 60]** @ 50e7773f (rc=1, 335 s)
```
  [FAIL] AC2 longbow, 5 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 5 m off, 15 degrees up, until the shot is down: what he holds before it, in 1 of 50 looks
```
