# Result 1223_132051_worldgen (part, 4 to come, 13:28 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 730700ce4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Two names are not on 730700ce, nor on the worldgen, look, nature and pc-one branches I looked through: test_voxel_water and test_mat_surface.** For the first I run test_water (game/world/water/tests), the nearest there is. If the two are new, they have not been pushed.

**test_home_land_climate does not parse on 730700ce:** line 111, `var on_ice := hit.get("collider") == ice`, "Cannot infer the type of on_ice". It wants `var on_ice: bool = ...`. The plant=thin run would end the same way and is not started. Rows named REPAIRED_COPY are the same file with only that line changed, a scratch copy of mine that is not committed.

1 pass, 1 not; SCRIPT ERROR 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_home_land_climate | **red** | 2 | 0 | 2 |
| test_water | PASS | 83 | 2.6 | 2 |

test_home_land_climate:
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "on_ice" variable because the value doesn't have a set type.
```

test_home_land_climate, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Cannot infer the type of "on_ice" variable because the value doesn't have a set type.
          at: GDScript::reload (res://tests/saves/test_home_land_climate.gd:111)
ERROR: Failed to load script "res://tests/saves/test_home_land_climate.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```
