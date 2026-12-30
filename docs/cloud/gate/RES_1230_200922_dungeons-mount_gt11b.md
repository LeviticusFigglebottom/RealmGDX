# Result 1230_200922_dungeons-mount_gt11b (part, 1 to come, 20:21 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29-z @ c0846200dd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

GT12 and GT7 have the request; here only the reason why the slot does not stand.

Still to come: zz_probe_dungeon_mount


**The reason, already read on 6655e0bec7 (RES_1230_180509_preview-dungeons_gt11b.md):** slot 11, site_11, is the hand-made place **made_pumps_1** (kind smugglers_cove, seed 95128562), level 0; SiteDungeonWalk.lint: `STAIR_VOXEL_WIDTH:K00:up:13`. The stair K00 upward is 13 voxels wide and the rule wants more; all seven rooms of the level are reached. On batch 11 alone (e961322b) the row is green, for another place lies in that slot. The row zz_probe_dungeon_mount (a scratch copy that prints what the walk says) asks the same of c0846200.
