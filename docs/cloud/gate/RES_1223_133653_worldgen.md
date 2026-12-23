# Result 1223_133653_worldgen (part, 11 to come, 13:42 UTC, by GT3)
- branch: claude/prod-worldgen-duty @ 9c3e31a85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_actors, three red rows:** in seeds 1 and 4 nobody walks between 07:00 and 08:00 (0 walking samples), and so the planted net without links catches nobody either. On the lead's batch 3 only that planted row was red, with 46 samples. A second run and one on the parent ecc5410d follow.

0 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_actors | **red** | 74 | 1.9 | 3 |

test_settlement_actors:
```
FAIL seed 1: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 4: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL planted: a net without links leaves walkers off the streets ()
FAILED (3)
```
