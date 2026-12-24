# Result 1224_021700_cloud-ct-civic (part, 20:52 UTC, 12 to come)
- branch: claude/cloud-ct-civic (asked at a64c2505); run on 214b4d29, 98760ac9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 2 not green; SCRIPT ERROR 0

The first rows ran on 214b4d29, all others run on the newest head 98760ac9 (next6 0515da93 merged in). The three crisis rows stand in RES_1224_030000_cloud-ct-civic2.md.
**test_data_packs: only the shipped-cache row (the default inn has no shipped file for this data key). The caches are older than the data and want the bake after the join (`tools/ci/shipped_cache_check.sh --write`, or a DATA_SKIP_FILES entry if the changed table does not feed them); the same row was red on the people lane and next3 before theirs. Not run on next6 itself.**

**test_panel_models: the refusal "cold" (`directive.reason.cold`) has no words in the string table. The list in `chronicle/src/players.cpp` (line 732) and the missing key are the same on cloud-z-next6 0515da93, so by the code it is next6's, not this branch's: 98760ac9 adds the words and CT has the suite green there.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_data_packs | - | RED (exit 1) | 120 | 2.7 | 0 | - | 214b4d29 |
| test_panel_models | - | RED (exit 1) | 37 | 2.4 | 0 | - | 214b4d29 |
| test_every_script_loads | - | PASS | 127 | 2.4 | 0 | - | 98760ac9 |
| test_z_belorgard_fit | - | PASS | 1573 | 3.6 | 0 | 371 | 98760ac9 |
| overhaul | - | PASS | 15 | 0.1 | 0 | - | 98760ac9 |
| test_z_first_hour | - | PASS | 178 | 3.7 | 0 | 371 | 98760ac9 |
| test_quickload_lets_go | - | PASS | 346 | 4.2 | 0 | 371 | 98760ac9 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='33d908c7'
```

test_panel_models, the failing lines:
```
FAIL every decree kind and refusal has its words (["directive.reason.cold"])
```

To come: test_town_towns_journey, test_town_city_walk, test_town_every_house, test_town_joins_a, test_town_joins_b, test_town_three_days, test_town_home_country, test_press_every_button, test_ledger_as_player, test_m_collectors_live, test_life_property, test_life_factions

## Rows of the session before (23 and 24 Dec)
- branch: claude/cloud-ct-civic @ a64c2505; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wayside_model | - | PASS | 3 | 0 | 0 | - | a64c2505 |

