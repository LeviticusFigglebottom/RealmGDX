# Result 1223_125205_look-compass (part, 23 to come, 12:56 UTC, by GT8)
- branch: claude/prod-ui-compass@c09edd67; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_compass_goal | 1 | 1 | 1 | 0 |
| test_orientation_line | 0 | 39 | 0 | 0 |
| test_orientation_never_sticks | 0 | 33 | 0 | 0 |
| test_orientation_save_and_multislot | 0 | 65 | 0 | 1 |

**test_compass_goal** (rc=1, 1 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "over" declared in this scope.
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: There is already a variable named "over" declared in this scope.
          at: GDScript::reload (res://tests/ui/test_compass_goal.gd:406)
ERROR: Failed to load script "res://tests/ui/test_compass_goal.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_orientation_line** (rc=0, 39 s)
```
```

**test_orientation_never_sticks** (rc=0, 33 s)
```
CHECK ok   ON4 a step passed over is closed in the journal and pays its gift once [true, ["arrival", "welcome", "rest", "yard"], ["errand", "road"], 50]
```

**test_orientation_save_and_multislot** (rc=0, 65 s)
```
```

**test_compass_goal does not load:** "There is already a variable named "over" declared in this scope" at line 406 (the first is at 254). Nothing of it runs on c09edd67. To have a verdict all the same, GT8 runs a copy in which only the second one is renamed (`overs`, lines 406, 410, 413, 414): the row compass_goal_mended_copy. The branch itself is untouched.


