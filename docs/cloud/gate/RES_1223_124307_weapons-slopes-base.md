# Result 1223_124307_weapons-slopes-base (final)
- branch: claude/cloud-z-trial5 @ 5bd352fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_out_of_the_water | - | RED (exit 1) | 946 | 3.3 | 0 | 122 | 5bd352fb |

test_out_of_the_water, the failing lines:
```
  [FAIL] OW4 :: planted, 0 kg, without the jump: 4 of 10 upright banks hold him
```
