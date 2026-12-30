# Result 1230_165209_ui-shouts6_gt6 (complete, by GT6)
- branch: claude/prod-ui-shouts @ f6fdd9e7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_killing_in_the_hall, 16:52 UTC. **What is not named here is free.**

**Only the planted half of KH9 is red; the row itself, "who is dead calls nobody", is green, so nothing of the game.** In the planted run Orin had one cry prepared ("Run for the sergeant, quick!"), but not one line of his came on the screen in the 30 seconds after ([]), alive or dead, so the plant had nothing to catch. Other runners have seen the plant miss in the same way on 132b982d and 3c3a0f09: it comes and goes.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_killing_in_the_hall | f6fdd9e7 | **FAIL** rc=1 | 738 | 4.9 | 0 |

**test_killing_in_the_hall** @ f6fdd9e7 (rc=1, 738 s)
```
FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [[72057594037927938, "Orin: Run for the sergeant, quick!"]], [], false, []]]
```
