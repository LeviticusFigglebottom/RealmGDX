# Result 1222_184358_worldgen_laid
- branch: claude/prod-worldgen-laid @ af2f9a5e52f8a6d44f583edda37727de84b946c8; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_region_lay | PASS | 45 | direct; record lines below |
| test_save_scale_recovery_and_migration | PASS | 4 | |
| test_town_variants | PASS | 16 | direct |
| test_settlement_people | PASS 19/19 | 37 | direct |
| test_save_behind_play | PASS | 51 | |
| test_save_released_formats | PASS | 45 | |
| test_region_sites | PASS | 122 | direct |
| test_journey_continuity | PASS | 133 | |
| test_region_pages | **FAIL** 1 | 204 | Belorgard shipped field cache missing (4243cc4979a35d1e; shipped -): rebake shipped caches |
| data_tools | **FAIL 74/76** | 439 | save_audit only |
| test_region_valley_build | pending | - | needs ~5 GB alone; runs when the box is quiet, appended here |

save_audit:
```
                 UNMAPPED entry point: game/world/region/region_sites.gd::snapshot (line 123, write, dict)
```

test_region_lay, every line with 7 leading blanks (record size and times):
```
       laid in 2497 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       put back in 97 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       laid in 2476 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       the record: 324763 bytes
       put back in 124 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       kept: rows and facts 9 KB, plan 37 KB, ground 269 KB
       laid in 2444 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       put back in 103 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       put back in 105 ms
       ["settlement_hamlet_1 town 86 houses", "settlement_hamlet_2 town 92 houses", "settlement_hamlet_3 town 88 houses"]
       laid in 689 ms
       ["settlement_hamlet_1 village 20 houses", "settlement_hamlet_2 village 22 houses", "settlement_hamlet_3 hamlet 6 houses"]
       laid in 2496 ms
       ["settlement_hamlet_1 town 87 houses", "settlement_hamlet_2 town 90 houses", "settlement_hamlet_3 town 88 houses"]
```

- SCRIPT ERROR: 0; engine orphans: none reported
