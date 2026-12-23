# Result 1223_125205_look-compass (part, 21 to come, 12:59 UTC, by GT8)
- branch: claude/prod-ui-compass@c09edd67; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| compass_goal_mended_copy | 1 | 0 | 1 | 0 |
| test_compass_goal | 1 | 1 | 1 | 0 |
| test_orientation_card_moves_on | 1 | 118 | 0 | 1 |
| test_orientation_line | 0 | 39 | 0 | 0 |
| test_orientation_never_sticks | 0 | 33 | 0 | 0 |
| test_orientation_save_and_multislot | 0 | 65 | 0 | 1 |
| test_qa_first_hour_and_save_fuzz_bot | 0 | 42 | 0 | 0 |

**compass_goal_mended_copy** (rc=1, 0 s)
```
SCRIPT ERROR: Parse Error: Cannot call non-static function "call()" on the class "res://quests/quest_goal.gd" directly. Make an instance instead.
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Cannot call non-static function "call()" on the class "res://quests/quest_goal.gd" directly. Make an instance instead.
          at: GDScript::reload (res://tests/ui/test_compass_goal_gt8.gd:408)
ERROR: Failed to load script "res://tests/ui/test_compass_goal_gt8.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_compass_goal** (rc=1, 1 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "over" declared in this scope.
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: There is already a variable named "over" declared in this scope.
          at: GDScript::reload (res://tests/ui/test_compass_goal.gd:406)
ERROR: Failed to load script "res://tests/ui/test_compass_goal.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_orientation_card_moves_on** (rc=1, 118 s)
```
  FAIL OM1 a night taken before the Flagon was entered: in the morning the card asks for the market  ["arrival", "rest", "A Night Under the Flagon\'s Roof"]
  FAIL OM2 a lesson struck before the yard's card counts  [1, { "ahead": { "yard.light": 1 }, "arrival_tick": 2875140, "bought_base": 0, "card_hidden": false, "coin_cp": 0, "done": ["arrival", "welcome"], "drive": "drive.debt", "finished_tick": -1, "flavour": "blade", "items": [], "marta": 1, "night_over": 0, "offer_pending": false, "offered_tick": 2875140, "pinned": ["arrival", "welcome", "rest"], "progress": { "rested": 1 }, "rest_base": 0, "rewarded": ["arrival", "welcome"], "schema_version": 1, "set_aside": [], "started_tick": 2875140, "status": "active", "step": 2, "step_tick": 2875140 }]
  FAIL OM3 an old save with the card stuck moves on by itself  ["welcome", "rest"]
  FAIL OM4 no night at all: gone in the forenoon, not before  [[1380, "arrival"], "arrival"]
ORIENTATION MOVES ON: FAIL (4 checks, 4 failed)
```

**test_orientation_line** (rc=0, 39 s)
```
```

**test_orientation_never_sticks** (rc=0, 33 s)
```
CHECK ok   ON4 a step passed over is closed in the journal and pays its gift once [true, ["arrival", "welcome", "rest", "yard"], ["errand", "road"], 50]
```

**test_orientation_save_and_multislot** (rc=0, 65 s)
```
```

**test_qa_first_hour_and_save_fuzz_bot** (rc=0, 42 s)
```
ok   [FUZZ_1_MARKET] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_2_QUEST] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_3_DEED] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_4_FINAL] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
```

**test_compass_goal does not load:** "There is already a variable named "over" declared in this scope" at line 406 (the first is at 254). Nothing of it runs on c09edd67. To have a verdict all the same, GT8 runs a copy in which only the second one is renamed (`overs`, lines 406, 410, 413, 414): the row compass_goal_mended_copy. The branch itself is untouched.

Behind it stands a second one, at line 408: `Goal.call(&"_resident", ...)` on the script itself ("Cannot call non-static function "call()" on the class"). Written `Goal._resident(v, a.speaker)` in the copy: row compass_goal_mended_copy2. (compass_goal_mended_copy has only the first mend and does not load.)


