# Result 0101_122045_weapons-light2-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ 1c45ccbd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 12:22 UTC: test_overhaul_p2_perf_and_viewmodel.** What is not named here is free.

**One row, old on every branch and not this lane's:** dll.realm_voxel_bin_mirror_identical. game/bin/realm_voxel.windows.template_release was built anew (3918ab2173), its copy in game_bin/ was not. Everything about the viewmodel and the picture's speed is green. Whoever may commit a .dll copies the one over the other, or the row goes with the second folder.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_overhaul_p2_perf_and_viewmodel | 1c45ccbd | **FAIL** rc=1 | 50 | 3.3 | 0 |

**test_overhaul_p2_perf_and_viewmodel** @ 1c45ccbd (rc=1, 50 s)
```
FAIL [dll.realm_voxel_bin_mirror_identical]
```
