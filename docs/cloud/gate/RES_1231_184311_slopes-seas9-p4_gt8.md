# Result 1231_184311_slopes-seas9-p4_gt8 (FINAL, 20:56 UTC, by GT8)
- branch: claude/prod-slopes-seas@e95654f4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_great_water_dry | **FAIL** | 1 | 1623 | 0 | 0 |

**test_great_water_dry** (rc=1, 1623 s)
```
FAIL seed 2 hot small: from every landing's end one walks on [[(701.0, 1969.0), 15.5629272460938], [(670.0, 1964.0), 15.5629272460938]]
FAIL seed 4 temperate medium: from every landing's end one walks on [[(2770.0, 3034.0), 15.61669921875], [(2739.0, 3029.0), 15.61669921875], [(3212.0, 3109.0), 16.4809875488281], [(3179.0, 3103.0), 16.4809875488281]]
FAIL seed 5 hot medium: from every landing's end one walks on [[(653.0, 2594.0), 13.9256286621094], [(631.0, 2576.0), 13.9256286621094]]
FAIL seed 6 frozen large: from every landing's end one walks on [[(1854.0, 2974.0), 11.6263122558594], [(1838.0, 2956.0), 11.6263122558594], [(-2827.0, 2191.0), 14.5123748779297], [(-2851.0, 2175.0), 14.5123748779297]]
FAIL seed 9 frozen small: from every landing's end one walks on [[(1179.0, 2239.0), 15.6018371582031], [(1148.0, 2233.0), 15.6018371582031]]
FAIL seed 12 frozen medium: from every landing's end one walks on [[(-2667.0, 3128.0), 14.1015625], [(-2667.0, 3099.0), 14.1015625], [(1000.0, 2714.0), 14.2987060546875], [(982.0, 2691.0), 14.2987060546875], [(2286.0, 2487.0), 13.4664154052734], [(2270.0, 2466.0), 13.4664154052734]]
FAIL seed 13 temperate medium: from every landing's end one walks on [[(2454.0, 2817.0), 14.3845367431641], [(2445.0, 2790.0), 14.3845367431641]]
FAIL seed 14 hot medium: from every landing's end one walks on [[(-227.0, 3219.0), 10.7917327880859], [(-236.0, 3200.0), 10.7917327880859]]
FAIL seed 15 frozen large: from every landing's end one walks on [[(-1612.0, 2940.0), 10.4363403320312], [(-1620.0, 2921.0), 10.4363403320312]]
FAIL seed 16 temperate large: from every landing's end one walks on [[(529.0, 2658.0), 13.0440063476562], [(506.0, 2644.0), 13.0440368652344], [(1416.0, 2696.0), 12.0212554931641], [(1399.0, 2679.0), 12.0212554931641]]
FAIL seed 17 hot large: from every landing's end one walks on [[(-2074.0, 2991.0), 15.261962890625], [(-2104.0, 2991.0), 15.261962890625]]
FAIL seed 18 frozen small: from every landing's end one walks on [[(1142.0, 2600.0), 14.5353088378906], [(1115.0, 2588.0), 14.5353088378906]]
FAIL seed 19 temperate small: from every landing's end one walks on [[(-807.0, 2324.0), 15.1921997070312], [(-837.0, 2324.0), 15.1921997070312], [(-2161.0, 2357.0), 17.5042724609375], [(-2914.0, 2171.0), 16.1125183105469], [(-2945.0, 2163.0), 16.1125183105469]]
FAIL-LIST seed 20 hot small: the same country without a great water: ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
FAIL seed 20 hot small: from every landing's end one walks on [[(-148.0, 2536.0), 17.7890167236328], [(-181.0, 2536.0), 17.7890167236328], [(-164.0, 2516.0), 13.339111328125]]
```

**Taken by GT8, 18:57 UTC: test_great_water_dry.** What is not named here is free.

**test_great_water_dry: one kind of row is red, "from every landing's end one walks on", in 14 of 20 seeds** (2, 4, 5, 6, 9, 12 to 20; seeds 1, 3, 7, 8, 10, 11 green). Everything else is green in all twenty: no house in the water, no fault in the plan, no landing breaks off in a step (up to 380 landings a seed). The first number of each pair is the place, the second the landing's length: 10 to 18 m, 2 to 6 landings a seed (the row prints six at most). Nearly all stand in pairs of the same length, 20 to 35 m apart, so it looks like two landings that end at the same spot. Seed 20 also has its old word "road_2 ... is in the water off a bridge" in the country without a great water (no red).

