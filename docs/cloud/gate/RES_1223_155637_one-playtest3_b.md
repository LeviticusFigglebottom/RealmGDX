# Result 1223_155637_one-playtest3_b (part, 224 to come, 16:09 UTC, by GT3)
- branch: claude/pc-playtest3 @ b39e1a4d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_fix_companions is 11 of 11 on b39e1a4d:** 060583e7 ("Whoever he stops before answers him") mends what was red on 81679b04. The shield's mend e701ce6a is in as well.

**test_n_audit2_e2e 10 of 11: BARREL_E, a row about the test's own plant** ("the old rule eats the press"): at the barrel the key has "[@interact] Speak with Emeric of Pellenford" and no words of the barrel. A second run follows, and one on 81679b04, before 060583e7 ("Whoever he stops before answers him"), to see whether that commit gives the passer-by the key.

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_fix_companions, test_n_audit2_e2e, test_n_battle_rest_e2e, test_n_month_e2e, test_n_orders_e2e, test_n_wading_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_bosses_unit | PASS | 29 | 2.2 | 3 |
| test_fix_companions | PASS | 201 | 3.1 | 3 |
| test_n_audit2_e2e | **red** | 141 | 3.1 | 3 |
| test_n_away_markets | PASS | 28 | 2.1 | 3 |
| test_n_battle_rest_e2e | PASS | 76 | 3.0 | 3 |
| test_n_month_e2e | PASS | 182 | 3.1 | 2 |
| test_n_orders_e2e | PASS | 135 | 3.4 | 2 |
| test_n_wading_e2e | PASS | 78 | 3.1 | 3 |

test_n_audit2_e2e:
```
  [FAIL] BARREL_E :: planted: the old rule eats the press -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [PASS] ERRORS :: 0 SCRIPT ERROR -- []
```
