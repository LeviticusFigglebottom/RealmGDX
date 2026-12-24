# Result 1224_205008_people-rest (part, 21:08 UTC, 11 to come)
- branch: claude/people-bearing; run on 5c76c3f2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_data_packs | - | RED (exit 1) | 137 | 2.3 | 0 | - | 5c76c3f2 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='f26b90f6'
```

To come: test_said_gestures, test_greetings, test_road_life_model, test_court_day, test_court_day_keys, test_w_court_live, test_shipped_cache, test_craft_cache_roundtrip, test_finished_houses, test_valley_life, test_figures
