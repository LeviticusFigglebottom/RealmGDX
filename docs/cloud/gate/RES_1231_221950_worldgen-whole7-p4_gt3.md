# Result 1231_221950_worldgen-whole7-p4_gt3 (part, 3 to come, 22:38 UTC, by GT3)
- branch: claude/prod-worldgen-five-try28-p4 @ 2e0049350; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_hamlets_whole, test_towns_whole_only_frontier_colonies_1_frontier_colonies_2_frontier_colonies_3_frontier_colonies_4, test_towns_whole_only_shattered_provinces_1_shattered_provinces_2_shattered_provinces_3_shattered_provinces_4.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Plan: `claude/cloud-gt3-plans`, docs/cloud/gate/files/plans_1231_221950_a.tar.gz (old_empire:1:5).**

**test_every_script_loads green: the rest is open.** Mine: all five lists of test_towns_whole, test_settlement_placement, test_hamlets_whole. Free: test_house_trades, test_settlement_people, test_quarter_things, test_biome_looks. Please name what you take.

**FAIL lines uncut** (a list without a line here has not ended or is green):

old_empire 1 to 4:
- `FAIL TW12 no pool by a house, quays paved to the bank: 2 faults  [old_empire:2 Pelluric: a pool within the wall, 18 m2 of it, at (-87.4, -3353.3); old_empire:4 Ashebrook: a pool within the wall, 9 m2 of it, at (-536.7, -2788.8)]`
- `test_towns_whole: FAIL (1)`

dark_age 1 to 4:
- `FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]`
- `test_towns_whole: FAIL (1)`

free_cities 1 to 4:
- `FAIL TW14 a town's ground is told as drained: 1 faults  [free_cities:4 Ashebrook: a pool of the wet land may be painted at (422.7, -500.0)]`
- `test_towns_whole: FAIL (1)`

test_settlement_placement: green.

3 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 121 | 3.0 | 1 |
| test_settlement_placement | PASS | 296 | 3.3 | 2 |
| test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4 | **red** | 388 | 3.4 | 2 |
| test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4 | **red** | 406 | 3.4 | 2 |
| test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4 | **red** | 372 | 3.3 | 2 |
| zz_plan_dump.old_empire_1_5 | PASS | 101 | 3.2 | 2 |

test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4:
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]
test_towns_whole: FAIL (1)
```

test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4:
```
FAIL TW14 a town's ground is told as drained: 1 faults  [free_cities:4 Ashebrook: a pool of the wet land may be painted at (422.7, -500.0)]
test_towns_whole: FAIL (1)
```

test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4:
```
FAIL TW12 no pool by a house, quays paved to the bank: 2 faults  [old_empire:2 Pelluric: a pool within the wall, 18 m2 of it, at (-87.4, -3353.3); old_empire:4 Ashebrook: a pool within the wall, 9 m2 of it, at (-536.7, -2788.8)]
test_towns_whole: FAIL (1)
```
