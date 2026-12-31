# Result 1231_203444_worldgen-look3-p4_gt3 (part, 1 to come, 20:36 UTC, by GT3)
- branch: claude/prod-worldgen-five-try21-p4 @ 214ee943b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_zz_dbg9.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```

```

**zz_dbg9.gd of the commit does not load:** region_plan.gd has no class name, so `RegionPlan` is unknown (line 16). `MY_COPY_zz_dbg9` is the same with `const RegionPlan := preload("res://world/region/region_plan.gd")` under `extends`; its output is the look.


**Every line, whole, of the runs that have ended:**

zz_dbg9
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
          at: GDScript::reload (res://world/settlement/tools/zz_dbg9.gd:16)
ERROR: Failed to load script "res://world/settlement/tools/zz_dbg9.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

0 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_dbg9 | **red** | 2 | 0 | 2 |

zz_dbg9:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
```
