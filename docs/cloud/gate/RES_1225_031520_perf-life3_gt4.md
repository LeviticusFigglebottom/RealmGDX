# Result 1225_031520_perf-life3_gt4 (part, 03:33 UTC, 6 to come)
- branch: claude/prod-perf-life; run on dd142609; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_places_journey | - | RED (exit 1) | 320 | 4.1 | 0 | 1414 | dd142609 |

test_wild_places_journey, the failing lines:
```
FAIL WJ1 the valley's wild places, the shrine among them, and its nests and grounds  [43 places, 8 nests/grounds]
WILD PLACES JOURNEY: 12/13 passed
```

To come: test_wild_places_change, test_wild_country_nests, test_valley_memory_journey, test_companion_pose, test_town_plans, test_region_safety
