# Result 1222_140902_worldgen
- branch: claude/prod-worldgen2 @ bc60d3950f8e982d5eae1e3c1110affe7171d688; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME; all direct runs (not rows in run_godot_headless_ci.ps1)
- test_ways_ridden set=0..4 not run here: REQ_1222_151417 (4a13c075) replaced it before it started; they run there.

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_settlement_dress | **FAIL** 2 | 92 | seed 1: 1 breach (3 at 97a3168d), seed 3: 1 breach |
| test_settlement_placement | PASS | 167 | fixed |
| test_settlement_services | PASS 106/106 | 140 | |
| test_settlement_people | 18/19: one timing line | 62 | 61.1 ms vs 50 ms limit on a loaded box: number, not a verdict |
| test_settlement_looks | PASS 10/10 | 63 | |
| test_town_variants | PASS | 26 | |
| test_region_callers | PASS | 196 | |
| test_region_far | PASS | 437 | |
| test_region_sites | PASS | 212 | |
| test_settlement_tiers | PASS 21/21 | 310 | |
| test_region_pages | **FAIL** 1 | 415 | Belorgard shipped field cache missing (unchanged since de273a66) |
| test_region_sweep | PASS | 381 | |
| test_settlement_doors | PASS 30/30 | 403 | |

```
test_settlement_dress  FAIL seed 1: the rule holds on 3 settlements (1 breaches)
                       FAIL seed 3: the rule holds on 3 settlements (1 breaches)
test_settlement_people FAIL cast of every settlement of a valley: 61.1 ms (limit 50)
test_region_pages      FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (f37e314f55ec0a2d; shipped -; ...)
```
- SCRIPT ERROR: 0; engine orphans: none reported
