# Result 1230_162245_creatures_gt5 (final, 16:31 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 16:23 UTC
- **A measure, no verdict: the 'red' is only its lines, marked FAIL so that they show.** All 12 lines, whole, are below; no SCRIPT ERROR. Set upon him, an hour on foot: on the road 0.0 to 0.5 in all six cases, off the road 2.1 by day in cactus_scrub and olive_terraces and 4.4 to 4.6 everywhere else. laurel_forest is the same by day and by night, to the last count.
- branch: claude/prod-creatures-measure @ e0b72b80; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_measure_roads | **red** (exit 1) | 357 | 3.4 | 0 | 0 |

### test_measure_roads: failing lines
```
FAIL MEASURE cactus_scrub, by day, on the road: 42.4 km, 4.2 h on foot; an hour, in sight within 40 m 4.3, warned or did its art 0.0, set upon him 0.0; counted: (raiders) 17/0/0, (tyrant_guard) 0/0/0, dust_devil 1/0/0
FAIL MEASURE cactus_scrub, by day, off the road: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 6.7, warned or did its art 0.6, set upon him 2.1; counted: (raiders) 25/0/10, (tyrant_guard) 0/0/0, dust_devil 7/3/0
FAIL MEASURE cactus_scrub, by night, on the road: 42.4 km, 4.2 h on foot; an hour, in sight within 40 m 7.6, warned or did its art 2.1, set upon him 0.0; counted: (raiders) 17/0/0, (tyrant_guard) 0/0/0, bone_coyote 7/9/0, dust_devil 1/0/0, giant_scorpion 7/0/0
FAIL MEASURE cactus_scrub, by night, off the road: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 14.7, warned or did its art 4.0, set upon him 4.6; counted: (raiders) 25/0/10, (tyrant_guard) 0/0/0, bone_coyote 11/16/1, dust_devil 7/3/0, giant_scorpion 27/0/11
FAIL MEASURE olive_terraces, by day, on the road: 42.4 km, 4.2 h on foot; an hour, in sight within 40 m 4.3, warned or did its art 0.5, set upon him 0.0; counted: (tyrant_guard) 0/0/0, harpy_flock 9/2/0, satyr_band 9/0/0
FAIL MEASURE olive_terraces, by day, off the road: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 9.3, warned or did its art 1.9, set upon him 2.1; counted: (tyrant_guard) 0/0/0, harpy_flock 15/9/0, satyr_band 29/0/10
FAIL MEASURE olive_terraces, by night, on the road: 42.4 km, 4.2 h on foot; an hour, in sight within 40 m 9.0, warned or did its art 0.5, set upon him 0.2; counted: (smugglers) 18/0/0, (tyrant_guard) 0/0/0, harpy_flock 9/2/0, satyr_band 9/0/0, vrykolakas 2/0/1
FAIL MEASURE olive_terraces, by night, off the road: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 15.8, warned or did its art 1.9, set upon him 4.4; counted: (smugglers) 23/0/9, (tyrant_guard) 0/0/0, harpy_flock 15/9/0, satyr_band 29/0/10, vrykolakas 8/0/2
FAIL MEASURE laurel_forest, by day, on the road: 42.4 km, 4.2 h on foot; an hour, in sight within 40 m 6.9, warned or did its art 0.0, set upon him 0.5; counted: (giant_serpent) 7/0/2, (tyrant_guard) 0/0/0, charcoal_outlaws 22/0/0
FAIL MEASURE laurel_forest, by day, off the road: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 4.6; counted: (giant_serpent) 10/0/6, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/16
FAIL MEASURE laurel_forest, by night, on the road: 42.4 km, 4.2 h on foot; an hour, in sight within 40 m 6.9, warned or did its art 0.0, set upon him 0.5; counted: (giant_serpent) 7/0/2, (tyrant_guard) 0/0/0, charcoal_outlaws 22/0/0
FAIL MEASURE laurel_forest, by night, off the road: 47.9 km, 4.7 h on foot; an hour, in sight within 40 m 10.5, warned or did its art 0.0, set upon him 4.6; counted: (giant_serpent) 10/0/6, (tyrant_guard) 0/0/0, charcoal_outlaws 40/0/16
```
