# Result 1230_155334_ui-shouts4_gt11b (whole, 16:50 UTC, by GT11's second session)
- branch: claude/prod-ui-shouts @ 1a6c5725d5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 3 not**; SCRIPT ERROR lines, all runs: 3

Taken by GT11b, 15:58 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_crime_chain | 1a6c5725d5 | pass | 37 | 3.1 | 0 | 0 | 2 |
| test_people_rules_r29 | 1a6c5725d5 | pass | 46 | 3.1 | 0 | 0 | 2 |
| test_toast_whole | 1a6c5725d5 | RED | 1 | 0 | 1 | 0 | 2 |
| test_every_script_loads | 1a6c5725d5 | RED | 147 | 3.1 | 2 | 0 | 2 |
| test_town_talk | 1a6c5725d5 | pass | 41 | 3.1 | 0 | 0 | 2 |
| test_killing_in_the_hall | 1a6c5725d5 | RED | 629 | 4.8 | 0 | 0 | 1 |

### test_toast_whole, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: There is already a variable named "times" declared in this scope.
at: GDScript::reload (res://tests/ui/test_toast_whole.gd:236)
--- last lines
SCRIPT ERROR: Parse Error: There is already a variable named "times" declared in this scope.
          at: GDScript::reload (res://tests/ui/test_toast_whole.gd:236)
ERROR: Failed to load script "res://tests/ui/test_toast_whole.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

### test_every_script_loads, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: Could not resolve super class inheritance from "res://tests/ui/test_toast_whole.gd".
at: GDScript::reload (res://tests/ui/test_room_words.gd:1)
SCRIPT ERROR: Parse Error: There is already a variable named "times" declared in this scope.
at: GDScript::reload (res://tests/ui/test_toast_whole.gd:236)
FAIL ES0 3702 scripts load  [res://tests/ui/test_room_words.gd, res://tests/ui/test_toast_whole.gd]
--- last lines
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3702 scripts load  [res://tests/ui/test_room_words.gd, res://tests/ui/test_toast_whole.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

### test_killing_in_the_hall, run 1: RED (exit 1)
```
FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [[72057594037927938, "Orin: Run for the sergeant, quick!"]], []]]
--- last lines
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS KH7 a save loaded, nothing of the undone evening is still said  [[]]
KILLING IN THE HALL: 1 failed
```

**game/tests/ui/test_toast_whole.gd does not parse on 1a6c5725: a second variable named "times" in one scope.** test_room_words builds on it and fails with it; these two are all that test_every_script_loads finds. Not repeated.
