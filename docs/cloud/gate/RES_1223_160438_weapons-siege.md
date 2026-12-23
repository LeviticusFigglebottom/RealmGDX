# Result 1223_160438_weapons-siege (final)
- branch: claude/pc-one-batch5 @ 052cf36a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 0 red; SCRIPT ERROR 0

**Final on 052cf36a: all five suites green.**

`test_fight_prompts` does not exist on 052cf36a (valley_key_gate.gd names it in a comment, as the user of its planted switch): nothing run under that name. The rows of the fight rule are in test_bout_and_guard (BT4) and test_door_in_a_fight.

**test_siege_town is green on 052cf36a: the lines' card opens in the siege** (red on 6db56d50 by the fight rule, 1223_144347_weapons-batch5a). test_bout_and_guard is green as well, so the rule itself stands.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 126 | 2.3 | 0 | - | 052cf36a |
| test_bout_and_guard | - | PASS | 154 | 3.3 | 0 | 122 | 052cf36a |
| test_siege_town | - | PASS | 255 | 3.5 | 0 | 122 | 052cf36a |
| test_z_first_hour | - | PASS | 206 | 3.3 | 0 | 122 | 052cf36a |
| test_siege_host | - | PASS | 315 | 3.7 | 0 | 122 | 052cf36a |
