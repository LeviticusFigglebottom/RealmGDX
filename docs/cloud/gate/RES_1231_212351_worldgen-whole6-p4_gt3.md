# Result 1231_212351_worldgen-whole6-p4_gt3 (part, 4 to come, 22:19 UTC, by GT3)
- branch: claude/prod-worldgen-five-try25-p4 @ 93eada620; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_hamlets_whole, test_house_trades, test_settlement_people, test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Taken whole by GT3**, as small jobs beside the lead's first list; whoever has an empty box may take any list of test_towns_whole, please name it.

**Plan: `claude/cloud-gt3-plans`, docs/cloud/gate/files/plans_1231_212351_a.tar.gz (old_empire:1:5).**

**test_every_script_loads green.**

**frontier_colonies 1 to 4: both reds of whole5 are cured (the stalls, the jetty). One new row:** `FAIL TW1 nothing askew, open or loose: 1 faults  [frontier_colonies:1 prop hamlet_4: flower_tubs at (216.9, -1528.4) stands loose, 50.6 m from settlement_hamlet_4_b59]`

**free_cities 1 to 4:**
- `FAIL TW1 nothing askew, open or loose: 2 faults  [free_cities:4 wall hamlet_5: two pieces overlap at (-492, -2946); free_cities:4 wall hamlet_5: two pieces overlap at (-492, -2950)]`
- `FAIL TW3 the wall ends at the water in a tower: 4 faults  [free_cities:4 Pellaven: the wall ends at the water without a tower at (-489.8, -2935.6); free_cities:4 Pellaven: the wall ends at the water without a tower at (-491.0, -2942.6); free_cities:4 Pellaven: the wall ends at the water without a tower at (-488.6, -2943.1); free_cities:4 Pellaven: the wall ends at the water without a tower at (-486.6, -2936.3)]`

All of whole5's faults there are cured (the gaps, Wilowyn's lone tower, Pellaven's two gates), P8 and P9 with them. **What is left is one place:** Pellaven (free_cities:4, hamlet_5) within ten metres round (-489, -2942), where the wall meets the water: pieces overlap (TW1) and its ends have no tower (TW3).

**dark_age 1 to 4:**
- `FAIL TW1 nothing askew, open or loose: 1 faults  [dark_age:1 gate hamlet_5: 9 degrees off its road]`
- `FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]`
- `FAIL TW11 no scraps of the old wall: 1 faults  [dark_age:1 Wilowyn: a tower of the old wall alone at (-565.2465, -2940.514)]`

Elorthas stands as in whole5; the other two are new, both in country 1, Wilowyn (hamlet_5).

**shattered_provinces 1 to 4:**
- `FAIL TW1 nothing askew, open or loose: 2 faults  [shattered_provinces:4 prop hamlet_4: drying_rack at (-274.1, 1716.0) stands loose, 149.7 m from settlement_hamlet_4_b57; shattered_provinces:4 prop hamlet_4: woodpile at (-280.4, 1718.9) stands loose, 154.9 m from settlement_hamlet_4_b57]`
- `FAIL TW12 no pool by a house, quays paved to the bank: 1 faults  [shattered_provinces:4 Ashebrook: a pool within the wall, 18 m2 of it, at (-343.6, -2656.0)]`

4 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 137 | 3.0 | 2 |
| test_quarter_things | PASS | 79 | 3.1 | 2 |
| test_settlement_placement | PASS | 284 | 3.3 | 2 |
| test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4 | **red** | 411 | 3.4 | 2 |
| test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4 | **red** | 390 | 3.3 | 2 |
| test_towns_whole_only_frontier_colonies_1_frontier_colonies_2_frontier_colonies_3_frontier_colonies_4 | **red** | 368 | 3.3 | 2 |
| test_towns_whole_only_shattered_provinces_1_shattered_provinces_2_shattered_provinces_3_shattered_provinces_4 | **red** | 379 | 3.4 | 2 |
| zz_plan_dump.old_empire_1_5 | PASS | 112 | 3.2 | 2 |

test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4:
```
FAIL TW1 nothing askew, open or loose: 1 faults  [dark_age:1 gate hamlet_5: 9 degrees off its road]
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]
FAIL TW11 no scraps of the old wall: 1 faults  [dark_age:1 Wilowyn: a tower of the old wall alone at (-565.2465, -2940.514)]
test_towns_whole: FAIL (3)
```

test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4:
```
FAIL TW1 nothing askew, open or loose: 2 faults  [free_cities:4 wall hamlet_5: two pieces overlap at (-492, -2946); free_cities:4 wall hamlet_5: two pieces overlap at (-492, -2950)]
FAIL TW3 the wall ends at the water in a tower: 4 faults  [free_cities:4 Pellaven: the wall ends at the water without a tower at (-489.8, -2935.6); free_cities:4 Pellaven: the wall ends at the water without a tower at (-491.0, -2942.6); free_cities:4 Pellaven: the wall ends at the water without a tower at (-488.6, -2943.1); free_cities:4 Pellaven: the wall ends at the water without a tower at (-48
test_towns_whole: FAIL (2)
```

test_towns_whole_only_frontier_colonies_1_frontier_colonies_2_frontier_colonies_3_frontier_colonies_4:
```
FAIL TW1 nothing askew, open or loose: 1 faults  [frontier_colonies:1 prop hamlet_4: flower_tubs at (216.9, -1528.4) stands loose, 50.6 m from settlement_hamlet_4_b59]
test_towns_whole: FAIL (1)
```

test_towns_whole_only_shattered_provinces_1_shattered_provinces_2_shattered_provinces_3_shattered_provinces_4:
```
FAIL TW1 nothing askew, open or loose: 2 faults  [shattered_provinces:4 prop hamlet_4: drying_rack at (-274.1, 1716.0) stands loose, 149.7 m from settlement_hamlet_4_b57; shattered_provinces:4 prop hamlet_4: woodpile at (-280.4, 1718.9) stands loose, 154.9 m from settlement_hamlet_4_b57]
FAIL TW12 no pool by a house, quays paved to the bank: 1 faults  [shattered_provinces:4 Ashebrook: a pool within the wall, 18 m2 of it, at (-343.6, -2656.0)]
test_towns_whole: FAIL (2)
```
