# Result 1230_123716_perf-wake3_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-perf-wakediag-3 @ 7d025378; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:37 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, one after the other, no other suite beside it. All WAKEPART lines are quoted whole.

**As committed the probe does not compile** (7d025378, test_wake_probe.gd:15 and 17): the inner class `Mark` calls `mark()`, a function of the script round it, which an inner class cannot see. The two REPAIRED_COPY runs hand it over as a Callable (`Mark.new("first", -1000000, mark)`, and `to.call("pr." + tag)` in the class); nothing else is changed.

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
