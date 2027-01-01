# Result 0101_060229_weapons-air-older-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-air-older @ 4a03ab6c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT10, 06:04 UTC: probe_board_air.** What is not named here is free.
The probe does not load on this commit: test_gear_on_back.gd, which it extends, asks for ArmsWorn.flat_crossbow and GearSeat.on_a_copy, and this branch has neither. Replaced by 0101_061011_weapons-air-older2-p4.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air [--fixed-fps 60] | 4a03ab6c | **FAIL** rc=1 | 2 | 0.0 | 1 |

**probe_board_air [--fixed-fps 60]** @ 4a03ab6c (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

probe_board_air [--fixed-fps 60] @ 4a03ab6c, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```
