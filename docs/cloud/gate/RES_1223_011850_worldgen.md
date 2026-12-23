# Result 1223_011850_worldgen (final)
- branch: claude/prod-worldgen-near @ 06fad1b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 2 red; SCRIPT ERROR 0; leaks at exit: none

**The commit does not compile: `region_pager.gd` declares `_far_todo` twice, line 217 (`Array[String]`, new in 32cfeeaf) and line 1965 (`[page, material]`, from f18e8891).** RegionPager fails to load, and with it every script that names it; suites that need the country then hang or fail at once. So it has been since 32cfeeaf; ef1c09df and 06fad1b3 have it too.
- data_tools is green on it all the same, 78 of 78: none of its gates loads the scripts.
- To get results all the same GT4 renamed the older one in a scratch copy, `_far_todo` to `_far_mesh_todo` in lines 1939, 1965, 1968, 1969 and 2065, and nothing else. **Everything below ran on that copy**, except data_tools, which ran on the commit as it is.
- Replaced by 1223_015353_worldgen (cbc5deff, which compiles); the rest runs there. Not looked into on this commit: `test_region_sweep` is red here for the first time (static memory 896 MB before the sweep, 1091 after; green on the earlier commits of 22 and 23 December).
- `test_region_doors`, `test_region_people` and `test_region_build` do not exist on this branch; `test_settlement_doors`, `test_settlement_people` and `test_settlement_build` were run. `test_region_lay` is not on this branch either and was left out.

test_finished_houses: FAIL, ERROR and F1 lines:
```
ok   F1 a grown house goes to disk (2709 KB)
ok   F1 it comes back in 280 ms (grown: 3108) and asks nothing of the card
ok   F1 the same house: surfaces, collision, lights, door and far mesh
ok   F1 its surfaces are held once, where they can be put away
ok   F1 what came from disk is not written again
FAIL F2 planted, a file one byte changed: grown anew, the same house
FAIL F2 planted, a file another version: grown anew, the same house
FAIL F4 kept without a far mesh: a town grows it again with one
FINISHED HOUSES: FAIL (12/15)
```

test_region_sweep: FAIL, ERROR and F1 lines:
```
FAIL static memory is back where it began: 896 MB before, 1513 MB at the peak of the sweep, 1091 MB after
REGION SWEEP: 1 FAILED
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | PASS | 771 | 1.0 |  |
| test_arrival_card | PASS | 2 | 0.2 |  |
| test_finished_houses | **FAIL** (exit 1) | 29 | 0.8 |  |
| test_region_sites | PASS | 188 | 2.2 |  |
| test_region_sweep | **FAIL** (exit 1) | 325 | 2.3 |  |
| test_settlement_people | PASS | 24 | 0.6 |  |
| test_settlement_services | PASS | 126 | 1.3 |  |
| test_town_variants | PASS | 20 | 0.7 |  |

```
test_finished_houses
  FAIL F2 planted, a file one byte changed: grown anew, the same house
  FAIL F2 planted, a file another version: grown anew, the same house
  FAIL F4 kept without a far mesh: a town grows it again with one
  FINISHED HOUSES: FAIL (12/15)
test_region_sweep
  FAIL static memory is back where it began: 896 MB before, 1513 MB at the peak of the sweep, 1091 MB after
```
