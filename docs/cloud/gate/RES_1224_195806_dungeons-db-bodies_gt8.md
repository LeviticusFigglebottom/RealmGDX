# Result 1224_195806_dungeons-db-bodies_gt8 (final, 23:13 UTC, by GT8)
- branch: claude/cloud-db-bodies@f51be522; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_kinds_e2e | PASS | 0 | 159 | 0 | 1 |
| test_z_belorgard_fit | no verdict (killed) | 143 | 11 | 0 | 0 |

**test_db_kinds_e2e** (rc=0, 159 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**test_z_belorgard_fit** (rc=143, 11 s)
```
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Terminated
```

**Taken by GT8, 23:03 UTC: test_db_kinds_e2e, test_dungeon_roster, test_region_far, test_home_land, test_z_belorgard_fit.** What is not named here is not mine.

**Closed: 1224_230524_dungeons-db-bodies6 (3a1efe52, joined with next6) takes the place of this request.** The other suites named above were stopped here without a verdict; GT4, GT7 and GT9 have them on the new commit.

