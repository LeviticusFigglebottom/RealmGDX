# Result 1231_210010_worldgen-whole5-p4_gt3 (part)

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
