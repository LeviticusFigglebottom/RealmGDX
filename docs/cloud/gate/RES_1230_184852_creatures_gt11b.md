# Result 1230_184852_creatures_gt11b (part, 1 to come, 19:13 UTC, by GT11's second session)
- branch: claude/prod-creatures-measure @ 80403dcbba; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 18:50 UTC: the suites named here; what nobody has named is free.

Still to come: test_measure_roads

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_measure_roads | 80403dcbba | RED | 287 | 3.4 | 0 | 0 | 1 |

### test_measure_roads, run 1: RED (exit 1)
```
FAIL MEASURE cactus_scrub, by night, off the road, he walks on: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 14.7, warned or did its art 4.0, set upon him 4.4; counted: (raiders) 25/0/10, (tyrant_guard) 0/0/0, bone_coyote 11/16/0, dust_devil 7/3/0, giant_scorpion 27/0/11
FAIL MEASURE cactus_scrub, by night, off the road, he creeps: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 14.7, warned or did its art 3.6, set upon him 2.5; counted: (raiders) 25/0/8, (tyrant_guard) 0/0/0, bone_coyote 11/16/0, dust_devil 7/1/0, giant_scorpion 27/0/4
FAIL MEASURE cactus_scrub, by night, off the road, he goes round: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 14.7, warned or did its art 3.4, set upon him 0.0; counted: (raiders) 25/0/0, (tyrant_guard) 0/0/0, bone_coyote 11/16/0, dust_devil 7/0/0, giant_scorpion 27/0/0
FAIL MEASURE cactus_scrub, by night, off the road, he runs when it comes: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 14.7, warned or did its art 4.0, set upon him 4.4; counted: (raiders) 25/0/10, got away 10, blows 0, (tyrant_guard) 0/0/0, got away 0, blows 0, bone_coyote 11/16/0, got away 0, blows 0, dust_devil 7/3/0, got away 0, blows 0, giant_scorpion 27/0/11, got away 11, blows 0
FAIL MEASURE olive_terraces, by night, off the road, he walks on: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 15.6, warned or did its art 1.5, set upon him 4.2; counted: (smugglers) 23/0/9, (tyrant_guard) 0/0/0, harpy_flock 15/7/0, satyr_band 29/0/10, vrykolakas 7/0/1
FAIL MEASURE olive_terraces, by night, off the road, he creeps: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 15.6, warned or did its art 0.8, set upon him 2.9; counted: (smugglers) 23/0/7, (tyrant_guard) 0/0/0, harpy_flock 15/4/0, satyr_band 29/0/6, vrykolakas 7/0/1
FAIL MEASURE olive_terraces, by night, off the road, he goes round: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 15.6, warned or did its art 0.0, set upon him 0.0; counted: (smugglers) 23/0/0, (tyrant_guard) 0/0/0, harpy_flock 15/0/0, satyr_band 29/0/0, vrykolakas 7/0/0
FAIL MEASURE olive_terraces, by night, off the road, he runs when it comes: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 15.6, warned or did its art 1.5, set upon him 4.2; counted: (smugglers) 23/0/9, got away 9, blows 0, (tyrant_guard) 0/0/0, got away 0, blows 0, harpy_flock 15/7/0, got away 0, blows 0, satyr_band 29/0/10, got away 10, blows 0, vrykolakas 7/0/1, got away 1, blows 0
FAIL MEASURE laurel_forest, by night, off the road, he walks on: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 4.6; counted: (giant_serpent) 10/0/6, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/16
FAIL MEASURE laurel_forest, by night, off the road, he creeps: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 2.3; counted: (giant_serpent) 10/0/1, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/10
FAIL MEASURE laurel_forest, by night, off the road, he goes round: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 0.0; counted: (giant_serpent) 10/0/0, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/0
FAIL MEASURE laurel_forest, by night, off the road, he runs when it comes: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 4.6; counted: (giant_serpent) 10/0/6, got away 6, blows 0, (tyrant_guard) 0/0/0, got away 0, blows 0, charcoal_outlaws 40/0/16, got away 16, blows 0
--- last lines
FAIL MEASURE laurel_forest, by night, off the road, he walks on: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 4.6; counted: (giant_serpent) 10/0/6, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/16
FAIL MEASURE laurel_forest, by night, off the road, he creeps: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 2.3; counted: (giant_serpent) 10/0/1, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/10
FAIL MEASURE laurel_forest, by night, off the road, he goes round: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 0.0; counted: (giant_serpent) 10/0/0, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/0
FAIL MEASURE laurel_forest, by night, off the road, he runs when it comes: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 4.6; counted: (giant_serpent) 10/0/6, got away 6, blows 0, (tyrant_guard) 0/0/0, got away 0, blows 0, charcoal_outlaws 40/0/1
```
