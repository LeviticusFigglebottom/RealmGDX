# Result 1229_175913_ui-plant_gt4 (final)
- branch: claude/prod-ui-r29-plant; run on d6c87d3c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 3

**test_voice_conductor does not load, so it says nothing about the plant; and the same file is on the head of claude/prod-ui-r29.** Line 206 calls `_ok(tag, condition, text)`; `_ok` in this file is `(tag, what: String, cond: bool, detail)` (line 31): the second and third argument are the wrong way round. It came with 7a1860f50f. Until they change places, the suite is red on your real branch too, and test_every_script_loads with it (by reading; not run there). Give me the new sha and I run it at once.

**test_grammar_fixes: check 10 bites and no other** ("nobody buries himself, nor who was only knocked down": of 52 asked 28 themselves, 12 living, 4 dead). As planted: the cure of 574e1d488b is what this tree lacks.


test_playtest3_wave2 is not run on this sha: 1229_184140_ui-plant2 replaces it; GT4 runs it there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_voice_conductor | - | RED (exit 1) | 3 | 0 | 3 | - | d6c87d3c |
| test_grammar_fixes | - | RED (exit 1) | 65 | 3.2 | 0 | - | d6c87d3c |

test_voice_conductor, the failing lines:
```
SCRIPT ERROR: Parse Error: Invalid argument for "_ok()" function: argument 2 should be "String" but is "bool".
SCRIPT ERROR: Parse Error: Cannot pass a value of type "String" as "bool".
SCRIPT ERROR: Parse Error: Invalid argument for "_ok()" function: argument 3 should be "bool" but is "String".
```

test_grammar_fixes, the failing lines:
```
CHECK FAIL 10. nobody buries himself, nor who was only knocked down [16, { "living": 12, "self": 28, "dead": 4, "asked": 52 }]
```
