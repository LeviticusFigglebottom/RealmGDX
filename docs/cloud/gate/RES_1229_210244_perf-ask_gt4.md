# Result 1229_210244_perf-ask_gt4 (part, 22:41 UTC, 3 to come)
- branch: claude/prod-perf-r29; run on 4e7fda67; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 6 pass, 3 not green; SCRIPT ERROR 0

**test_key_as_told, 13 of 14: what the player meets is right, the planted fault of KT11 is not caught.** Asked a piece a frame he reads the same words as asked all at once at all 112 stands (53 with words, `differ []`, always five pieces). But with a piece left out (`planted_ask_short` drops k = 3, the second half of the life's candidates, living_valley.gd:3662) nothing differs either (`planted 0`), so the row proves less than it says. **Shown by a copy** (last rows; its red is the same KT11 and no verdict of its own): with piece 3 left out 0 of 112 stands differ, with piece 2 left out 2 do ("Cobb's Sundries (shut)" at table_pos 6, "Ask Ser Alden of Oakhaven to join you" at stage_pos 3).
- So the plant at k = 2 would bite, but on two stands only.
- And the second half of the life's providers (`_cand_list` from the middle on, valley_life.gd:172) is not asked for a word at any stand of this suite: a fault in that half would pass unseen. Two or three stands where one of those speaks would close the hole; then both halves can be planted.

**test_town_services_gate is cut in parts:** stopped by me at 43 minutes for the lead's core list. Seven of its twelve places were done: seeds 5 and 6 whole and the first of seed 7, 55 checks passed, one red: **Ulilmund (seed 6, settlement_hamlet_2, fenfolk village): court, "The Long Watch: no bench".** Still to come, after the core list: seeds 7 and 8, and Ulilmund on 86ae59887d.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_interact_pick | - | PASS | 3 | 0 | 0 | - | 4e7fda67 |
| test_valley_interact_pick | - | PASS | 166 | 4.3 | 0 | - | 4e7fda67 |
| test_every_script_loads | - | PASS | 211 | 3.2 | 0 | - | 4e7fda67 |
| test_key_as_told | - | RED (exit 1) | 436 | 4.7 | 0 | - | 4e7fda67 |
| test_key_as_told_country | - | PASS | 398 | 5.3 | 0 | - | 4e7fda67 |
| a copy of test_key_as_told that leaves out each life piece in turn (trial) | - | RED (exit 1) | 408 | 4.8 | 0 | - | 4e7fda67 |
| test_door_in_a_fight | - | PASS | 124 | 4.4 | 0 | - | 4e7fda67 |
| test_z_e_rule | - | PASS | 338 | 4.7 | 0 | - | 4e7fda67 |
| test_town_services_gate | - | RED (exit -15) | 2575 | 5.7 | 0 | - | 4e7fda67 |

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

test_town_services_gate, the failing lines:
```
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): court  [The Long Watch: no bench ["buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "service:watch", "leave"] -> ["buy", "sell", "act:night_watch", "act:climb_view", "act:spot_contest", "act:pinch_horn", "about:town", "service:watch", "leave"] (false), charges []]
```

To come: test_town_services_gate, seed 6 place 2 on 86ae5988, test_town_services_gate, boot 7, test_town_services_gate, boot 8
