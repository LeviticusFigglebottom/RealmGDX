# Result 1223_071447_dungeons (part, 3 to come, 10:28 UTC, by GT8)
- branch: claude/prod-moments-one@92923f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| moments_sewer | 0 | 226 | 0 | 0 |
| test_db_bots | 0 | 766 | 0 | 0 |
| test_shipped_cache | 0 | 41 | 0 | 0 |
| test_site_dungeon_plan | 0 | 275 | 0 | 0 |
| test_site_dungeon_story | 0 | 111 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 262 | 0 | 3 |

**moments_sewer** (rc=0, 226 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**test_db_bots** (rc=0, 766 s)
```
SUMMARY: 21/21 PASS, 0 FAIL (731333 ms)
```

**test_shipped_cache** (rc=0, 41 s)
```
PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=6 failed=0 total=6
```

**test_site_dungeon_plan** (rc=0, 275 s)
```
SUMMARY: 109/109 PASS, 0 FAIL
```

**test_site_dungeon_story** (rc=0, 111 s)
```
SUMMARY: 112/112 PASS, 0 FAIL
```

**test_valley_site_dungeon_mount** (rc=0, 262 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

## Earlier session (07:35 UTC, 8 parts and the lints)
- branch: claude/prod-moments-one @ 92923f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 exit 0, 0 not 0, 9 to come**

`test_site_dungeon_save.gd` and `test_site_dungeons.gd` do not exist on this commit, nor on claude/pc-one-trial or claude/prod-moments (only `site/site_dungeon_save.gd`, which is no test). In their place run here: test_site_dungeon_play, _plan, _build, _entrance, _story. Please name the ones meant if others were.

| lint | verdict |
|---|---|
| op_lint | **FAIL**: `MORE world/dungeons/blueprint/site_live.gd::points: 1, was 0`, at site_live.gd:57 `==` ; **not on the base**: green on claude/pc-one-trial b6d58511c (0 open operators). site_live.gd is the same on both. The branch adds a caller, site_moments.gd:200 `SiteLive.points(plan, level)`, so the likely cause is that worker code now reaches `points`, whose `c.get("pos") == null` compares a Variant |
| lambda_lint | pass |
| theme_lint check | pass (0 T01, 0 T02; 13048 = baseline) |
| public_lint | pass (0 findings) |

| suite | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| world/dungeons/tests/test_site_moments.gd -- --only=mine | 0 | 263 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=catacomb | 0 | 209 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=barrow | 0 | 277 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=smugglers_cove | 0 | 300 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=crypt | 0 | 275 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=ruin_hideout | 0 | 216 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=warren | 0 | 249 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=beast_nest | 0 | 243 | 0 | 0 |

**world/dungeons/tests/test_site_moments.gd -- --only=mine** (rc=0, 263s)
```
SUMMARY test_site_moments: 10 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=catacomb** (rc=0, 209s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=barrow** (rc=0, 277s)
```
SUMMARY test_site_moments: 5 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=smugglers_cove** (rc=0, 300s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=crypt** (rc=0, 275s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=ruin_hideout** (rc=0, 216s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=warren** (rc=0, 249s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=beast_nest** (rc=0, 243s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```
