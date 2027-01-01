# Result 0101_002809_creatures-p4_gt4 (part, 00:30 UTC, 1 to come)
- branch: claude/prod-creatures-tells-p4; run on 446bd15e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1

**test_lord_strokes does not load on 446bd15e:** line 135, `var one := (...)` : the type cannot be inferred ("the value does not have a set type"). `var one: bool = (...)` loads. GT4 runs a copy with that one line changed, for the numbers; the copy is not pushed.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lord_strokes | - | RED (exit 1) | 3 | 0 | 1 | - | 446bd15e |

test_lord_strokes, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "one" variable because the value doesn't have a set type.
```

test_lord_strokes, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Cannot infer the type of "one" variable because the value doesn't have a set type.
          at: GDScript::reload (res://creatures/tests/test_lord_strokes.gd:135)
ERROR: Failed to load script "res://creatures/tests/test_lord_strokes.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

To come: test_lord_strokes, a copy with line 135 mended
