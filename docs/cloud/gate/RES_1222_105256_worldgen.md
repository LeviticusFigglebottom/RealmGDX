# Result 1222_105256_worldgen
- branch: claude/prod-worldgen2 @ de273a66ec1f5c4f9a22c298bbd69b9262a34672; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores
- union of REQ_1222_102350 and REQ_1222_105256; all Godot suites but one are not rows in run_godot_headless_ci.ps1 (run directly with `--script`)
- test_region_valley_build is not here: alone it PASSES on 2d5a44f4 (RES_1222_102350_worldgen)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ways_ridden | **HANG + FAIL** | 900 (timeout) | 2 FAIL lines, then no exit after its last check |
| test_settlement_placement | **FAIL** 2 | 69 | |
| test_culture_forms | PASS | 17 | |
| test_region_lay | PASS | 51 | |
| test_region_pages | **FAIL** 1 | 225 | Belorgard shipped field cache |
| test_settlement_start | PASS 36/36 | 80 | |
| test_settlement_services | PASS 106/106 | 55 | |
| test_settlement_people | PASS 19/19 | 29 | |
| test_region_readers | PASS 35 checks | 72 | |
| test_settlement_build | PASS 8/8 | 127 | |
| test_settlement_tiers | PASS 21/21 | 131 | |
| test_settlement_doors | PASS 30/30 | 284 | |
| test_house_room | **FAIL** 3 kinds (5 homes) | 560 | |
| data_tools | **FAIL 67/70** | 378 | save_audit x2 (inherited), mod_lint (this lane) |

Failing lines:
```
test_ways_ridden          FAIL every track felt was judged (0 heights)      (printed twice)
                          last line before the hang: ok   a sill 0.90 m high across the way is felt   -> no quit() for 900 s
test_settlement_placement FAIL nothing loose, nothing askew: 27 faults { "wall": 20, "way": 7 }
                          FAIL a stair across the way in is caught
test_region_pages         FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (f37e314f55ec0a2d; shipped -; read this run: on false, off false, user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin ...)
test_house_room           FAIL cottage: 3 of 20 ... imperial w3: way to the bed_double under 0.9 m
                          FAIL townhouse: 1 of 20 ... imperial w0: way to the stair_foot under 0.6 m
                          FAIL smithy_house: 1 of 20 ... fjordfolk w2: way to the stair_foot under 0.6 m
data_tools                UNMAPPED entry point: game/tools/combat_anim/pose_dump.gd::_run / game/tools/perf/title_save_notice.gd::_run  (save_audit; same on trial-stage3 295bef01)
                          mod_lint: themes/fantasy/structures/country_bridge.json not in the mod spec (since 21dca578)
```
- region_pages: "shipped -" = no shipped field cache for Belorgard at this commit: the world changed and the shipped caches were not rebaked (`GODOT=... bash tools/ci/shipped_cache_check.sh --write`).
- ways_ridden: both a check failure (no heights judged) and a hang at the end: the 900 s guard killed it. Ask the owner of the test to make it quit on every path.
- house_room moved: now 5 homes in 3 kinds (stair_foot ways are new).

- SCRIPT ERROR: 0; engine orphans: none reported
