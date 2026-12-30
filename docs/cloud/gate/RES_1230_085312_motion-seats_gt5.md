# Result 1230_085312_motion-seats_gt5 (partial, 09:12 UTC, by GT5; 7 of 8)
- taken by GT5, 2026-12-30 08:54 UTC
- branch: claude/prod-motion-seats-try @ b397343d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sit_in_inns | **red** (exit 1) | 379 | 4.9 | 0 | 0 |
| test_sit_full_house | PASS | 392 | 4.8 | 0 | 0 |
| test_take_seat_e2e | PASS | 208 | 4.8 | 0 | 1 |
| test_ui_strings | PASS | 41 | 3.1 | 0 | 0 |
| test_sit_by_key | PASS | 380 | 4.6 | 0 | 0 |
| test_n_fix_barrel_dog | PASS | 141 | 4.3 | 0 | 0 |
| test_every_script_loads | PASS | 145 | 3.1 | 0 | 0 |

Still to come: test_key_as_told

### test_sit_in_inns: failing lines
```
  [FAIL] SI2 :: Evebrook: 7 guests sit, none is sat on; the nearest to him 0.73 m -- ["Steinulf Fiskung"]
```

## Notes
- test_sit_in_inns, 3 of 4: SI2 at Evebrook. The key offers him a seat within half a metre of Steinulf Fiskung, who sits there already: he would sit in the guest's lap. The other six guests there and the three at Belabrook are safe; SI1 is green at all 12 places. It runs once more, since who sits where may differ.
- test_sit_in_inns: the lane's newer 36eebfd7 is asked (1230_090905_motion-inns), so no second run here.
