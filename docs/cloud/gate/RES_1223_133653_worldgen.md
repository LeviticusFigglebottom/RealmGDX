# Result 1223_133653_worldgen (part, 5 to come, 13:43 UTC, by GT3)
- branch: claude/prod-worldgen-duty @ 9c3e31a85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_actors, three red rows:** in seeds 1 and 4 nobody walks between 07:00 and 08:00 (0 walking samples), and so the planted net without links catches nobody either. On the lead's batch 3 only that planted row was red, with 46 samples. A second run and one on the parent ecc5410d follow.

2 pass, 5 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_actors | **red** | 74 | 1.9 | 3 |
| test_settlement_tiers | **red** | 247 | 2.0 | 3 |
| test_town_duties_plant_healer | **red** | 103 | 1.9 | 2 |
| test_town_duties_plant_unbuilt | **red** | 105 | 1.9 | 3 |
| test_town_kinds2 | **red** | 2 | 0 | 3 |
| test_town_kinds3 | PASS | 3 | 0 | 2 |
| test_town_model | PASS | 2 | 0 | 3 |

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

test_town_duties_plant_healer:
```
FAIL 10 villages and towns of 10 peoples
FAIL each has all its duties; lacking 1: ["hearthfolk town of seed 1: apothecary"]
SUMMARY 2 FAILED
```

test_town_duties_plant_unbuilt:
```
FAIL 10 villages and towns of 10 peoples
FAIL a smithy, a watch and a stable are built in each; not in 19: ["hearthfolk town of seed 1: no watch", "hearthfolk town of seed 1: no stable", "fjordfolk town of seed 1: no watch", "imperial town of seed 1: no watch", "imperial town of seed 1: no stable", "clanfolk town of seed 1: no watch", "clanfolk town of seed 1: no stable", "fenfolk town of seed 1: no watch", "fenfolk town of seed 1: no st
SUMMARY 2 FAILED
```

test_town_kinds2:
```
FAIL temple: a village chapel hosts a temple in some seeds, not all (12 of 12) 
RESULT FAIL (1 failed)
```
