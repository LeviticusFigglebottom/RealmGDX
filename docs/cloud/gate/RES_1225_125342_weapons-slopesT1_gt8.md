# Result 1225_125342_weapons-slopesT1_gt8 (part, 1 to come, 16:00 UTC, by GT8)
- branch: claude/prod-living-waters@efe32363; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 161 | 0 | 0 |
| test_leap_out | PASS | 0 | 137 | 0 | 0 |
| test_own_stoop | PASS | 0 | 103 | 0 | 0 |
| test_post_rail | PASS | 0 | 101 | 0 | 0 |
| test_region_pages | **FAIL** | 1 | 459 | 0 | 1 |
| test_settlement_dress | PASS | 0 | 106 | 0 | 0 |
| test_town_variants | PASS | 0 | 74 | 0 | 0 |
| test_world_grammar | PASS | 0 | 66 | 0 | 0 |
| test_yard_animals | PASS | 0 | 114 | 0 | 2 |

**test_every_script_loads** (rc=0, 161 s)
```
```

**test_leap_out** (rc=0, 137 s)
```
```

**test_own_stoop** (rc=0, 103 s)
```
```

**test_post_rail** (rc=0, 101 s)
```
SUMMARY test_post_rail: 14 checks, 0 failed
```

**test_region_pages** (rc=1, 459 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (a29f78b7fa2b763f; shipped -; read this run: on false, off false, user:voxel_field_dfbe92e7c10b07049fce2764.bin and user:voxel_field_dfbe92e7c10b07049fce2764.bin)
(tail)
     454580 page (0, -1) field dropped
     454912 page (1, -1) field dropped
     455712 page (1, 0) field dropped
     455802 page (0, 1) field dropped
     455988 page (1, 1) field dropped
     worst main-thread step 15163 us (_step_flora_shapes)
ok   orphan nodes after teardown: 0
REGION PAGES: 1 FAILED
```

**test_settlement_dress** (rc=0, 106 s)
```
```

**test_town_variants** (rc=0, 74 s)
```
```

**test_world_grammar** (rc=0, 66 s)
```
WORLD_GRAMMAR_SUMMARY: passed=49 failed=0 total=49
```

**test_yard_animals** (rc=0, 114 s)
```
SUMMARY 19/19
```

**Had been taken by GT8, 13:00 UTC: test_settlement_dress, test_post_rail, test_own_stoop, test_leap_out, test_settlement_doors, test_home_land, test_world_grammar, test_every_script_loads, test_town_variants, test_region_pages, test_yard_animals.** What is not named here is not mine.

**test_region_pages: the one red is known** (Belorgard's shipped field cache is not in the tree; the same row at GT4 1225_084239 and GT9 1225_093000).
**test_settlement_dress and test_every_script_loads run again on 9b89f5b9 (1225_133221) at GT8.**

**test_settlement_doors is not run here:** its one row stands on the base 992b54be too (1225_152237).


**FREE, 19:02 UTC: test_home_land was not begun by GT8; its other suites are answered here.**
