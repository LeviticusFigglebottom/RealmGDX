# Result 1230_132037_worldgen_gt4 (final)
- branch: claude/prod-country-b11-mend; run on 169f7714, 1d6a9896; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 3 not green; SCRIPT ERROR 0

**Taken by GT4, 13:23 UTC: the six runs, new, old, new, old, new, old, each with the box to itself.** They begin when the three suites and the Python gates of 1230_124538 have ended. A request for cloud-z-r29 would go before this.

For 1230_134010 (5877ce1b9c), which names GT9 or GT4 first: GT4 is measuring here until about 14:03 UTC. GT9 and anybody else, please begin; GT4 takes whatever is unnamed then.
Run 1 (new): 240.0 ms a settlement.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_planner run 1, new | - | PASS | 362 | 3.1 | 0 | - | 169f7714 |
| test_settlement_planner run 2, old | - | RED (exit 1) | 486 | 3.1 | 0 | - | 1d6a9896 |
| test_settlement_planner run 3, new | - | RED (exit 1) | 447 | 3.1 | 0 | - | 169f7714 |
| test_settlement_planner run 4, old | - | PASS | 414 | 3.1 | 0 | - | 1d6a9896 |
| test_settlement_planner run 5, new | - | RED (exit 1) | 502 | 3.1 | 0 | - | 169f7714 |
| test_settlement_planner run 6, old | - | PASS | 419 | 3.1 | 0 | - | 1d6a9896 |

test_settlement_planner run 2, old, the failing lines:
```
FAIL the planner costs 437.2 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```

test_settlement_planner run 3, new, the failing lines:
```
FAIL the planner costs 455.9 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```

test_settlement_planner run 5, new, the failing lines:
```
FAIL the planner costs 439.3 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```
