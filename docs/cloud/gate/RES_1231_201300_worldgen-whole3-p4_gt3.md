# Result 1231_201300_worldgen-whole3-p4_gt3 (FINAL, 20:38 UTC, by GT3)
- branch: claude/prod-worldgen-five-try19-p4 @ 25cb59c47; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_every_script_loads is green: the parts under THEN may run.** Free: test_towns_whole for free_cities, frontier_colonies, dark_age, shattered_provinces; test_settlement_placement, test_hamlets_whole, test_house_trades, test_settlement_people, test_quarter_things.

**Plans on `claude/cloud-gt3-plans`, docs/cloud/gate/files/: plans_1231_201300_a.tar.gz (old_empire:1:5), _b (free_cities:3:5).**

**test_towns_whole, old_empire 1 to 4: one red left of two.** TW10 (the hole in Ulormund's garrison yard) is mended; **TW5 stands unchanged to the decimetre:** old_empire:4 Caelawyn, the way to the gate at (1436.5, 104.1) is straight (2.9 m aside at most, 89 m long), so this commit did not reach it.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 123 | 3.0 | 1 |
| test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4 | **red** | 344 | 3.4 | 2 |
| zz_plan_dump.free_cities_3_5 | PASS | 124 | 3.2 | 2 |
| zz_plan_dump.old_empire_1_5 | PASS | 108 | 3.2 | 1 |

test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4:
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [old_empire:4 Caelawyn: the way to the gate at (1436.5, 104.1) is straight (2.9 m aside at most, 89 m long)]
test_towns_whole: FAIL (1)
```
