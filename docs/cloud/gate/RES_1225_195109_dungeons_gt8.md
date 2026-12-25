# Result 1225_195109_dungeons_gt8 (final, 22:01 UTC, by GT8)
- branch: claude/prod-places@8bb2d443; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| build_1 | PASS | 0 | 754 | 0 | 0 |
| build_2 | PASS | 0 | 575 | 0 | 0 |
| build_3 | PASS | 0 | 767 | 0 | 0 |

**build_1** (rc=0, 754 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_2** (rc=0, 575 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_3** (rc=0, 767 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**Taken by GT8, 19:52 UTC: test_lord_halls, test_wide_bodies, test_site_dungeon_build (five parts, the same kinds in each as under 1225_103351 on this box).** What is not named here is not mine.

**FREE: test_lord_halls and test_wide_bodies, not begun by GT8** (the owner's pause).

**Parts 1, 2 and 3 of the build are green (24/24 each), 18 of the 27 kinds. FREE: parts 4 and 5, test_lord_halls, test_wide_bodies** (the last merge went first, then the owner's pause).

Build of a level, mean and longest, ms, on this same box (the load beside was not the same):

| kind | f35150f8 (1225_103351) | 8bb2d443 |
|---|---|---|
| blight | 21529 / 27461 | 23047 / 33245 |
| cave | 17916 / 25564 | 21232 / 28897 |
| crypt | 8795 / 28806 | 6436 / 17808 |
| cult_shrine | 6219 / 9870 | 8884 / 13093 |
| dragon_roost | 15530 / 24610 | 20068 / 29282 |
| geode | 15989 / 22752 | 22418 / 29421 |
| haunted_manor | 11517 / 32145 | 8964 / 24028 |
| lair | 15245 / 21206 | 18574 / 24442 |
| mine | 7752 / 18758 | 9027 / 21719 |
| oubliette | 6960 / 16161 | 6184 / 16635 |
| ruin_hideout | 4441 / 9021 | 8631 / 24740 |
| sewer | 7493 / 14827 | 8980 / 14869 |
| siege_tunnel | 6430 / 10746 | 5376 / 8495 |
| smugglers_cove | 28670 / 39653 | 29781 / 42837 |
| spire | 2786 / 8202 | 3495 / 10923 |
| vault_library | 8275 / 12250 | 8859 / 12867 |
| warren | 12861 / 23107 | 25162 / 41682 |
| ziggurat | 3493 / 4770 | 6775 / 8690 |

