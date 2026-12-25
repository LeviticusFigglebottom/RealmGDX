# Result 1225_190614_dungeons_gt3 (part, 4 to come, 19:24 UTC, by GT3)
- branch: claude/prod-places @ 3cd68da85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_site_dungeon_build.part1, test_site_dungeon_build.part2, test_site_dungeon_build.part3, test_site_dungeon_build.part4.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 2 not; SCRIPT ERROR lines 5; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_lord_halls | **red** | 3 | 0 | 1 |
| test_wide_bodies | **red** | 2 | 0 | 2 |

test_lord_halls:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "built" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
```

test_wide_bodies:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "built" variable because the value doesn't have a set type.
```
