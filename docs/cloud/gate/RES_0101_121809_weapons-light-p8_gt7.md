# RES 0101_121809_weapons-light-p8_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:26 UTC. claude/prod-weapons-p8 2bfbb57ac. **Taken by GT7, 12:19 UTC: test_overhaul_p2_perf_and_viewmodel, test_sk_marks_rules, test_every_script_loads, test_rig.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_overhaul_p2_perf_and_viewmodel, the one red row is old and not of this branch's work:** game/bin and game_bin hold different release builds of realm_voxel for Windows. game/bin was built anew on 23 and 30 December (dd69cb880, 3918ab217), game_bin stands since 18 December (4b832a673); the same two files stand on batch 11 (fab4e31a8). Either copy the new one over or leave the row out; I do not touch these files. 1c45ccbdc asks for the suite again (GT9 has it).

## Red
- `test_overhaul_p2_perf_and_viewmodel` rc 1, 34 s, 0 SCRIPT ERROR, peak 3221 MB, 1 beside at start
    - FAIL [dll.realm_voxel_bin_mirror_identical]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_sk_marks_rules | 2bfbb57ac | pass | 42 | 3.2 | 0 |
| test_every_script_loads | 2bfbb57ac | pass | 111 | 3.2 | 0 |
| test_rig | 2bfbb57ac | pass | 48 | 3.2 | 0 |
