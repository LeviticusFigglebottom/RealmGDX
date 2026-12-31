# Result 1231_190846_worldgen-plans-p4_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-five-try14-p4 @ 6ab138cb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

taken by GT6: all three (the plan dump, zz_dbg7, zz_dbg6), 19:09 UTC. The plans come on **claude/cloud-gt6-plans**, since GT6 may not push to GT3s branch.

**The first plans are there: branch `claude/cloud-gt6-plans` fc0ac2e66a, `docs/cloud/gate/files/plans_1231_190846.tar.gz`** (old_empire:1:5: Fenothas and Rosiador). **The other two journeys (free_cities:3:5, old_empire:3:5): plans_1231_190846b.tar.gz on the same branch, d51d114cf2.**

**zz_dbg7 ends on its own error, not at its end:** `SCRIPT ERROR: Invalid access to property or key 'town_quarters'` at zz_dbg7.gd:46, about two minutes in. It has no `quit` on that way and stood still, so I stopped it (that is the red below). What it printed until then stands whole below; nothing after line 46 was reached.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| zz_plan_dump.gd -- old_empire:1:5 | 6ab138cb | pass | 137 | 3.4 | 0 |
| zz_dbg7.gd | 6ab138cb | **FAIL** rc=-15 | 1109 | 3.4 | 1 |
| zz_dbg6.gd | 6ab138cb | pass | 116 | 3.4 | 0 |
| zz_plan_dump.gd -- free_cities:3:5 old_empire:3:5 | 6ab138cb | pass | 237 | 3.4 | 0 |

zz_plan_dump.gd -- old_empire:1:5 @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 3490, "street": 448, "outline": 208, "door": 14, "wet": 26, "row": 107, "wall_wet": 3 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 112 houses, 9 quarters, ruled by realm, river 102 m, water 999 m, walls 93, wealth 3
  misses { "taken": 2562, "street": 235, "door": 19, "outline": 153, "row": 80 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 61 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 88538 ms
```

**zz_dbg7.gd** @ 6ab138cb (rc=-15, 1109 s)
```
SCRIPT ERROR: Invalid access to property or key 'town_quarters' on a base object of type 'Dictionary'.
```

zz_dbg7.gd @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
P [1, 0] imperial ["wall hamlet_2: a road runs into it at (-324, 64)"]
  C market_stall row (-454.25, 103.875) (-1.0, 0.0)
  C market_stall row (-454.25, 108.25) (-1.0, 0.0)
  C market_stall row (-454.25, 112.5) (-1.0, 0.0)
  C market_stall row (-450.875, 103.875) (1.0, 0.0)
  C market_stall row (-450.875, 108.25) (1.0, 0.0)
  C market_stall row (-450.875, 112.5) (1.0, 0.0)
  C market_cross heart (-463.0, 113.0) (-1.0, 0.0)
  C roadside_well way (-467.25, 84.75) (0.0, -1.0)
  C water_trough partner (-462.875, 84.75) (0.0, -1.0)
  C bench wall:settlement_hamlet_2_b14 (-445.5, 101.375) (-1.0, 0.0)
  C bench wall:settlement_hamlet_2_b15 (-472.75, 122.375) (0.0, -1.0)
  C bench partner (-463.0, 116.875) (0.0, 1.0)
  C bench partner (-463.0, 109.125) (0.0, -1.0)
  C bench partner (-466.875, 113.0) (-1.0, 0.0)
  C notice_board wall:settlement_hamlet_2_b6 (-445.5, 113.875) (-1.0, 0.0)
  C crates partner (-454.25, 116.25) (-1.0, 0.0)
  C lamp_imperial way (-449.375, 87.5) (0.557036, 0.830488)
  C lamp_imperial way (-447.0, 123.375) (0.0, -1.0)
  C market_fountain quarter (-412.75, 92.875) (0.0, -1.0)
  C bench partner (-408.75, 92.875) (0.0, -1.0)
  C lamp_post partner (-416.0, 92.875) (0.0, -1.0)
  C water_trough quarter (-494.625, 161.125) (1.0, 0.0)
  C hitching_rail partner (-494.625, 156.125) (1.0, 0.0)
  C market_fountain quarter (-497.75, 30.375) (1.0, 0.0)
  C woodpile quarter (-392.625, 39.875) (0.251957, 0.967739)
  C barrels partner (-388.5, 38.875) (0.251957, 0.967739)
  C crates partner (-396.5, 40.875) (0.251957, 0.967739)
  C training_yard quarter (-392.875, 174.0) (-1.0, 0.0)
  C roadside_well partner (-392.875, 176.875) (-1.0, 0.0)
  C crates quarter (-430.125, 144.75) (-1.0, 0.0)
  C handcart partner (-430.125, 148.75) (-1.0, 0.0)
  C roadside_well quarter (-461.25, 60.125) (-1.0, 0.0)
  C bout_ring quarter (-573.875, 141.5) (0.717279, 0.696786)
  C notice_board partner (-569.75, 137.25) (0.717279, 0.696786)
  C bench partner (-577.75, 145.5) (0.717279, 0.696786)
  C market_fountain quarter (-524.0, 171.875) (-0.698842, -0.715276)
  C roadside_well quarter (-367.75, 92.5) (0.0, -1.0)
  C market_fountain quarter (-465.625, 148.125) (-1.0, 0.0)
  W wall_ashlar run false (-322.193, 84.02007) (0.977675, 0.210121) 1.02796697616577
  W wall_ashlar run false (-323.921, 92.06022) (0.977675, 0.210121) 1.02796697616577
  W wall_ashlar run false (-333.3, 38.74112) (0.52094, -0.853593) 0.98563016255697
  W wall_ashlar run false (-326.5694, 42.84875) (0.52094, -0.853593) 0.98563016255697
  W wall_ashlar run false (-323.332, 48.90052) (0.999489, 0.031975) 0.99999964237213
  W gate_ashlar gate true (-323.5782, 56.59658) (0.999489, 0.031976) 1.0
  W wall_ashlar run false (-323.8244, 64.29264) (0.999489, 0.031975) 0.99999964237213
  W wall_ashlar run false (-322.6406, 74.14529) (0.975811, -0.218616) 1.49995815753937
  W tower_square corner false (-321.329, 80.0) (0.999991, -0.004349) 1.0
  W tower_square corner false (-323.2041, 44.90257) (0.879763, -0.475412) 1.0
  W tower_square corner false (-323.9523, 68.2906) (0.995566, -0.094069) 1.0
  S { "points": [(-480.0, 80.0), (-412.5649, 80.0), (-330.1442, 80.0), (-319.5802, 56.72448)], "half_width": 2.8, "real": false, "ring": false, "level": 0 }
  S { "points": [(-460.0625, 99.625), (-458.3746, 98.55218), (-456.6867, 97.47935), (-454.9988, 96.40652), (-453.3109, 95.3337), (-451.6399, 94.23486), (-449.9789, 93.12079), (-448.318, 92.00672), (-446.657, 90.89265), (-444.996, 89.77858), (-443.3351, 88.66451), (-441.6696, 87.55718), (-439.9988, 86.45779), (-438.3281, 85.3584), (-436.6574, 84.25901), (-434.9867, 83.15961), (-433.3159, 82.06023), (-431.6452, 80.96083), (-429.9663, 79.87427), (-428.2616, 78.82837), (-426.5569, 77.78247), (-424.8521, 76.73657), (-423.1474, 75.69068), (-421.4427, 74.64478), (-419.7379, 73.59888), (-418.0332, 72.55299), (-416.2957, 71.56368), (-414.5406, 70.60478), (-412.7854, 69.64588), (-411.0303, 68.68697), (-409.2751, 67.72807), (-407.52, 66.76917), (-405.7649, 65.81026), (-403.9815, 64.90923), (-402.1458, 64.11541), (-400.3101, 63.32158), (-398.4744, 62.52776), (-396.6386, 61.73394), (-394.8029, 60.94012), (-392.962, 60.16134), (-391.0266, 59.65743), (-389.0911, 59.15352), (-387.1556, 58.64961), (-385.2201, 58.1457), (-383.2846, 57.64178), (-381.3211, 57.28126), (-379.3384, 57.0185), (-377.3558, 56.75574), (-375.3731, 56.49297), (-373.3904, 56.23021), (-371.402, 56.03605), (-369.4034, 55.96293), (-367.4047, 55.8898), (-365.406, 55.81668), (-363.4073, 55.74356), (-361.4084, 55.69625), (-359.4088, 55.73374), (-357.4092, 55.77123), (-355.4095, 55.80873), (-353.4099, 55.84622), (-351.4105, 55.89253), (-349.4119, 55.96795), (-347.4133, 56.04337), (-345.4147, 56.11878), (-343.4162, 56.1942), (-341.4173, 56.25988), (-339.4177, 56.29784), (-337.418, 56.33581), (-335.4184, 56.37378), (-333.4187, 56.41175), (-331.4191, 56.44956), (-329.4195, 56.48706), (-327.4198, 56.52455), (-325.4202, 56.56204)], "half_width": 3.5, "real": true, "ring": false, "level": 0 }
  R road_47 [(-382.5, 57.4375), (-372.125, 56.0625), (-361.875, 55.6875), (-351.875, 55.875), (-341.9375, 56.25), (-332.0625, 56.4375), (-322.0625, 56.625), (-311.6875, 57.1875), (-301.4375, 57.9375), (-291.75, 58.6875), (-283.0625, 59.25), (-275.75, 59.4375), (-269.875, 59.1875), (-265.125, 58.625)]
P [2, 1] fenfolk ["hamlet_2 square: the stalls stand in no row", "hamlet_2 square: the stalls stand in no row"]
  C market_stall row (-482.875, 451.125) (-0.94515, -0.326636)
  C market_stall row (-480.75, 447.375) (-0.94515, -0.326636)
  C market_stall row (-478.625, 443.5) (-0.94515, -0.326636)
  C market_stall row (-479.75, 452.25) (0.94515, 0.326636)
  C market_stall row (-477.625, 448.375) (0.94515, 0.326636)
  C market_stall row (-475.5, 444.625) (0.94515, 0.326636)
  C tree_ring heart (-487.0, 445.5) (-0.94515, -0.326636)
  C village_well way (-505.25, 438.875) (0.927586, -0.373611)
  C water_trough partner (-506.875, 434.75) (0.927586, -0.373611)
  C bench partner (-489.125, 444.75) (-0.94515, -0.326636)
  C bench partner (-485.75, 443.375) (0.491816, -0.870699)
  C bench partner (-488.25, 447.625) (-0.491816, 0.870699)
  C notice_board wall:settlement_hamlet_2_b0 (-469.75, 446.0) (-0.870697, -0.49182)
  C lamp_fen way (-466.375, 433.375) (0.101477, 0.994838)
  C market_fountain quarter (-535.0, 364.0) (0.994975, -0.100123)
  C bench partner (-535.375, 360.125) (0.994975, -0.100123)
  C lamp_post partner (-534.625, 367.125) (0.994975, -0.100123)
  C water_trough quarter (-516.5, 444.25) (0.995851, -0.090996)
  C hitching_rail partner (-517.0, 439.25) (0.995851, -0.090996)
  C slag_heap quarter (-481.5, 382.0) (-0.982638, 0.185533)
  C village_well quarter (-548.75, 406.125) (0.964764, -0.263117)
  C roadside_campfire quarter (-487.875, 421.75) (0.101477, 0.994838)
  C bench partner (-484.375, 421.375) (0.101477, 0.994838)
  C flower_tubs quarter (-443.125, 408.5) (-0.045706, 0.998955)
  C bench partner (-439.375, 408.625) (-0.045706, 0.998955)
  C garden quarter (-557.0, 363.875) (0.994975, -0.100123)
P [2, 3] canopy_kin ["prop hamlet_2: bench at (-529.8, 351.0) has its front to the wall of settlement_hamlet_2_b7", "prop hamlet_2: bench at (-544.2, 359.0) has its front to the wall of settlement_hamlet_2_b3", "hamlet_2 square: the stalls stand in no row", "hamlet_2 square: the stalls stand in no row"]
  C market_stall row (-482.875, 451.125) (-0.94515, -0.326636)
  C market_stall row (-480.75, 447.375) (-0.94515, -0.326636)
  C market_stall row (-478.625, 443.5) (-0.94515, -0.326636)
  C market_stall row (-479.75, 452.25) (0.94515, 0.326636)
  C market_stall row (-477.625, 448.375) (0.94515, 0.326636)
  C market_stall row (-475.5, 444.625) (0.94515, 0.326636)
  C roadside_campfire heart (-487.0, 444.5) (-0.94515, -0.326636)
  C roadside_well way (-505.25, 438.875) (0.927586, -0.373611)
  C water_trough partner (-506.875, 434.75) (0.927586, -0.373611)
  C bench partner (-485.625, 442.125) (0.491818, -0.870698)
  C bench partner (-488.375, 446.875) (-0.491818, 0.870698)
  C bench partner (-489.625, 443.625) (-0.94515, -0.326636)
  C notice_board wall:settlement_hamlet_2_b0 (-466.75, 434.5) (0.101474, 0.994838)
  C lamp_canopy way (-482.875, 464.125) (0.746353, -0.665551)
  C market_fountain quarter (-535.125, 363.875) (0.994975, -0.100123)
  C bench partner (-535.5, 360.0) (0.994975, -0.100123)
  C lamp_post partner (-534.75, 367.0) (0.994975, -0.100123)
  C water_trough quarter (-516.625, 444.375) (0.995851, -0.090997)
  C hitching_rail partner (-517.125, 439.375) (0.995851, -0.090997)
  C village_well quarter (-499.75, 405.5) (-0.945822, 0.324685)
  C roadside_campfire quarter (-483.875, 425.875) (0.101476, 0.994838)
  C tree_ring partner (-479.75, 425.5) (0.101476, 0.994838)
  C flower_tubs quarter (-443.375, 412.5) (-0.045705, 0.998955)
  C bench partner (-439.625, 412.625) (-0.045705, 0.998955)
  C garden quarter (-509.125, 344.25) (-0.994618, 0.103606)
  C woodpile quarter (-481.125, 372.375) (-0.994309, 0.106533)
  C barrels partner (-480.625, 376.5) (-0.994309, 0.106533)
  C crates partner (-481.5, 368.375) (-0.994309, 0.106533)
J [2, "dark_age", "hamlet_5"] Halilmere imperial hamlet on ford [][][]
  SP { "form": "yard", "green": false, "poly": [(-400.0, -3140.0), (-397.3595, -3143.005), (-394.6855, -3145.979), (-391.9693, -3148.916), (-390.5529, -3152.548), (-390.2669, -3156.524), (-390.6331, -3160.507), (-390.1993, -3164.469), (-388.9833, -3168.262), (-386.8916, -3171.666), (-384.5513, -3174.908), (-382.0025, -3177.989), (-378.8404, -3180.422), (-376.8554, -3181.365), (-389.1925, -3186.149), (-391.9569, -3185.509), (-395.979, -3183.409), (-398.5326, -3180.33), (-401.4025, -3177.293), (-404.0299, -3174.097), (-404.7471, -3170.111), (-405.8685, -3166.416), (-404.9053, -3162.201), (-404.4659, -3157.944), (-406.8253, -3154.677), (-408.3553, -3151.281), (-409.3907, -3147.67), (-411.7062, -3144.54)], "edge": [(-400.0, -3140.0), (-411.7062, -3144.54), (-409.3907, -3147.67), (-408.3553, -3151.281), (-406.8253, -3154.677), (-404.4659, -3157.944), (-404.9053, -3162.201), (-405.8685, -3166.416), (-404.7471, -3170.111), (-404.0299, -3174.097), (-401.4025, -3177.293), (-398.5326, -3180.33), (-395.979, -3183.409), (-391.9569, -3185.509), (-389.1925, -3186.149), (-376.8554, -3181.365)], "closed": false, "along": (0.361568, -0.932346), "out": (-0.932346, -0.361568), "open": (0.932346, 0.361568), "head": (-404.9757, -3157.238), "rect": [P: (-411.7062, -3186.149), S: (34.85086, 46.14941)], "core": false, "lies": "fields", "back": [0.7, 2.6], "gap": [0.6, 3.5], "alehouse": false, "at_edge": true, "at_end": true, "water_m": 84.0, "by_water": false, "beside": [], "common": ["forge_yard", "slag_heap", "shoeing_frame", "smith_stock", "water_trough"], "keep_off": [[(-200.0, -3160.0), 61.0], [(-580.0, -3080.0), 63.0]], "ground": "GRAVEL", "mat": "GRAVEL", "edge_at": [(-391.125, -3177.875), (-0.361568, 0.932346)], "acres": [], "watering": [] }
SCRIPT ERROR: Invalid access to property or key 'town_quarters' on a base object of type 'Dictionary'.
          at: _run (res://world/settlement/tools/zz_dbg7.gd:46)
          GDScript backtrace (most recent call first):
              [0] _run (res://world/settlement/tools/zz_dbg7.gd:46)
```

zz_dbg6.gd @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
A Ashebrook hamlet [] miss { "street": 18, "taken": 1347 }
G -2679.0  52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2677.0  52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2675.0  52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2673.0  51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2671.0  51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2669.0  51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2667.0  51.6 . 51.7 . 51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2665.0  51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2663.0  50.9 r 51.4 . 51.5 . 51.5 . 51.6 . 51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2661.0 ~49.9 r 50.7 r 51.3 . 51.4 . 51.5 . 51.6 . 51.6 . 51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 .
G -2659.0 ~48.8 r~49.7 r 50.7 r 51.2 r 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 .
G -2657.0 ~48.2 r~48.8 r~49.8 r 50.6 r 51.1 r 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 .
G -2655.0 ~47.9 r~48.1 r~48.8 r~49.6 r 50.3 r 50.8 r 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 51.9 . 51.9 . 51.9 . 51.9 .
G -2653.0 ~48.3 r~47.9 r~48.0 r~48.4 r~49.0 r~49.7 r 50.4 r 51.0 . 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.7 . 51.8 . 51.8 . 51.8 . 51.8 . 51.8 .
G -2651.0 ~49.5 r~48.6 r~47.9 r~47.9 r~48.0 r~48.4 r~49.1 r 50.1 r 50.9 r 51.0 . 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.6 . 51.7 . 51.7 . 51.7 . 51.7 .
G -2649.0  50.5 r~49.7 r~48.6 r~47.8 r~47.8 r~47.9 r~48.0 r~48.8 r~49.8 r 50.7 r 50.9 . 51.0 . 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.5 . 51.6 . 51.6 . 51.6 .
G -2647.0  50.9 r 50.3 r~49.2 r~48.2 r~47.8 r~47.8 r~47.8 r~48.0 r~48.7 r~49.5 r 50.4 r 50.9 . 50.9 . 51.0 . 51.1 . 51.1 . 51.2 . 51.3 . 51.4 . 51.4 . 51.5 .
```

zz_plan_dump.gd -- free_cities:3:5 old_empire:3:5 @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 2130, "street": 250, "door": 9, "outline": 71, "row": 67 }
DUMP free_cities:3:5 settlement_hamlet_4 Varunmar town of clanfolk, 73 houses, 6 quarters, ruled by -, river 273 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3836, "door": 27, "street": 387, "row": 272, "outline": 71, "wall_house": 2 }
DUMP free_cities:3:5 settlement_hamlet_5 Fenedor city of imperial, 287 houses, 15 quarters, ruled by realm, river 226 m, water 999 m, walls 365, wealth 3
TIME 95991 ms
  misses { "street": 284, "taken": 1726, "outline": 142, "door": 2, "row": 3 }
DUMP old_empire:3:5 settlement_hamlet_4 Ulobrook town of fjordfolk, 63 houses, 6 quarters, ruled by -, river 131 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3432, "street": 258, "door": 27, "outline": 136, "relief": 23, "row": 113, "wall_road": 2 }
DUMP old_empire:3:5 settlement_hamlet_5 Ulormund city of clanfolk, 200 houses, 14 quarters, ruled by realm, river 2781 m, water 999 m, walls 148, wealth 3
TIME 80054 ms
```
