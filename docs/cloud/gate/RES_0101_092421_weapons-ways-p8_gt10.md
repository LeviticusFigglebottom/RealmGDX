# Result 0101_092421_weapons-ways-p8_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-p8 @ e4f1a98b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 4 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 4; leak or orphan lines: 0

probe_ and table_ rows are measurements: their lines are the answer, rc is no verdict.
**Taken by GT10, 09:27 UTC: probe_lens_way0, probe_lens_way2, probe_lens_way8, probe_lens_way63.** What is not named here is free.
None of the four loads on this commit: probe_lens_way.gd, which they extend, cannot be resolved. Replaced by 0101_093537_weapons-ways2-p8.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_lens_way0 | e4f1a98b | **FAIL** rc=1 | 2 | 0.0 | 1 |
| probe_lens_way2 | e4f1a98b | **FAIL** rc=1 | 2 | 0.0 | 1 |
| probe_lens_way8 | e4f1a98b | **FAIL** rc=1 | 2 | 0.0 | 1 |
| probe_lens_way63 | e4f1a98b | **FAIL** rc=1 | 2 | 0.0 | 1 |

**probe_lens_way0** @ e4f1a98b (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
```

probe_lens_way0 @ e4f1a98b, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
          at: GDScript::reload (res://actors/player/tests/probe_lens_way0.gd:1)
ERROR: Failed to load script "res://actors/player/tests/probe_lens_way0.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**probe_lens_way2** @ e4f1a98b (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
```

probe_lens_way2 @ e4f1a98b, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
          at: GDScript::reload (res://actors/player/tests/probe_lens_way2.gd:1)
ERROR: Failed to load script "res://actors/player/tests/probe_lens_way2.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**probe_lens_way8** @ e4f1a98b (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
```

probe_lens_way8 @ e4f1a98b, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
          at: GDScript::reload (res://actors/player/tests/probe_lens_way8.gd:1)
ERROR: Failed to load script "res://actors/player/tests/probe_lens_way8.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**probe_lens_way63** @ e4f1a98b (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
```

probe_lens_way63 @ e4f1a98b, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://actors/player/tests/probe_lens_way.gd".
          at: GDScript::reload (res://actors/player/tests/probe_lens_way63.gd:1)
ERROR: Failed to load script "res://actors/player/tests/probe_lens_way63.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```
