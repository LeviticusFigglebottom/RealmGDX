# Result 1223_144846_people-batch5b (complete, by GT6)
- branch: claude/pc-one-batch5 @ 6db56d50; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**test_data_packs 568 of 569: the one red is the stale shipped inn** ("no pack still hits the shipped files", inn empty), the same as SC04, SC05, SC07 of test_shipped_cache on this commit (1223_145435_weapons-slopesMC): bake with `tools/ci/shipped_cache_check.sh --write`.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_law | 6db56d50 | pass | 556 | 3.5 | 0 |
| test_save_released_formats | 6db56d50 | pass | 52 | 2.2 | 0 |
| test_town_variants | 6db56d50 | pass | 44 | 2.3 | 0 |
| test_region_sites | 6db56d50 | pass | 203 | 3.3 | 0 |
| test_region_plan | 6db56d50 | pass | 72 | 2.2 | 0 |
| test_data_packs | 6db56d50 | **FAIL** rc=1 | 137 | 2.4 | 0 |
| data_tools | 6db56d50 | pass | 1148 | 2.3 | 0 |

**test_data_packs** @ 6db56d50 (rc=1, 137 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='27b0b2e2'
```
