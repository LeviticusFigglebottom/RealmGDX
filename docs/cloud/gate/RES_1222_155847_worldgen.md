# Result 1222_155847_worldgen
- branch: claude/prod-worldgen2 @ a3ad0309bb2bf31c3539f542b2e984107b68465f; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 1500 s guard, 2-3 jobs on 4 cores; answered by GT3 (all parts done)

## test_ways_ridden (direct), set=0 and set=4, as asked
### set=0: PASS (exit 0, 385s), SCRIPT ERROR 0
```
ok   set 0: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["town:hearthfolk", "town:fjordfolk", "village:clanfolk"]; 8 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       4495 m of way felt, three tracks
ok   every track felt was judged (134844 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS
```
### set=4: PASS (exit 0, 313s), SCRIPT ERROR 0
```
ok   set 4: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["village:clanfolk", "village:clanfolk", "village:clanfolk"]; 7 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       4401 m of way felt, three tracks
ok   every track felt was judged (132042 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
```

## Suites (all direct runs; none is a row in run_godot_headless_ci.ps1)
| suite | verdict | seconds | notes |
|---|---|---|---|
| test_region_pages | **FAIL** (REGION PAGES: 1 FAILED) | 243 |  |
| test_region_sites | PASS () | 135 |  |
| test_region_sweep | PASS () | 299 |  |
| test_settlement_placement | PASS (SUMMARY PASS) | 58 |  |

test_region_pages red lines:
```
ok   Belorgard's field digest with the region on equals Belorgard built alone (f37e314f55ec0a2d)
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (f37e314f55ec0a2d; shipped -; read this run: on false, off false, user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin and user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin)
```
- test_region_pages: the same single red line as on 4a13c075, bc60d395 and 97a3168d (shipped field cache stale for this branch's field: game/shipped_cache has field_4fa0e5b5..., the field is keyed bf3cdcfd...; rebake with tools/ci/shipped_cache_check.sh --write).
- all parts done.
