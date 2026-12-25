# Result 1225_030042_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 8822956c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT10, 03:04 UTC: test_every_script_loads, test_we_horse_unit, test_we_horse_keys, test_we_water_e2e.** What is not named here is free.

**test_we_horse_keys, 26 of 30:**
- HOLLOW (two rows): old, the tree's own; red without the country as well (GT3, GT7 in 1224_233500_switch-first-a).
- **RIDE: the move keys take her 16.0 m of the 22 out from the rail, then she stands before a wall** at (22.0, -11.1), wanted (16.9, -8.2), refused "wall" 3190 times, free all round her. Without the country this row was green on d7bfed25, and this branch has no switch in it, so it may be the new riding. It runs on 6ce63bb1, the parent without the ride (row "parent").
- PLANTED: four frames after the horses' provider is put back Crumb has no words yet; the very next key opens her card, so she has them a moment later.

**The parent 6ce63bb1 has 28 of 30: only the two old HOLLOW rows are red.** RIDE is green there and PLANTED too. So both of these are the ride's own: on 8822956c the move keys no longer bring her out to the open ground from the rail, she ends at a wall after 16 m (the test's rider keeps the keys towards the goal; she takes another line, wider or faster, than before).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 8822956c | pass | 163 | 2.6 | 0 |
| test_we_horse_unit | 8822956c | pass | 38 | 2.6 | 0 |
| test_we_horse_keys | 8822956c | **FAIL** rc=4 | 482 | 4.2 | 0 |
| test_we_water_e2e | 8822956c | pass | 326 | 4.2 | 0 |
| test_we_horse_keys (parent) | 6ce63bb1 | **FAIL** rc=2 | 424 | 4.0 | 0 |

**test_we_horse_keys** @ 8822956c (rc=4, 482 s)
```
  [FAIL] PLANTED :: and has them again when it is back
  [FAIL] RIDE :: the move keys take her out from the rail -- 16.0 m from home
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
SUMMARY 26/30
```

**test_we_horse_keys (parent)** @ 6ce63bb1 (rc=2, 424 s)
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
SUMMARY 28/30
```
