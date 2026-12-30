# Result 1230_155715_worldgen_gt11b (part, 7 to come, 16:12 UTC, by GT11's second session)
- branch: claude/prod-worldgen-four-try3 @ be583258bb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 1

Taken by GT11b, 16:00 UTC: test_every_script_loads, the tool zz_10, test_wall_grain, test_settlement_placement, test_settlement_planner, test_settlement_services and test_settlement_dress. **Free:** test_quarter_edge, test_quarter_edge_places, test_settlement_animals, test_settlement_looks, test_settlement_voice, test_biome_looks, test_hamlets_whole, test_quarters.

Still to come: test_every_script_loads, test_settlement_dress, test_settlement_placement, test_settlement_planner, test_settlement_services, test_wall_grain, zz_10_REPAIRED_COPY

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| zz_10 | be583258bb | RED | 1 | 0 | 1 | 0 | 2 |

### zz_10, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: The member "Sky" shadows a native class.
at: GDScript::reload (res://world/settlement/tools/zz_10.gd:3)
--- last lines
SCRIPT ERROR: Parse Error: The member "Sky" shadows a native class.
          at: GDScript::reload (res://world/settlement/tools/zz_10.gd:3)
ERROR: Failed to load script "res://world/settlement/tools/zz_10.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**world/settlement/tools/zz_10.gd does not parse on be583258: the member "Sky" shadows a native class (Godot 4.8-beta5).** Give the constant another name. The row zz_10_REPAIRED_COPY is a scratch copy here with only that word changed (Sky to SkyC); its ZZ lines are below.
