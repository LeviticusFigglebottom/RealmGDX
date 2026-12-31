# Result 1231_225457_worldgen-whole8-p4_gt3 (part, 3 to come, 23:40 UTC, by GT3)
- branch: claude/prod-worldgen-five-try30-p4 @ 5d93e0e7e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_hamlets_whole, test_towns_whole_only_frontier_colonies_1_frontier_colonies_2_frontier_colonies_3_frontier_colonies_4, test_towns_whole_only_shattered_provinces_1_shattered_provinces_2_shattered_provinces_3_shattered_provinces_4.** Whoever takes one of these: name it in your RES file, and it leaves this list.


**test_every_script_loads green.** Mine: all five lists of test_towns_whole, test_settlement_placement, test_hamlets_whole. Free: test_house_trades, test_settlement_people, test_quarter_things, test_biome_looks. Please name what you take.
**Plan: `claude/cloud-gt3-plans`, docs/cloud/gate/files/plans_1231_225457_a.tar.gz (old_empire:1:5).**

**FAIL lines uncut** (a list without a line here has not ended):

old_empire 1 to 4:
- `test_towns_whole: PASS`

dark_age 1 to 4:
- `FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]`
- `test_towns_whole: FAIL (1)`

free_cities 1 to 4:
- `test_towns_whole: PASS`


5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 123 | 3.0 | 2 |
| test_settlement_placement | PASS | 278 | 3.3 | 2 |
| test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4 | **red** | 382 | 3.4 | 2 |
| test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4 | PASS | 434 | 3.4 | 2 |
| test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4 | PASS | 372 | 3.4 | 2 |
| zz_plan_dump.old_empire_1_5 | PASS | 104 | 3.2 | 2 |

test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4:
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]
test_towns_whole: FAIL (1)
```
