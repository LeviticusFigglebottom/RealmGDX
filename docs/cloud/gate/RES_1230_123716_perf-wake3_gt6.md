# Result 1230_123716_perf-wake3_gt6 (complete, by GT6)
- branch: claude/prod-perf-wakediag-3 @ 7d025378; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:37 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, one after the other, no other suite beside it. All WAKEPART lines are quoted whole.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 7d025378 | **FAIL** rc=1 | 2 | 0.0 | 2 |
| test_wake_probe (second_run) | 7d025378 | **FAIL** rc=1 | 2 | 0.0 | 2 |

**test_wake_probe** @ 7d025378 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
```

test_wake_probe @ 7d025378, lines asked for:
```
(none printed)
```

**test_wake_probe (second_run)** @ 7d025378 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
```

test_wake_probe (second_run) @ 7d025378, lines asked for:
```
(none printed)
```
