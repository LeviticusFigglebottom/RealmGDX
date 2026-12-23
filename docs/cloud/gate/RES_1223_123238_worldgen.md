# Result 1223_123238_worldgen (part, 5 to come, 12:46 UTC, by GT3)
- branch: claude/prod-worldgen-land @ 83245ec2c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_land_of cannot end on 83245ec2, by a fault of the test: line 53 calls `create_with(..., PackedStringArray())`, and the fourth argument is a Dictionary (`{}`; map_layers_check.gd:20 has it right).** The SCRIPT ERROR ends `_run`, nothing calls quit, and the run stands for ever; I stopped all three after 8 to 10 minutes (shown as red below, rc -15). Its first 16 rows are green; the atlas, the roads and the talk were not reached. (plant=word is caught before line 53, plant=atlas is not reached.)
Rows named REPAIRED_COPY are the same file with only that argument changed to `{}`, a scratch copy of mine that is not committed.

**With that one argument mended the suite is PASS, 38 rows, 32 s; plant=word fails on its one row ("frozen: jungle lies 36 degrees off") and plant=atlas on its one ("3268 of 3268 cells wrong").** So the game's side is green and only the test wants the change.

3 pass, 5 not; SCRIPT ERROR 3; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_config_live_world | PASS | 30 | 2.0 | 3 |
| test_land_of | **red** | 627 | 2.1 | 2 |
| test_land_of_REPAIRED_COPY | PASS | 32 | 2.1 | 1 |
| test_land_of_REPAIRED_COPY_plant_atlas | **red** | 32 | 2.1 | 3 |
| test_land_of_REPAIRED_COPY_plant_word | **red** | 33 | 2.1 | 2 |
| test_land_of_plant_atlas | **red** | 504 | 2.1 | 2 |
| test_land_of_plant_word | **red** | 587 | 2.1 | 2 |
| test_preset_rules_reach | PASS | 57 | 2.0 | 3 |

test_land_of:
```
SCRIPT ERROR: Invalid type in function 'create_with (via call)' in base 'Chronicle'. Cannot convert argument 5 from PackedStringArray to Dictionary.
```

test_land_of_REPAIRED_COPY_plant_atlas:
```
FAIL the atlas shows the Chronicle's own land in the climate: 3268 of 3268 cells wrong
SUMMARY 1 FAILED
```

test_land_of_REPAIRED_COPY_plant_word:
```
FAIL frozen: every class of land is one that can lie there ["jungle lies 36 degrees off"]
SUMMARY 1 FAILED
```

test_land_of_plant_atlas:
```
SCRIPT ERROR: Invalid type in function 'create_with (via call)' in base 'Chronicle'. Cannot convert argument 5 from PackedStringArray to Dictionary.
```

test_land_of_plant_word:
```
FAIL frozen: every class of land is one that can lie there ["jungle lies 36 degrees off"]
SCRIPT ERROR: Invalid type in function 'create_with (via call)' in base 'Chronicle'. Cannot convert argument 5 from PackedStringArray to Dictionary.
```
