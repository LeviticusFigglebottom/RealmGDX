# Result 1224_021700_cloud-ct-civic (final)
- branch: claude/cloud-ct-civic (asked at a64c2505); run on 214b4d29, 98760ac9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 3 not green; SCRIPT ERROR 0

The first rows ran on 214b4d29, all others run on the newest head 98760ac9 (next6 0515da93 merged in). The three crisis rows stand in RES_1224_030000_cloud-ct-civic2.md.
**test_data_packs: only the shipped-cache row (the default inn has no shipped file for this data key). The caches are older than the data and want the bake after the join (`tools/ci/shipped_cache_check.sh --write`, or a DATA_SKIP_FILES entry if the changed table does not feed them); the same row was red on the people lane and next3 before theirs. Not run on next6 itself.**

**test_panel_models: the refusal "cold" (`directive.reason.cold`) has no words in the string table. The list in `chronicle/src/players.cpp` (line 732) and the missing key are the same on cloud-z-next6 0515da93, so by the code it is next6's, not this branch's: 98760ac9 adds the words and CT has the suite green there.**

**Closed: superseded by 1224_203601_cloud-ct-civic3 (7ee2f67e). test_town_towns_journey and test_town_city_walk were stopped here half way and have no verdict; CT runs the rest of its list itself.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_data_packs | - | RED (exit 1) | 120 | 2.7 | 0 | - | 214b4d29 |
| test_panel_models | - | RED (exit 1) | 37 | 2.4 | 0 | - | 214b4d29 |
| test_every_script_loads | - | PASS | 127 | 2.4 | 0 | - | 98760ac9 |
| test_z_belorgard_fit | - | PASS | 1573 | 3.6 | 0 | 371 | 98760ac9 |
| overhaul | - | PASS | 15 | 0.1 | 0 | - | 98760ac9 |
| test_z_first_hour | - | PASS | 178 | 3.7 | 0 | 371 | 98760ac9 |
| test_quickload_lets_go | - | PASS | 346 | 4.2 | 0 | 371 | 98760ac9 |
| test_town_city_walk | - | RED (exit -15) | 381 | 4.1 | 0 | - | 98760ac9 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='33d908c7'
```

test_panel_models, the failing lines:
```
FAIL every decree kind and refusal has its words (["directive.reason.cold"])
```

test_town_city_walk, the failing lines:
```
ValleyWorld arrival: Actor1001 set down at (-384.08, 5.50, 227.56) after 0.1 s
ValleyWorld arrival: Actor1001 held at (-420.04, 10.13, 247.16) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-420.04, 10.13, 247.16) after 2.0 s
ValleyWorld arrival: Actor1001 held at (-435.91, 12.35, 255.81) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-435.91, 12.35, 255.81) after 0.1 s
ValleyWorld arrival: Actor1001 held at (-483.04, 12.60, 281.49) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-483.04, 12.60, 281.49) after 3.9 s
PASS CW2 a bed at the city's inn: slept from 15.0 h to 7.0 h  [ / [@interact] Take a room at The Weary Boot]
   7.50 h The Weary Boot (inn)
   8.30 h The Steaming Hatch (cookshop)
   8.68 h Iskuna the Baker (bakery)
   9.28 h The Sign of the Unicorn's Horn (apothecary)
```

## Rows of the session before (23 and 24 Dec)
- branch: claude/cloud-ct-civic @ a64c2505; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wayside_model | - | PASS | 3 | 0 | 0 | - | a64c2505 |

