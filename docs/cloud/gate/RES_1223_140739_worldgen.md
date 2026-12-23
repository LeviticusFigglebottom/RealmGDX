# Result 1223_140739_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-duty @ 3a37f1082; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**3a37f108: test_town_duties PASS with 40 villages and towns of 10 peoples (villages are looked at now), test_town_kinds1 and test_town_kinds2 PASS.** test_settlement_tiers has the two known places (settlement_hamlet_2_b3, the door off its street, seeds 1 and 3), nothing new. test_settlement_actors, which was not asked for, is run here too, since this commit means to mend it (nobody walked from 07:00 to 08:00).

**The door that does not face its street is the castle's chapel in the cities of seeds 1 and 3** (the longer line says: city, chapel, castle, half (3.0, 2.3)). It is mended already in claude/prod-worldgen-forms 58325f1f, "Castle chapels face the yard" (settlement_city.gd): there the suite had none of these (1223_110312). That commit is not in this branch.

**test_settlement_actors (not asked for) is still red in the same three rows: this commit's line does not reach them.** I printed who walks when, in a scratch copy: the two places are **hamlets**, not towns (seed 1: 41 residents, seed 4: 19). Of the 14 people printed in each, none has "work" in the schedule, only home, centre and inn; at 07:30 all are indoors, and over the day people walk only in the hours from 10, 13, 18 and 21:
```
seed 1 hamlet, walking (12 looks an hour) by hour: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 54, 0, 0, 56, 0, 0, 0, 0, 61, 0, 0, 61, 1, 0]
seed 4 hamlet, walking (12 looks an hour) by hour: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 24, 0, 0, 22, 0, 0, 0, 0, 17, 0, 0, 17, 0, 0]
```
The new line in settlement_people.gd:284 needs a town's market day and a stall, so it leaves them as they are. The question is why nobody in a hamlet has a workplace any more (on 58325f1f the same row counted 67 and 35 walkers), not when they set out.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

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
