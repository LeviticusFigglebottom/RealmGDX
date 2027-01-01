# Result 0101_114611_weapons-tf2b-p8_gt8 (part, 4 to come, 11:54 UTC, by GT8)
- branch: claude/prod-weapons-lens-0646@3f0d66a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_big_foe_camera | PASS | 0 | 71 | 0 | 0 |
| test_room_lens_places | **FAIL** | 1 | 1 | 1 | 0 |

**test_big_foe_camera** (rc=0, 71 s)
```
```

**test_room_lens_places** (rc=1, 1 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/visual_audit/close_lens_film.gd".
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/visual_audit/close_lens_film.gd".
          at: GDScript::reload (res://actors/player/tests/test_room_lens_places.gd:1)
ERROR: Failed to load script "res://actors/player/tests/test_room_lens_places.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**Taken by GT8, 11:47 UTC: test_tall_foe_in_hall, test_big_foe_camera, test_room_lens, test_room_lens_places, test_wall_camera, test_tight_camera.** What is not named here is free.

