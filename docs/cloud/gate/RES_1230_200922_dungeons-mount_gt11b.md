# Result 1230_200922_dungeons-mount_gt11b (part, 1 to come, 20:30 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29-z @ c0846200dd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

GT12 and GT7 have the request; here only the reason why the slot does not stand.

Still to come: zz_probe_dungeon_mount


**On c0846200 the reason is another one than on 6655e0bec7, and GT7 had it first (on e92107fb):** slot 11, site_11, is there the dragon's roost (kind dragon_roost, no preset, seed 95128562), level 0. SiteDungeonWalk.lint: `UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)`: the set piece of room L0R04 cannot be reached. The six rooms of the level themselves are.

My first word here, the narrow stair K00 of made_pumps_1, is true of 6655e0bec7 only (RES_1230_180509_preview-dungeons_gt11b.md): the same seed lays another place there. **Take no notice of it for this sha.** The row is a scratch copy that prints what the walk says; nothing else is changed in it.
