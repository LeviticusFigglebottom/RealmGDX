# Result 1231_200036_worldgen-whole2-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-worldgen-five-try18-p4 @ 63b031a4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 9; leak or orphan lines: 0

taken by GT6: test_towns_whole for shattered_provinces (1 to 4) and for dark_age (1 to 4), 20:03 UTC. **All else that GT3 has not named is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 | 63b031a4 | **FAIL** rc=1 | 2 | 0.0 | 9 |

**test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4** @ 63b031a4 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
```

test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 @ 63b031a4, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:103)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:104)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:104)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:118)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:126)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:163)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:185)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:229)
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
          at: GDScript::reload (res://world/settlement/tests/test_towns_whole.gd:312)
ERROR: Failed to load script "res://world/settlement/tests/test_towns_whole.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```
