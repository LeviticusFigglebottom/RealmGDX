# Result 1222_155847_worldgen
- branch: claude/prod-worldgen2 @ a3ad0309bb2bf31c3539f542b2e984107b68465f; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME; all direct runs (not rows in run_godot_headless_ci.ps1)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_settlement_placement | PASS | 57 | |
| test_region_sites | PASS | 129 | |
| test_region_pages | **FAIL** 1 | 177 | Belorgard shipped field cache missing (unchanged since de273a66): rebake the shipped caches |
| test_region_sweep | PASS | 338 | |
| test_ways_ridden set=0 | **PASS** (exit 0) | 337 | town 0, road 0 places a cart would stop at |
| test_ways_ridden set=4 | **PASS** (exit 0) | 244 | town 0, road 0 |

```
test_region_pages FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (f37e314f55ec0a2d; shipped -; read this run: on false, off false, ...)
```

### test_ways_ridden set=0: FAIL/SUMMARY lines and every line with 9 leading blanks
```
SUMMARY PASS
```

### test_ways_ridden set=4: FAIL/SUMMARY lines and every line with 9 leading blanks
```
SUMMARY PASS
```

- SCRIPT ERROR: 0; engine orphans: none reported
