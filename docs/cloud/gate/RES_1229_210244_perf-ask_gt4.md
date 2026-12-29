# Result 1229_210244_perf-ask_gt4 (part, 21:25 UTC, 4 to come)
- branch: claude/prod-perf-r29; run on 4e7fda67; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_interact_pick | - | PASS | 3 | 0 | 0 | - | 4e7fda67 |
| test_valley_interact_pick | - | PASS | 166 | 4.3 | 0 | - | 4e7fda67 |
| test_every_script_loads | - | PASS | 211 | 3.2 | 0 | - | 4e7fda67 |
| test_key_as_told | - | RED (exit 1) | 436 | 4.7 | 0 | - | 4e7fda67 |

test_key_as_told, the failing lines:
```
  [FAIL] [KT11] asked a piece a frame he reads what he reads asked all at once, and a piece left out is seen  [112 stands, 53 with words, pieces { 5: 112 }, differ []; planted 0]
```

To come: test_key_as_told_country, test_z_e_rule, test_door_in_a_fight, test_town_services_gate
