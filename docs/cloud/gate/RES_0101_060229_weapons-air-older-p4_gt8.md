# Result 0101_060229_weapons-air-older-p4_gt8 (FINAL, 06:12 UTC, by GT8)
- branch: claude/prod-weapons-air-older@4a03ab6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_board_air | **FAIL** | 1 | 0 | 1 | 0 |

**probe_board_air** (rc=1, 0 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**Taken by GT8, 06:04 UTC: probe_board_air.** What is not named here is free.

**probe_board_air does not load on 4a03ab6c, and the cause is its parent, not the probe:** it extends test_gear_on_back.gd, and that one was written for newer code. On this older code it stops at six places for three names that are not there yet: `ArmsWorn.flat_crossbow` (line 75), `GearSeat.on_a_copy` (77, 199, 200, 206) and `FigureOps.BONES` (299). The old side needs a parent without these three, or the three asked for only where they exist (`has_method`, `get`). Nothing was measured.

