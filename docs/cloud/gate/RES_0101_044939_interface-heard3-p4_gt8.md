# Result 0101_044939_interface-heard3-p4_gt8 (part, 1 to come, 19:23 UTC, by GT8)
- branch: claude/prod-interface-p4@b322380b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_at_ease | PASS | 0 | 267 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 134 | 0 | 0 |
| test_town_election_day | **FAIL** | 1 | 197 | 0 | 1 |
| test_trade_window | PASS | 0 | 51 | 0 | 0 |

**test_at_ease** (rc=0, 267 s)
```
```

**test_every_script_loads** (rc=0, 134 s)
```
```

**test_town_election_day** (rc=1, 197 s)
```
FAIL ED1p planted: at 18.6 h of the eve nobody speaks of it yet
FAIL ED2 the evening before (18.7 h, after 15 nights) the inn's card and the board name them
FAIL ED3 at 18.7 h nothing yet, at 18.7 h a table and two candidates, and the seven who vote on the square  [[], crowd 0]
TOWN ELECTION DAY: 2/5 passed
```

**test_trade_window** (rc=0, 51 s)
```
```

**Taken by GT8, 04:53 UTC: test_every_script_loads, test_trade_window.** What is not named here is free.

