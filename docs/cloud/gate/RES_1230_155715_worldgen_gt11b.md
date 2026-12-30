# Result 1230_155715_worldgen_gt11b (part, 5 to come, 16:13 UTC, by GT11's second session)
- branch: claude/prod-worldgen-four-try3 @ be583258bb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 2 not**; SCRIPT ERROR lines, all runs: 2

Taken by GT11b, 16:00 UTC: test_every_script_loads, the tool zz_10, test_wall_grain, test_settlement_placement, test_settlement_planner, test_settlement_services and test_settlement_dress. **Free:** test_quarter_edge, test_quarter_edge_places, test_settlement_animals, test_settlement_looks, test_settlement_voice, test_biome_looks, test_hamlets_whole, test_quarters.

Still to come: test_settlement_dress, test_settlement_placement, test_settlement_planner, test_settlement_services, zz_10_REPAIRED_COPY

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| zz_10 | be583258bb | RED | 1 | 0 | 1 | 0 | 2 |
| test_wall_grain | be583258bb | pass | 92 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | be583258bb | RED | 143 | 3.0 | 1 | 0 | 2 |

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

### test_every_script_loads, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: The member "Sky" shadows a native class.
at: GDScript::reload (res://world/settlement/tools/zz_10.gd:3)
FAIL ES0 3740 scripts load  [res://world/settlement/tools/zz_10.gd]
--- last lines
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3740 scripts load  [res://world/settlement/tools/zz_10.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

### test_wall_grain, run 1: the lines asked for (14)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     townhouse of the hearthfolk        specks: 3.2 % before, 0.1 % now
     cottage of the imperial            specks: 0.1 % before, 0.4 % now
     tavern of the hearthfolk           specks: 2.1 % before, 0.3 % now
     boat_longhouse of the fjordfolk    specks: 6.9 % before, 0.3 % now
     smithy of the hearthfolk           specks: 2.1 % before, 0.3 % now
     market_hall of the imperial        specks: 7.4 % before, 0.1 % now
     barn of the clanfolk               specks: 3.1 % before, 0.1 % now
ok   WG1 the same buildings but for shades []
ok   WG2 no speckle up a wall []
ok   WG3 without the pass 6 of 7 kinds are speckled
ok   WG4 asked for by the style alone
     it costs at most 677 ms a building
WALL GRAIN: PASS
```

**world/settlement/tools/zz_10.gd does not parse on be583258: the member "Sky" shadows a native class (Godot 4.8-beta5).** Give the constant another name. The row zz_10_REPAIRED_COPY is a scratch copy here with only that word changed (Sky to SkyC); its ZZ lines are below.
