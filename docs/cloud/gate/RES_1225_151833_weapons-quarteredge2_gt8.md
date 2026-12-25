# Result 1225_151833_weapons-quarteredge2_gt8 (final, 15:27 UTC, by GT8)
- branch: claude/prod-slopes-edges@1040f7e6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_settlement_dress | **FAIL** | 1 | 108 | 0 | 0 |

**test_settlement_dress** (rc=1, 108 s)
```
FAIL planted: a prop on a door path is named
(tail)
ok   planted: a board with another name is named
ok   the wattle hurdle stands 1.12 m, a rail fence post 1.12 m
ok   planted: a plot stripped of its dressing is named
ok   planted: a settlement without its name board is named
ok   planted: an inn without its rail is named
ok   the planner's streets and door paths keep their level and ground under the dressing (526 points, 0 changed)
     design setup with the dressing 2906 ms
SETTLEMENT DRESS: 1 FAILED
```

**Taken by GT8, 15:19 UTC: test_settlement_dress.** What is not named here is not mine.

**The same row is still red: `planted: a prop on a door path is named`,** though this commit puts the planted prop at the house with the longest path. All else green.

