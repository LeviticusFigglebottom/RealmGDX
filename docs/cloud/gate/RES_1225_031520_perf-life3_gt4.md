# Result 1225_031520_perf-life3_gt4 (part, 03:44 UTC, 1 to come)
- branch: claude/prod-perf-life; run on dd142609; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 2 not green; SCRIPT ERROR 0

**test_wild_places_journey, 12 of 13: not this branch's.** WJ1 counts the country's places (43 in the list) as the valley's; known since the switch (GT10, 1224_233500_switch-wild), mended by T on claude/cloud-t-switch. Everything played in it is green. MJ0 of test_valley_memory_journey is the same count, should it be red here too.

**test_valley_memory_journey: MJ0 alone, that same count** (the list holds the country's places too).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_places_journey | - | RED (exit 1) | 320 | 4.1 | 0 | 1414 | dd142609 |
| test_wild_places_change | - | PASS | 553 | 4.0 | 0 | 1415 | dd142609 |
| test_wild_country_nests | - | PASS | 334 | 4.3 | 0 | 1415 | dd142609 |
| test_companion_pose | - | PASS | 36 | 2.5 | 0 | - | dd142609 |
| test_town_plans | - | PASS | 33 | 2.5 | 0 | - | dd142609 |
| test_valley_memory_journey | --fixed-fps 60 | RED (exit 1) | 388 | 4.0 | 0 | 1414 | dd142609 |

test_wild_places_journey, the failing lines:
```
FAIL WJ1 the valley's wild places, the shrine among them, and its nests and grounds  [43 places, 8 nests/grounds]
WILD PLACES JOURNEY: 12/13 passed
```

test_valley_memory_journey, the failing lines:
```
FAIL MJ0 the picture stone and the dark place stand in the valley, each of an event of this world's own  [founding at (-12.0, 2.0, -84.0): 'The Empire of Osuric is founded at Pellaemund under Maud of Nororias.', year 0 | gibbet at (12.0, 4.0, 84.0): 'The threat to Pellaemund is ended.', year 5 | nearest other 73 m, 43 places]
VALLEY MEMORY JOURNEY: 10/11 passed
```

To come: test_region_safety
