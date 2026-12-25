# Result 1225_190614_dungeons_gt3 (final, 19:25 UTC, by GT3)
- branch: claude/prod-places @ 3cd68da85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 6 not; SCRIPT ERROR lines 37; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_lord_halls | **red** | 3 | 0 | 1 |
| test_site_dungeon_build.part1 | **red** | 3 | 0 | 1 |
| test_site_dungeon_build.part2 | **red** | 2 | 0 | 2 |
| test_site_dungeon_build.part3 | **red** | 3 | 0 | 1 |
| test_site_dungeon_build.part4 | **red** | 2 | 0 | 2 |
| test_wide_bodies | **red** | 2 | 0 | 2 |

test_lord_halls:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "built" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
```

test_site_dungeon_build.part1:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
```

test_site_dungeon_build.part2:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
```

test_site_dungeon_build.part3:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
```

test_site_dungeon_build.part4:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
```

test_wide_bodies:
```
SCRIPT ERROR: Parse Error: Could not resolve class "SiteDungeonBuilder", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "built" variable because the value doesn't have a set type.
```
