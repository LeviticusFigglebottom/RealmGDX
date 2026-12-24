# Result 1224_205008_people-rest (final)
- branch: claude/people-bearing; run on 5c76c3f2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 8 pass, 1 not green; SCRIPT ERROR 0

**test_data_packs: only the shipped-cache row, the same key f26b90f6 as in 1224_171005_people: nobody has baked since the data changed (the lead bakes once a join). test_shipped_cache asks the same.**


**test_craft_cache_roundtrip, test_finished_houses: not run: green on a9b3fb17, nothing that reaches them changed** (court_live.json, idle_manners, said_gestures, npc_assembler, valley_court). **test_shipped_cache: not run:** it asks for the bake, as test_data_packs does; the lead bakes once a join.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_data_packs | - | RED (exit 1) | 137 | 2.3 | 0 | - | 5c76c3f2 |
| test_said_gestures | - | PASS | 34 | 2.2 | 0 | - | 5c76c3f2 |
| test_greetings | - | PASS | 39 | 2.2 | 0 | - | 5c76c3f2 |
| test_road_life_model | - | PASS | 41 | 2.2 | 0 | - | 5c76c3f2 |
| test_court_day | - | PASS | 171 | 3.2 | 0 | 244 | 5c76c3f2 |
| test_w_court_live | - | PASS | 170 | 3.3 | 0 | 244 | 5c76c3f2 |
| test_court_day_keys | - | PASS | 352 | 3.4 | 0 | 122 | 5c76c3f2 |
| test_valley_life | - | PASS | 182 | 3.3 | 0 | 122 | 5c76c3f2 |
| test_figures | - | PASS | 6 | 0.2 | 0 | - | 5c76c3f2 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='f26b90f6'
```
