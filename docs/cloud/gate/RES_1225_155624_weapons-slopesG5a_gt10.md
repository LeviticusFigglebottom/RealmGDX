# Result 1225_155624_weapons-slopesG5a_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 4b859b79; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 16:03 UTC, whole.**

**test_river_fall: the same three rows red as on 3f3a2b40, all but unchanged:** 36 of 101201 places told another height (37 before), the worst still 0.25 m, 35 of them in Belorgard's upper channel (36); 27 low faces (28), at most 0.759 m.

**test_region_pages: only Belorgard's shipped field cache, which this head has not baked; test_every_script_loads and test_region_callers green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 4b859b79 | **FAIL** rc=1 | 126 | 4.0 | 0 |
| test_region_pages | 4b859b79 | **FAIL** rc=1 | 355 | 4.5 | 0 |
| test_every_script_loads | 4b859b79 | pass | 116 | 3.0 | 0 |
| test_region_callers | 4b859b79 | pass | 110 | 3.9 | 0 |

**test_river_fall** @ 4b859b79 (rc=1, 126 s)
```
FAIL O in Belorgard's upper channel 2507 places, 35 of them told another height
FAIL F 4 pages, 1 falls on them: 27 low faces across 382416 corners of water; at most 0.759 m down over one quad (16611 ms)
FAIL O 101201 places in the river: the pager's height is the sheet's at all but 36 (worst 0.2500 m)
SUMMARY test_river_fall: 16 checks, 3 failed
```

**test_region_pages** @ 4b859b79 (rc=1, 355 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (5566fa59fdf6bf6a; shipped -; read this run: on false, off false, user:voxel_field_38817b776e1200630dbb37d5.bin and user:voxel_field_38817b776e1200630dbb37d5.bin)
REGION PAGES: 1 FAILED
```
