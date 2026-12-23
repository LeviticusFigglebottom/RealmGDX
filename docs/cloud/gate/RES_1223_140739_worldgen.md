# Result 1223_140739_worldgen (part, 1 to come, 14:22 UTC, by GT3)
- branch: claude/prod-worldgen-duty @ 3a37f1082; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**3a37f108: test_town_duties PASS with 40 villages and towns of 10 peoples (villages are looked at now), test_town_kinds1 and test_town_kinds2 PASS.** test_settlement_tiers follows; test_settlement_actors, which was not asked for, is run here too, since this commit means to mend it (nobody walked from 07:00 to 08:00).

3 pass, 2 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_actors | **red** | 75 | 2.0 | 3 |
| test_settlement_tiers | **red** | 270 | 2.0 | 3 |
| test_town_duties_seeds_2 | PASS | 148 | 1.9 | 3 |
| test_town_kinds1 | PASS | 27 | 1.9 | 3 |
| test_town_kinds2 | PASS | 2 | 0 | 3 |

test_settlement_actors:
```
FAIL seed 1: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 4: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL planted: a net without links leaves walkers off the streets ()
FAILED (3)
```

test_settlement_tiers:
```
FAIL every town, city and metropolis of seeds 1 to 4 is sound (2 faults)
```
