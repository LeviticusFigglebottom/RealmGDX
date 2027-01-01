# Result 0101_061248_weapons-flatbow-p4_gt8 (part, 8 to come, 06:19 UTC, by GT8)
- branch: claude/prod-weapons-flatbow@08fcbad2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_board_air | **FAIL** | 1 | 0 | 1 | 0 |
| test_arms_worn | PASS | 0 | 43 | 0 | 0 |
| test_at_ease | PASS | 0 | 206 | 0 | 0 |
| test_board_air | **FAIL** | 1 | 1 | 1 | 0 |

**probe_board_air** (rc=1, 0 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_board_air.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_arms_worn** (rc=0, 43 s)
```
```

**test_at_ease** (rc=0, 206 s)
```
```

**test_board_air** (rc=1, 1 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Identifier "DEEP" not declared in the current scope.
          at: GDScript::reload (res://rig/tests/test_board_air.gd:82)
ERROR: Failed to load script "res://rig/tests/test_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**Taken by GT8, 06:13 UTC: test_board_air, probe_board_air, test_gear_on_back, test_arms_worn, test_bow_on_his_back, test_ride_pose, test_gear_through_play, test_cloak_under_board, test_at_ease, test_every_script_loads, test_list_guard.** What is not named here is free.

**test_cloak_under_board does not exist on 08fcbad2** (it is on claude/prod-motion-board-p4), so it is not run.

**test_board_air and probe_board_air do not load on 08fcbad2:** test_board_air.gd:82 asks for `DEEP`, which its parent test_gear_on_back.gd has on claude/prod-weapons-p4 (`const DEEP := 0.04`) and not on this branch. GT8 plays both with that one line added to test_board_air.gd and nothing else: the rows `_with_DEEP_0.04`.

