# Result 0101_001328_people-menu10-p4_gt4 (part, 00:38 UTC, 1 to come)
- branch: claude/prod-people-p4-menu2; run on a2af0c5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1

**test_every_script_loads on a2af0c5b: one script of 3877 does not load:** tests/pr/test_fallen_ruler_told.gd:180, a second `var talk` in the same scope. The branch has gone on since (85bc8f0f80).

test_n_known_e2e: superseded by 0101_003525_people-menu13-p4, see there (b45dc289).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | RED (exit 1) | 188 | 3.2 | 1 | - | a2af0c5b |

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: There is already a variable named "talk" declared in this scope.
FAIL ES0 3877 scripts load  [res://tests/pr/test_fallen_ruler_told.gd]
```

To come: test_sk_house_burns
