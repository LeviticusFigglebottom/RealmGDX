# Result 0101_055049_interface-stall3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-interface-p4 @ 3923dc4d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 0

taken by GT6: suites test_stall_window, 05:55 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_stall_window | 3923dc4d | **FAIL** rc=1 | 2 | 0.0 | 4 |

**test_stall_window** @ 3923dc4d (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "finish()" is a coroutine, so it must be called with "await".
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Function "finish()" is a coroutine, so it must be called with "await".
```
