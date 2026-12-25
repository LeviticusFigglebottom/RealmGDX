# Result 1225_083715_weapons_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-cloak @ c7cdf90b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_cloak_falls, test_at_ease, 08:38 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_falls [--fixed-fps 60] | c7cdf90b | **FAIL** rc=1 | 187 | 2.7 | 0 |

**test_cloak_falls [--fixed-fps 60]** @ c7cdf90b (rc=1, 187 s)
```
  [FAIL] CF8 ... and the board is 3.3 cm behind the cloth at most (239500 of its corners were looked at)
  [FAIL] CF8 ... and the board is 3.3 cm behind the cloth at most (238896 of its corners were looked at)
  [FAIL] CF8 ... and the board is 3.3 cm behind the cloth at most (238430 of its corners were looked at)
  [FAIL] CF8 shield on his back, back: a boot 32.7 cm through the cloth at (-2.9, -10.9, -10.3), frame 204, in 21 of 90 looks; 35687 corners met cloth
  [FAIL] CF8 ... and the board is 3.4 cm behind the cloth at most (231089 of its corners were looked at)
  [FAIL] CF8 ... and the board is 4.1 cm behind the cloth at most (249394 of its corners were looked at)
  [FAIL] CF8 ... and the board is 3.5 cm behind the cloth at most (223475 of its corners were looked at)
```
