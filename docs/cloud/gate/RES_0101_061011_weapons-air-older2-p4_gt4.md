# Result 0101_061011_weapons-air-older2-p4_gt4 (part, 06:21 UTC, 1 to come)
- branch: claude/prod-weapons-air-older2; run on e6c5e914; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 2

**probe_board_air does not load, here as with GT3, GT8 and GT10, and the cause is not the probe: `game/rig/tests/test_gear_on_back.gd:299` says `FigureOps.BONES`, and FigureOps has no such list** ("Cannot find member BONES in base FigureOps", seen with --check-only on that file; the probe extends it and only says that it cannot resolve it). BONES is in RigParts; the cloak and skirt bones the loop looks for are all in `FigureOps.EXTRA`, so that is the word to put there. **The same line stands on the tip of claude/prod-weapons-p4 (65d6c248e0): every suite built on test_gear_on_back is down with it.** Both halves run here now with that one word changed in my copy; the lines follow.

On the older code the suite does not load even then: lines 75, 77, 199-206 and 472 name `ArmsWorn.flat_crossbow` and `GearSeat.on_a_copy`, two switches for planted faults that this code does not have yet. In my copy they do nothing; the probe does not use them, so what it measures is the older code itself.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| probe_board_air | --fixed-fps 60 | RED (exit 1) | 3 | 0 | 1 | - | e6c5e914 |
| probe_board_air (line 299 mended in my copy) | --fixed-fps 60 | RED (exit 1) | 3 | 0 | 1 | - | e6c5e914 |

probe_board_air, the failing lines:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

probe_board_air, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

probe_board_air (line 299 mended in my copy), the failing lines:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

probe_board_air (line 299 mended in my copy), the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

To come: probe_board_air (the suite fitted to the older code in my copy)
