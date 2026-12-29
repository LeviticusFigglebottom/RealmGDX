# Result 1229_210244_perf-ask_gt4 (part, 21:33 UTC, 3 to come)
- branch: claude/prod-perf-r29; run on 4e7fda67; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 4 pass, 2 not green; SCRIPT ERROR 0

**test_key_as_told, 13 of 14: what the player meets is right, the planted fault of KT11 is not caught.** Asked a piece a frame he reads the same words as asked all at once at all 112 stands (53 with words, `differ []`, always five pieces). But with a piece left out (`planted_ask_short` drops k = 3, the second half of the life's candidates, living_valley.gd:3662) nothing differs either (`planted 0`), so the row proves less than it says. A guess: at none of the 112 stands does the word come from that half. A copy that leaves out each half in turn runs to show it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_interact_pick | - | PASS | 3 | 0 | 0 | - | 4e7fda67 |
| test_valley_interact_pick | - | PASS | 166 | 4.3 | 0 | - | 4e7fda67 |
| test_every_script_loads | - | PASS | 211 | 3.2 | 0 | - | 4e7fda67 |
| test_key_as_told | - | RED (exit 1) | 436 | 4.7 | 0 | - | 4e7fda67 |
| test_key_as_told_country | - | PASS | 398 | 5.3 | 0 | - | 4e7fda67 |
| a copy of test_key_as_told that leaves out each life piece in turn (trial) | - | RED (exit 1) | 408 | 4.8 | 0 | - | 4e7fda67 |

test_key_as_told, the failing lines:
```
  [FAIL] [KT11] asked a piece a frame he reads what he reads asked all at once, and a piece left out is seen  [112 stands, 53 with words, pieces { 5: 112 }, differ []; planted 0]
```

a copy of test_key_as_told that leaves out each life piece in turn (trial), the failing lines:
```
  [FAIL] [KT11] asked a piece a frame he reads what he reads asked all at once, and a piece left out is seen  [112 stands, 53 with words, pieces { 5: 112 }, differ []; planted 0]
```

a copy of test_key_as_told that leaves out each life piece in turn (trial), the lines asked for:
```
GT4 piece 2 left out: 2 of 112 stands differ  ["table_pos 6: \'\' for \'[@interact] Cobb\'s Sundries (shut)\'", "stage_pos 3: \'\' for \'[@interact] Ask Ser Alden of Oakhaven to join you\'"]
GT4 piece 3 left out: 0 of 112 stands differ  []
  [FAIL] [KT11] asked a piece a frame he reads what he reads asked all at once, and a piece left out is seen  [112 stands, 53 with words, pieces { 5: 112 }, differ []; planted 0]
```

To come: test_z_e_rule, test_door_in_a_fight, test_town_services_gate
