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

## Notes
- test_board_air, 90 of 94 (10 more open and known): all four reds are boards **with the cloak under them**: kite and bow standing (air 13.5 cm at the top, 7.3 without the bow), kite halting (4.1 cm in what is beneath), heater walking (4.9 cm, twice). Every board without a cloak is green, and the suite was green on 10182a88 (GT, 62 s), before this join of scabbard and cloak. test_arms_worn is green.
