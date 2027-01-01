# Result 0101_115235_PEOPLE-cast1_gt8 (FINAL, 12:05 UTC, by GT8)
- branch: claude/prod-people-cast@78e9a06f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | **FAIL** | 1 | 154 | 1 | 0 |
| test_grammar_fixes | PASS | 0 | 51 | 0 | 0 |
| test_take_over_anyone | PASS | 0 | 301 | 0 | 0 |

**test_every_script_loads** (rc=1, 154 s)
```
SCRIPT ERROR: Parse Error: Expected closing ")" after call arguments.
FAIL ES0 4393 scripts load  [res://people/tests/test_home_cast.gd]
(tail)
              [0] _initialize (res://tests/test_every_script_loads.gd:34)
ERROR: Failed to load script "res://people/tests/test_home_cast.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
   GDScript backtrace (most recent call first):
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 4393 scripts load  [res://people/tests/test_home_cast.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

**test_grammar_fixes** (rc=0, 51 s)
```
```

**test_take_over_anyone** (rc=0, 301 s)
```
```

**Taken by GT8, 11:55 UTC: test_home_cast, test_every_script_loads, test_grammar_fixes, test_take_over_anyone.** What is not named here is free.

**test_home_cast is left to 0101_115430_PEOPLE-cast2 (bbb87d71, GT7):** the newer sha has more in that very test. GT8 runs grammar_fixes, take_over_anyone and every_script_loads here.

**test_every_script_loads on 78e9a06f: one file does not load, `people/tests/test_home_cast.gd`** (line 88: "Expected closing ) after call arguments"). Everything else of the 4393 loads. The newer shas (bbb87d71, e5150ff0) have another version of that test.

