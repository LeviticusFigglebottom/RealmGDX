# Result 1223_133653_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-duty @ 9c3e31a85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_actors, three red rows:** in seeds 1 and 4 nobody walks between 07:00 and 08:00 (0 walking samples), and so the planted net without links catches nobody either. On the lead's batch 3 only that planted row was red, with 46 samples. The same three in a second run and on the parent ecc5410d: **not from the duty work, older.** 5f10b7bc (home) has it too; 58325f1f (forms, without the lands and the climate) has 67 and 35 samples. So it came into the home branch with or near the lands by climate, before 5f10b7bc. Whether nobody should walk in those places (other hamlets by other lands) or somebody is missing at work I have not looked into.

**test_town_duties: both plants are caught by their own row** (healer: "lacking 1: hearthfolk town of seed 1: apothecary"; unbuilt: smithy, watch and stable not built in 19 places). The run without a plant (seeds=2) has all four rows of substance green and one red, "20 villages and towns of 10 peoples" (36 wanted).
**That red is a fault of the test and hides something: no village is ever looked at.** It gives the places the tiers 2 and 3, and in TIER_BY_INDEX (settlement_town.gd:15) 1 is the village, 2 the town, 3 the city; so it builds towns and cities and passes over the cities. All 20 places counted are towns. **With [1, 2] for [2, 3] (line 47; a scratch copy of mine, REPAIRED_COPY, not committed) the suite is PASS: 20 towns and 20 villages, 0 duties lacking, smithy, watch and stable built in each.** So the villages are right, only the test did not say so.
**test_town_kinds2, one row:** "a village chapel hosts a temple in some seeds, not all (12 of 12)". It is all of them now, which is what the new duty of a temple asks for: the row looks out of date, not the town. The lane's to decide.
**test_settlement_tiers, two places:** settlement_hamlet_2_b3's door does not face its street in seeds 1 and 3. The parent ecc5410d has the same two, so they are older than the duty work; test_town_kinds1 and test_town_kinds2 are green there, so those two rows come with it.

**test_town_kinds1, one row:** PLAN, "no kind of batch 1 in every town": inn, smith and stable are in every town now, which the new duties want (smith and stable at least). As with kinds2, the row and the duties contradict each other.

6 pass, 12 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_actors | **red** | 74 | 1.9 | 3 |
| test_settlement_actors.on_forms_58325f1f | **red** | 57 | 1.9 | 3 |
| test_settlement_actors.on_home_5f10b7bc | **red** | 74 | 1.9 | 3 |
| test_settlement_actors.on_parent_ecc5410d | **red** | 71 | 1.9 | 3 |
| test_settlement_actors.run2 | **red** | 72 | 2.0 | 3 |
| test_settlement_tiers | **red** | 247 | 2.0 | 3 |
| test_settlement_tiers.on_parent_ecc5410d | **red** | 261 | 2.0 | 3 |
| test_town_duties_REPAIRED_COPY_seeds_2 | PASS | 151 | 2.0 | 3 |
| test_town_duties_plant_healer | **red** | 103 | 1.9 | 2 |
| test_town_duties_plant_unbuilt | **red** | 105 | 1.9 | 3 |
| test_town_duties_seeds_2 | **red** | 166 | 1.9 | 2 |
| test_town_kinds1 | **red** | 26 | 1.9 | 2 |
| test_town_kinds1.on_parent_ecc5410d | PASS | 28 | 1.9 | 3 |
| test_town_kinds2 | **red** | 2 | 0 | 3 |
| test_town_kinds2.on_parent_ecc5410d | PASS | 2 | 0 | 3 |
| test_town_kinds3 | PASS | 3 | 0 | 2 |
| test_town_model | PASS | 2 | 0 | 3 |
| test_town_own | PASS | 25 | 1.9 | 3 |

test_settlement_actors:
```
FAIL seed 1: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 4: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL planted: a net without links leaves walkers off the streets ()
FAILED (3)
```

test_settlement_actors.on_forms_58325f1f:
```
FAIL seed 4: 35 walking samples between 07:00 and 08:00, 2 off the streets (-1.802232, 640.1429)
FAILED (1)
```

test_settlement_actors.on_home_5f10b7bc:
```
FAIL seed 1: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 1: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAIL seed 4: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (4)
```

test_settlement_actors.on_parent_ecc5410d:
```
FAIL seed 1: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL seed 4: 0 walking samples between 07:00 and 08:00, 0 off the streets 
FAIL planted: a net without links leaves walkers off the streets ()
FAILED (3)
```

test_settlement_actors.run2:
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

test_settlement_tiers.on_parent_ecc5410d:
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

test_town_duties_seeds_2:
```
FAIL 20 villages and towns of 10 peoples
SUMMARY 1 FAILED
```

test_town_kinds1:
```
  [FAIL] PLAN :: no kind of batch 1 in every town ["inn", "smith", "stable"]
```

test_town_kinds2:
```
FAIL temple: a village chapel hosts a temple in some seeds, not all (12 of 12) 
RESULT FAIL (1 failed)
```
