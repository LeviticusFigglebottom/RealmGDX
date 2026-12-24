# Result 1224_001945_weapons-slopesSL (final, 02:10 UTC, by GT3)
- branch: claude/prod-slopes-shores @ 63d959e54; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**SL1 holds everywhere (longest stretch without a landing 74 m, 80 allowed); SL2 is red on two or three islands.** With climate 0: seed 2 at (732, 560) has 1 landing, seed 2 at (558, 798) none, seed 4 at (987, 1228) none (3 of 55 islands). With climates 9 and 25 the last two again (2 of 34). The two islands without any are the same in all three rows. The count is geometry from seeds, so load does not matter; run once. No script error.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_shore_landings | **red** | 201 | 2.2 | 3 |

test_shore_landings:
```
FAIL SL2 climate 0: 3 of 55 islands have fewer than two landings seed 2 at (732.0, 560.0): 1; seed 2 at (558.0, 798.0): 0; seed 4 at (987.0, 1228.0): 0;
FAIL SL2 climate 9: 2 of 34 islands have fewer than two landings seed 2 at (558.0, 798.0): 0; seed 4 at (987.0, 1228.0): 0;
FAIL SL2 climate 25: 2 of 34 islands have fewer than two landings seed 2 at (558.0, 798.0): 0; seed 4 at (987.0, 1228.0): 0;
```
