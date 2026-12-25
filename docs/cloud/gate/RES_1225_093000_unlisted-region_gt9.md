# Result 1225_093000_unlisted-region_gt9 (complete, by GT9)
- branch: claude/cloud-z-batch9 @ e6a20152; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 09:14 UTC: test_region_places, test_region_readers, test_region_pages, test_region_far, test_region_sites, test_region_callers, test_far_water, test_gate_roads_clear.** What is not named here is free.

**test_region_pages, one row red, the shipped cache alone:** Belorgard's field on this tree is 77efe620d196a25584e3cbba and no shipped file has that name; the caches want baking on the final tree.

**test_region_places and test_region_readers: again, disk.** Their first start at 09:14 UTC found no room and was no run; the others had begun before or after.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_places | e6a20152 | pass | 283 | 4.9 | 0 |
| test_region_readers | e6a20152 | pass | 135 | 4.0 | 0 |
| test_region_pages | e6a20152 | **FAIL** rc=1 | 410 | 4.6 | 0 |
| test_region_far | e6a20152 | pass | 379 | 5.9 | 0 |
| test_region_sites | e6a20152 | pass | 201 | 4.1 | 0 |
| test_region_callers | e6a20152 | pass | 116 | 4.0 | 0 |
| test_far_water | e6a20152 | pass | 161 | 3.1 | 0 |
| test_gate_roads_clear | e6a20152 | pass | 225 | 3.2 | 0 |

**test_region_pages** @ e6a20152 (rc=1, 410 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_77efe620d196a25584e3cbba.bin and user:voxel_field_77efe620d196a25584e3cbba.bin)
REGION PAGES: 1 FAILED
```
