# Result 0101_070930_interface-pa1-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ 65c32f75; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 07:10 UTC: test_every_script_loads, test_stall_window, test_trade_window, test_map_stall, test_life_wanted, test_valley_matters, test_w_haggle_live.** What is not named here is free.
test_stall_window was red once; it goes on with the newer 30aaab5835 (0101_073156_interface-pb1-p4).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 65c32f75 | pass | 124 | 3.3 | 0 |
| test_stall_window | 65c32f75 | **FAIL** rc=3 | 116 | 4.5 | 0 |
| test_trade_window | 65c32f75 | pass | 48 | 3.4 | 0 |
| test_map_stall | 65c32f75 | pass | 194 | 5.0 | 0 |
| test_life_wanted | 65c32f75 | pass | 217 | 5.0 | 0 |
| test_valley_matters | 65c32f75 | pass | 176 | 5.0 | 0 |
| test_w_haggle_live | 65c32f75 | **FAIL** rc=1 | 287 | 5.1 | 0 |
| test_w_haggle_live (once more) | 65c32f75 | **FAIL** rc=1 | 317 | 5.0 | 0 |

**test_stall_window** @ 65c32f75 (rc=3, 116 s)
```
  FAIL: SW11 the last line, framed, stands whole in the list: [P: (82.0, 277.0), S: (362.0, 82.0)] in [P: (82.0, 146.0), S: (372.0, 209.0)]
  FAIL: SW14 what an old journey sold here lies at the first stall he comes to
  FAIL: SW14 what he sells to one, the next keeper knows nothing of
```

**test_w_haggle_live** @ 65c32f75 (rc=1, 287 s)
```
  [FAIL] [HG2] a price is struck, and the card and the purse go by it  -- tools_weapons at 1.00 of the board, paid 0 of 123; ["\"Honest weights, honest prices. You\'ll not find better.\"\nVela asks 123 coppers for tools & weapons.\nOne more word is all you will get.", ""]
  [FAIL] [HG4] after F5 and F9 it still holds  -- 0.90 
  [FAIL] [HG3] the next stall keeps the market's price, and nobody bargains twice a day  -- 1.00; ''
  [FAIL] [HG5] insults end it: a dearer day, and he thinks less of him  -- 1.00, opinion 0 -> -30
```

**test_w_haggle_live (once more)** @ 65c32f75 (rc=1, 317 s)
```
  [FAIL] [HG2] a price is struck, and the card and the purse go by it  -- tools_weapons at 1.00 of the board, paid 0 of 123; ["\"Honest weights, honest prices. You\'ll not find better.\"\nVela asks 123 coppers for tools & weapons.\nOne more word is all you will get.", ""]
  [FAIL] [HG4] after F5 and F9 it still holds  -- 0.90 
  [FAIL] [HG3] the next stall keeps the market's price, and nobody bargains twice a day  -- 1.00; ''
  [FAIL] [HG5] insults end it: a dearer day, and he thinks less of him  -- 1.00, opinion 0 -> -30
```
