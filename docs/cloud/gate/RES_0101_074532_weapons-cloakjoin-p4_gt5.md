# Result 0101_074532_weapons-cloakjoin-p4_gt5 (partial, 07:51 UTC, by GT5; 2 of 4)
- taken by GT5, 2027-01-01 07:47 UTC
- branch: claude/prod-weapons-cloakjoin @ fcc1e6a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 57 | 3.5 | 0 | 0 |
| test_board_air | **red** (exit 4) | 115 | 3.4 | 0 | 0 |

Still to come: probe_board_air, test_cloak_under_board

### test_board_air: failing lines
```
  [FAIL] BA2 :: kite_shield +cloak, halt: 4.1 cm of it in what is beneath
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 13.5 cm at the top, 4.9 in the middle, 14.3 at the foot; with no bow 7.3, 4.2, 15.0
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
```
