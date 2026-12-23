# Result 1223_110312_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-forms @ 58325f1f2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_people_halls: 7 red rows, all geometry (13 s, no load in it).** council_hearthfolk: something stands on the floor at (57, -62), 28 high, and the way from the door to the player's place is blocked at (-11, 25) in council and court. council_steppe: 491 loose voxels had to be trimmed, and something at (-62, -9), 30 high. **Two of the seven are the test's planted faults that it does not catch (a bench across the way in, a narrow door), so its greens on those points prove little yet.** A second run follows.

**test_settlement_tiers 20 of 21: three places left of the seven on f3d5b9bd (100944).** The chapel's door (settlement_*_b3, five times) and seed 2's wall post are mended. Left: the wall_post run on settlement_hamlet_1_b9 in seed 3. New: settlement_hamlet_2_b4 (council_hall, palace_court) stands on a lane in seeds 1 and 2. Counts from fixed seeds, no time in them.
A second run of test_people_halls gives the same seven rows.

**test_settlement_placement: the same 250 as on f3d5b9bd (100944) and nothing else: every piece of a harbour names an owner `harbour` which the check does not find.**

**test_rooms_owed, three red rows:** council_hall and moot_hall have a step of 0.44 m at the door (open floor 2.12 and 1.38 m), and the peoples' rules name council_hearthfolk and council_steppe, which are not in the list of buildings. 68 of 96 kinds still owe a room.

0 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_people_halls | **red** | 13 | 0.2 | 2 |
| test_people_halls.run2 | **red** | 11 | 0.2 | 3 |
| test_rooms_owed | **red** | 149 | 1.9 | 1 |
| test_settlement_placement | **red** | 140 | 2.0 | 3 |
| test_settlement_tiers | **red** | 357 | 2.0 | 2 |

test_people_halls:
```
FAIL council_hearthfolk: the floor is free something at 57, -62, 28 over
FAIL council_hearthfolk, council: 1.4 m from the door to the player's place something at -11, 25, 0 over
FAIL council_hearthfolk, court: 1.4 m from the door to the player's place something at -11, 28, 0 over
FAIL council_steppe: stands in one piece (491 loose voxels trimmed; 1346 ms, (232, 188, 258))
FAIL council_steppe: the floor is free something at -62, -9, 30 over
FAIL planted: a bench across the way in is caught
FAIL planted: a narrow door is caught
SUMMARY 7 FAILED
```

test_people_halls.run2:
```
FAIL council_hearthfolk: the floor is free something at 57, -62, 28 over
FAIL council_hearthfolk, council: 1.4 m from the door to the player's place something at -11, 25, 0 over
FAIL council_hearthfolk, court: 1.4 m from the door to the player's place something at -11, 28, 0 over
FAIL council_steppe: stands in one piece (491 loose voxels trimmed; 1218 ms, (232, 188, 258))
FAIL council_steppe: the floor is free something at -62, -9, 30 over
FAIL planted: a bench across the way in is caught
FAIL planted: a narrow door is caught
SUMMARY 7 FAILED
```

test_rooms_owed:
```
FAIL council_hall: door 2.12, step 0.44, open floor 2.12 a step of 0.44 m
FAIL moot_hall: door 1.38, step 0.44, open floor 1.38 a step of 0.44 m
FAIL every building the peoples' rules name is in the list ["council_hearthfolk", "council_steppe"]
SUMMARY 3 FAILED (96 kinds, 28 with room, 68 still owe some)
```

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 250 faults { "prop": 250 }
SUMMARY 1 FAILED
```

test_settlement_tiers:
```
FAIL every town, city and metropolis of seeds 1 to 4 is sound (3 faults)
```
