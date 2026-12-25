# Result 1225_093000_unlisted-region_gt9 (part, 3 to come, by GT9)
- branch: claude/cloud-z-batch9 @ e6a20152; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 09:14 UTC: test_region_places, test_region_readers, test_region_pages, test_region_far, test_region_sites, test_region_callers, test_far_water, test_gate_roads_clear.** What is not named here is free.

**test_region_pages, one row red, the shipped cache alone:** Belorgard's field on this tree is 77efe620d196a25584e3cbba and no shipped file has that name; the caches want baking on the final tree.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_places | e6a20152 | **NOT RUN** | 0 |  | 0 |
| test_region_readers | e6a20152 | **NOT RUN** | 0 |  | 0 |
| test_region_pages | e6a20152 | **FAIL** rc=1 | 410 | 4.6 | 0 |
| test_region_sites | e6a20152 | pass | 201 | 4.1 | 0 |
| test_region_callers | e6a20152 | pass | 116 | 4.0 | 0 |

**test_region_places** @ e6a20152 (rc=-1, 0 s)
```
worktree:  write file docs/visual-audit/polish/before/x21_notice_board_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x22_atlas_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x25_road_encounter_1920x1080.png
error: unable to write file docs/visual-audit/slice-ws2/README.md
error: unable to write file docs/visual-audit/slice-ws3/README.md
error: unable to write file docs/visual-audit/ui/CLOUD_ART_REPORT.md
error: unable to write file docs/visual-audit/ui/README.md
fatal: cannot create directory at 'docs/visual-audit/ui/after': No space left 
```

**test_region_readers** @ e6a20152 (rc=-1, 0 s)
```
worktree: fore/08_cottage_flagon_1920x1080.png
error: unable to write file docs/visual-audit/world/before/09_highroad_bridge_mill_1920x1080.png
error: unable to write file docs/visual-audit/world/before/10_deepwood_shrine_tower_1920x1080.png
error: unable to write file docs/visual-audit/world/before/x77_scene_hamlet_1920x1080.png
error: unable to write file docs/world-grammar/valley_layout_seed1.json
error: unable to write file docs/world-grammar/valley_plan_seed1.json
error: unable to write file docs/world-grammar/valley_plan_seed1.png
fatal: cannot create directory at 'dumps': No space left 
```

**test_region_pages** @ e6a20152 (rc=1, 410 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_77efe620d196a25584e3cbba.bin and user:voxel_field_77efe620d196a25584e3cbba.bin)
REGION PAGES: 1 FAILED
```
