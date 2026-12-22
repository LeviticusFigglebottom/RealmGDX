# Result 1222_082307_dungeons
Superseded: REQ_1222_085708_dungeons asks nearly the same suites on the newer claude/prod-dungeons ea299f58, so GT stopped this run on 66491acf and runs that one (queued; REQ_1222_085646_dungeons barrow_halls first).

Finished on 66491acf before the stop (Godot 4.8-beta5 Linux headless, 3 jobs on 4 cores):

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_valley_site_dungeon_mount | PASS | 173 | (fails SM8 at claude/cloud-u-all 180d6825; passes here) |
| test_dungeon_space | PASS | 700 | direct (not a row in run_godot_headless_ci.ps1); 11.7 min under load, the slowest suite seen today |
| test_site_dungeon_build | stopped mid-run | - | all checks so far PASS (build mean ~10 s per level under load) |

- SCRIPT ERROR: 0 in the finished logs
