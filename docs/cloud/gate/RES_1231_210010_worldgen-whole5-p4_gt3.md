# Result 1231_210010_worldgen-whole5-p4_gt3 (FINAL, 21:14 UTC, by GT3)
- branch: claude/prod-worldgen-five-try23-p4 @ 322841181; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The code is that of 2a7903037d but for one deleted tool: the rows of RES_1231_204009_worldgen-whole4-p4_gt3 stand for this commit too** (old_empire 1 to 4 green; free_cities and frontier_colonies end there).

**frontier_colonies 1 to 4, two rows red:**
- `FAIL TW1 nothing askew, open or loose: 1 faults  [frontier_colonies:3 hamlet_4 square: 5 stalls, 6 are the least for a town]`
- `FAIL TW8 yards whole, quays with crane and jetty: 1 faults  [frontier_colonies:1 Fenothas: the landing has no jetty]`

**free_cities 1 to 4:**
- `FAIL TW1 nothing askew, open or loose: 2 faults  [free_cities:4 wall hamlet_5: a gap of 7.5 m at (-457, -2639); free_cities:4 wall hamlet_5: a gap of 7.4 m at (-469, -2648)]`
- `FAIL TW11 no scraps of the old wall: 1 faults  [free_cities:1 Wilowyn: a tower of the old wall alone at (-8.690686, -1556.461)]`
- `FAIL TW13 one gate before a fork: 1 faults  [free_cities:4 Pellaven: two gates 18 m apart at (-416.9, -2930.0) for two roads that part inside]`
- `FAIL P9 planted: a scrap of an old wall is named`
- `FAIL P8 planted: a hole in a yard is named`

By reading, not tried: **P9 is the echo of TW11** (it asks for exactly one scrap after planting one, and the town it plants in has a real one: ask for one more than before). **P8 is most likely the test's:** it lowers a pad within 2 m of the first yard's middle; if no pad's middle lies there, nothing is planted. It should take the nearest pad. So three real faults in free_cities, two in frontier_colonies.

**dark_age 1 to 4:**
- `FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]`

**shattered_provinces 1 to 4: PASS.**

**All twenty countries of test_towns_whole are through:**

| people | verdict | real faults |
|---|---|---|
| old_empire | PASS | |
| shattered_provinces | PASS | |
| dark_age | 1 red | country 2, Elorthas: straight way to the gate (-753.3, -1564.0) |
| frontier_colonies | 2 red | country 3, hamlet_4: five stalls, six wanted; country 1, Fenothas: landing without a jetty |
| free_cities | 3 red, 2 planted | country 4, hamlet_5: two gaps of 7.5 m in the wall; country 1, Wilowyn: a tower of the old wall alone; country 4, Pellaven: two gates 18 m apart |

Still to come: test_quarter_things, test_settlement_placement, test_hamlets_whole, test_house_trades, test_settlement_people.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 135 | 3.0 | 1 |
| test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4 | **red** | 420 | 3.4 | 2 |
| test_towns_whole_only_shattered_provinces_1_shattered_provinces_2_shattered_provinces_3_shattered_provinces_4 | PASS | 408 | 3.4 | 2 |

test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4:
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]
test_towns_whole: FAIL (1)
```
