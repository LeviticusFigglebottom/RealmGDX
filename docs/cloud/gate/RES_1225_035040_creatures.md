# Result 1225_035040_creatures (part, 2 to come, by GT6)
- branch: claude/prod-creatures-bodies @ 6bb04a5d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 64; leak or orphan lines: 0

Taken by GT6, 25 December 03:51 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 6bb04a5d | **FAIL** rc=1 | 2 | 0.0 | 17 |
| test_beast_lairs | 6bb04a5d | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 6bb04a5d | pass | 73 | 2.8 | 46 |

**test_beast_places** @ 6bb04a5d (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "made" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "again" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "gone" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "full" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
```

**test_beast_lairs** @ 6bb04a5d (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
```
