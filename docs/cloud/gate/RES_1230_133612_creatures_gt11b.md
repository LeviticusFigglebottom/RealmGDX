# Result 1230_133612_creatures_gt11b (part, 3 to come, 14:18 UTC, by GT11's second session)
- branch: claude/prod-creatures-b13 @ a9e2300e58; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 2 not**; SCRIPT ERROR lines, all runs: 2

Taken by GT11b, 14:00 UTC: the suites named here; what nobody has named is free.

Still to come: test_creatures, test_every_script_loads, test_wild_monsters

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_warns | a9e2300e58 | pass | 32 | 3.2 | 0 | 0 | 2 |
| test_wild_monsters | a9e2300e58 | RED | 1 | 0 | 1 | 0 | 2 |
| test_every_script_loads | a9e2300e58 | RED | 120 | 3.2 | 1 | 0 | 2 |

### test_wild_monsters, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
at: GDScript::reload (res://ai/tests/test_wild_monsters.gd:459)
--- last lines
SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
          at: GDScript::reload (res://ai/tests/test_wild_monsters.gd:459)
ERROR: Failed to load script "res://ai/tests/test_wild_monsters.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

### test_every_script_loads, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
at: GDScript::reload (res://ai/tests/test_wild_monsters.gd:459)
FAIL ES0 3720 scripts load  [res://ai/tests/test_wild_monsters.gd]
--- last lines
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3720 scripts load  [res://ai/tests/test_wild_monsters.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```
