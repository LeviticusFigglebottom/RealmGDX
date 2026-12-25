# Result 1225_151343_weapons-slopesG4a_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-living-waters @ 3f3a2b40; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 15:19 UTC, whole, nine suites.** A short import comes first.

**test_river_fall: 3 of 16 red, and they are about what this head sets out to do** ("at one height, to the last corner"): 37 of 101281 places in the river are told another height than the sheet's, the worst 0.25 m; 36 of these are in Belorgard's upper channel; F: 28 low faces, at most 0.759 m down over one quad. Fewer places than before (58 at worst 0.085 m, 214 at 0.060 m on earlier heads), but the worst one is larger.

**test_region_pages: one red row, Belorgard's shipped field cache: this head has none baked for its field** (`shipped -`, the game made its own both times and the cells are equal). It wants the bake, not a mend. All other rows are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 3f3a2b40 | **FAIL** rc=1 | 133 | 3.9 | 0 |
| test_region_callers | 3f3a2b40 | pass | 126 | 4.0 | 0 |
| test_region_pages | 3f3a2b40 | **FAIL** rc=1 | 375 | 4.5 | 0 |
| test_old_jetty [--fixed-fps 60] | 3f3a2b40 | pass | 243 | 4.2 | 0 |
| test_built_waters | 3f3a2b40 | pass | 36 | 3.0 | 0 |
| test_leap_out | 3f3a2b40 | pass | 132 | 3.1 | 0 |
| test_own_stoop | 3f3a2b40 | pass | 94 | 3.1 | 0 |
| test_every_script_loads | 3f3a2b40 | pass | 128 | 3.0 | 0 |

**test_river_fall** @ 3f3a2b40 (rc=1, 133 s)
```
FAIL O in Belorgard's upper channel 2587 places, 36 of them told another height
FAIL F 4 pages, 1 falls on them: 28 low faces across 382736 corners of water; at most 0.759 m down over one quad (22794 ms)
FAIL O 101281 places in the river: the pager's height is the sheet's at all but 37 (worst 0.2500 m)
SUMMARY test_river_fall: 16 checks, 3 failed
```

**test_region_pages** @ 3f3a2b40 (rc=1, 375 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (92c0bc7214d67fc5; shipped -; read this run: on false, off false, user:voxel_field_76e407b2b80b15344a22ffa3.bin and user:voxel_field_76e407b2b80b15344a22ffa3.bin)
REGION PAGES: 1 FAILED
```
