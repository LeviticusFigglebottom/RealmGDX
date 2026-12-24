# Result 1224_223320_people-places_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-people-places @ 092281ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 22:34 UTC: test_every_script_loads, test_in_stocks, test_skirts, test_said_gestures, test_worn_tools, test_cover, test_data_packs, test_road_life_model, test_court_day, test_finished_houses, test_ct_bodies.** Free: the five test_place_... and test_land_dress.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_said_gestures | 092281ee | pass | 44 | 2.6 | 0 |
| test_road_life_model | 092281ee | pass | 46 | 2.6 | 0 |
| test_court_day | 092281ee | pass | 255 | 4.1 | 0 |
| test_every_script_loads | 092281ee | pass | 151 | 2.6 | 0 |
| test_in_stocks | 092281ee | pass | 44 | 2.6 | 0 |
| test_skirts | 092281ee | pass | 167 | 2.6 | 0 |
| test_worn_tools | 092281ee | pass | 52 | 2.7 | 0 |
| test_cover | 092281ee | pass | 137 | 2.6 | 0 |
| test_data_packs | 092281ee | **FAIL** rc=1 | 133 | 2.9 | 0 |
| test_finished_houses | 092281ee | **FAIL** rc=1 | 40 | 2.8 | 0 |

**test_data_packs** @ 092281ee (rc=1, 133 s)
```
FAIL [parity.hostile_malformed.doc.ai/mounts.json]: lengths 11877 vs 11810
FAIL [parity.hostile_strings.doc.ai/mounts.json]: lengths 11877 vs 11810
FAIL [parity.everything.doc.ai/mounts.json]: lengths 11877 vs 11810
FAIL [parity.hostile_shape.doc.ai/mounts.json]: lengths 11877 vs 11810
FAIL [parity.hostile_dupkeys.doc.ai/mounts.json]: lengths 11877 vs 11810
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='2c7135ea'
FAIL [cache.keys_exist]: craft='' field='user://cache/voxel_field_911412f3a72cefedc07695ca.bin'
```

**test_finished_houses** @ 092281ee (rc=1, 40 s)
```
FAIL F0 the cache is on (REALM_NO_FIELD_CACHE unset)
FINISHED HOUSES: FAIL (0/1)
```
