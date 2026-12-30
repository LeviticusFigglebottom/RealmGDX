# Result 1230_191700_worldgen_gt11 (final, 19:39 UTC, by GT11)
- branch: claude/prod-worldgen-five-try8 @ 94d2d137; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:26 UTC: test_towns_whole, all twenty (five parts, a preset each), and zz_plan_dump s:1:x s:2:x s:7:x with its json.** The survey and every_script_loads are GT14's.

The whole output of test_towns_whole for every part that has ended, and of zz_plan_dump the lines "  D ", "  A " and DUMP (as asked in 1230_193411).
The json of zz_plan_dump (15 files, 1.4 MB) is made and lies on my box; my orders let me push RES files only, so no plans_*.tar.gz from here. The command of the request makes them in three minutes on any box.

**test_towns_whole only=old_empire:1 to :4**
```
     old_empire:1 city Fenothas: ford, 127 houses, 11 quarters, 2 gates, 7 faults
     old_empire:1 town Rosiador: mine, 66 houses, 6 quarters, 0 gates, 1 faults
     old_empire:2 town Eviric: mill, 67 houses, 6 quarters, 3 gates, 0 faults
     old_empire:2 city Pelluric: ford, 111 houses, 11 quarters, 4 gates, 2 faults
     old_empire:3 town Ulobrook: mill, 71 houses, 6 quarters, 0 gates, 5 faults
     old_empire:3 city Ulormund: shrine, 201 houses, 14 quarters, 4 gates, 6 faults
     old_empire:4 town Caelawyn: mine, 60 houses, 6 quarters, 3 gates, 2 faults
     old_empire:4 city Ashebrook: harbour, 118 houses, 9 quarters, 4 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 22 faults
       old_empire:1 prop hamlet_4: washing_line at (-498.1, 1298.0) stands loose, 4.1 m from settlement_hamlet_4_b124
       old_empire:1 prop hamlet_4: beehive_garden at (-504.4, 1296.8) stands loose, 8.5 m from settlement_hamlet_4_b124
       old_empire:1 prop hamlet_4: garden at (-463.5, 1311.4) stands loose, 3.7 m from settlement_hamlet_4_b125
       old_empire:1 prop hamlet_4: garden at (-458.6, 1312.1) stands loose, 8.5 m from settlement_hamlet_4_b125
       old_empire:1 prop hamlet_4: garden at (-499.8, 1426.0) stands loose, 8.5 m from settlement_hamlet_4_b95
       old_empire:1 prop hamlet_4: washing_line at (-492.8, 1442.9) stands loose, 4.0 m from settlement_hamlet_4_b98
       old_empire:1 prop hamlet_4: garden at (-498.8, 1445.8) stands loose, 8.5 m from settlement_hamlet_4_b98
       old_empire:1 prop hamlet_5: washing_line at (1249.0, -2524.0) stands loose, 8.9 m from settlement_hamlet_5_b40
       old_empire:2 prop hamlet_5: beehive_garden at (-9.4, -3218.5) stands loose, 3.7 m from settlement_hamlet_5_b79
       old_empire:3 prop hamlet_4: washing_line at (30.4, -1275.0) stands loose, 4.1 m from settlement_hamlet_4_b46
       old_empire:3 prop hamlet_4: washing_line at (30.0, -1279.8) stands loose, 8.9 m from settlement_hamlet_4_b46
       old_empire:3 prop hamlet_4: garden at (-24.5, -1202.2) stands loose, 3.6 m from settlement_hamlet_4_b42
       old_empire:3 prop hamlet_4: garden at (45.2, -1128.1) stands loose, 3.7 m from settlement_hamlet_4_b60
       old_empire:3 prop hamlet_4: beehive_garden at (117.4, -1190.4) stands loose, 3.7 m from settlement_hamlet_4_b47
       old_empire:3 prop hamlet_5: garden at (-3086.4, -1706.2) stands loose, 3.7 m from settlement_hamlet_5_b198
       old_empire:3 prop hamlet_5: washing_line at (-3116.5, -1701.2) stands loose, 4.1 m from settlement_hamlet_5_b199
       old_empire:3 prop hamlet_5: garden at (-3111.2, -1736.9) stands loose, 3.7 m from settlement_hamlet_5_b194
       old_empire:3 prop hamlet_5: garden at (-3109.8, -1741.8) stands loose, 8.5 m from settlement_hamlet_5_b194
       old_empire:3 prop hamlet_5: garden at (-3126.2, -1747.1) stands loose, 3.7 m from settlement_hamlet_5_b195
       old_empire:3 prop hamlet_5: washing_line at (-3137.0, -1701.8) stands loose, 8.9 m from settlement_hamlet_5_b200
       old_empire:4 prop hamlet_4: garden at (1456.6, 63.9) stands loose, 3.7 m from settlement_hamlet_4_b49
       old_empire:4 prop hamlet_4: washing_line at (1578.4, 117.0) stands loose, 8.9 m from settlement_hamlet_4_b43
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults
       old_empire:2 Pelluric: the way to the gate at (50.9, -3224.3) is straight (1.5 m aside at most, 104 m long)
PASS TW6 no suburb in a row: 0 faults
PASS TW7 of the clans' homes 185 of 288 inside are tall, 0 of 17 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (2)
```

**test_towns_whole only=free_cities:1 to :4**
```
     free_cities:1 city Wilowyn: harbour, 227 houses, 15 quarters, 7 gates, 10 faults
     free_cities:1 town Fenunmere: shrine, 92 houses, 6 quarters, 0 gates, 5 faults
     free_cities:2 city Halilmere: shrine, 266 houses, 14 quarters, 4 gates, 29 faults
     free_cities:2 town Caelenmere: mine, 74 houses, 7 quarters, 3 gates, 3 faults
     free_cities:3 town Varunmar: mine, 72 houses, 7 quarters, 0 gates, 4 faults
     free_cities:3 city Fenedor: mill, 280 houses, 15 quarters, 7 gates, 27 faults
     free_cities:4 town Ashebrook: -, 82 houses, 5 quarters, 0 gates, 5 faults
     free_cities:4 town Drailbrook: mine, 77 houses, 7 quarters, 3 gates, 1 faults
     free_cities:4 metropolis Pellaven: ford, 187 houses, 15 quarters, 4 gates, 13 faults
PASS TW0 9 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 95 faults
       free_cities:1 prop hamlet_4: garden at (70.1, -1503.8) stands loose, 3.7 m from settlement_hamlet_4_b169
       free_cities:1 prop hamlet_4: garden at (125.2, -1734.5) stands loose, 3.7 m from settlement_hamlet_4_b158
       free_cities:1 prop hamlet_4: garden at (109.9, -1735.0) stands loose, 3.7 m from settlement_hamlet_4_b159
       free_cities:1 prop hamlet_4: garden at (111.4, -1739.9) stands loose, 8.5 m from settlement_hamlet_4_b159
       free_cities:1 prop hamlet_4: garden at (100.0, -1464.6) stands loose, 3.7 m from settlement_hamlet_4_b61
       free_cities:1 prop hamlet_4: garden at (100.0, -1459.8) stands loose, 8.5 m from settlement_hamlet_4_b61
       free_cities:1 prop hamlet_4: garden at (163.4, -1696.9) stands loose, 8.5 m from settlement_hamlet_4_b131
       free_cities:1 prop hamlet_4: garden at (191.2, -1632.4) stands loose, 3.7 m from settlement_hamlet_4_b128
       free_cities:1 prop hamlet_4: beehive_garden at (240.4, -1574.5) stands loose, 3.7 m from settlement_hamlet_4_b58
       free_cities:1 prop hamlet_5: garden at (3063.2, -924.1) stands loose, 3.7 m from settlement_hamlet_5_b72
       free_cities:1 prop hamlet_5: garden at (3076.5, -921.9) stands loose, 3.6 m from settlement_hamlet_5_b75
       free_cities:1 prop hamlet_5: garden at (3161.2, -979.5) stands loose, 3.7 m from settlement_hamlet_5_b86
       free_cities:1 prop hamlet_5: garden at (3166.1, -978.8) stands loose, 8.5 m from settlement_hamlet_5_b86
       free_cities:1 prop hamlet_5: washing_line at (3164.0, -989.5) stands loose, 8.9 m from settlement_hamlet_5_b87
       free_cities:2 prop hamlet_4: garden at (-1125.4, 1176.1) stands loose, 3.7 m from settlement_hamlet_4_b83
       free_cities:2 prop hamlet_4: garden at (-1096.2, 1202.4) stands loose, 3.7 m from settlement_hamlet_4_b78
       free_cities:2 prop hamlet_4: garden at (-1110.8, 1213.9) stands loose, 3.7 m from settlement_hamlet_4_b99
       free_cities:2 prop hamlet_4: washing_line at (-1100.0, 1260.0) stands loose, 9.0 m from settlement_hamlet_4_b134
       free_cities:2 prop hamlet_4: garden at (-1096.2, 1267.5) stands loose, 3.7 m from settlement_hamlet_4_b143
       free_cities:2 prop hamlet_4: beehive_garden at (-1096.6, 1274.8) stands loose, 3.7 m from settlement_hamlet_4_b151
       free_cities:2 prop hamlet_4: washing_line at (-1134.8, 1069.2) stands loose, 4.1 m from settlement_hamlet_4_b129
       free_cities:2 prop hamlet_4: beehive_garden at (-1121.2, 1066.1) stands loose, 3.7 m from settlement_hamlet_4_b133
       free_cities:2 prop hamlet_4: beehive_garden at (-1162.9, 1183.5) stands loose, 3.7 m from settlement_hamlet_4_b53
       free_cities:2 prop hamlet_4: beehive_garden at (-1134.6, 1176.5) stands loose, 3.7 m from settlement_hamlet_4_b88
       free_cities:2 prop hamlet_4: washing_line at (-1139.6, 1188.0) stands loose, 4.1 m from settlement_hamlet_4_b111
       free_cities:2 prop hamlet_4: washing_line at (-1134.8, 1188.0) stands loose, 9.0 m from settlement_hamlet_4_b111
       free_cities:2 prop hamlet_4: washing_line at (-1122.5, 1207.9) stands loose, 8.9 m from settlement_hamlet_4_b110
       free_cities:2 prop hamlet_4: garden at (-1174.0, 1141.9) stands loose, 3.8 m from settlement_hamlet_4_b122
       free_cities:2 prop hamlet_4: garden at (-1168.4, 1177.2) stands loose, 3.7 m from settlement_hamlet_4_b103
       free_cities:2 prop hamlet_4: beehive_garden at (-1234.0, 1141.0) stands loose, 3.7 m from settlement_hamlet_4_b204
       free_cities:2 prop hamlet_4: washing_line at (-1235.4, 1098.0) stands loose, 4.0 m from settlement_hamlet_4_b259
       free_cities:2 prop hamlet_4: beehive_garden at (-1235.6, 1183.9) stands loose, 8.5 m from settlement_hamlet_4_b220
       free_cities:2 prop hamlet_4: garden at (-1038.1, 1077.4) stands loose, 3.7 m from settlement_hamlet_4_b116
       free_cities:2 prop hamlet_4: washing_line at (-1039.1, 1070.4) stands loose, 4.1 m from settlement_hamlet_4_b127
       free_cities:2 prop hamlet_4: beehive_garden at (-1063.4, 1235.0) stands loose, 3.7 m from settlement_hamlet_4_b100
       free_cities:2 prop hamlet_4: garden at (-1058.9, 1324.6) stands loose, 8.5 m from settlement_hamlet_4_b246
       free_cities:2 prop hamlet_4: washing_line at (-1034.4, 1078.0) stands loose, 9.0 m from settlement_hamlet_4_b116
       free_cities:2 prop hamlet_4: washing_line at (-1034.2, 1070.4) stands loose, 9.0 m from settlement_hamlet_4_b127
       free_cities:2 prop hamlet_4: beehive_garden at (-1037.5, 1062.9) stands loose, 3.7 m from settlement_hamlet_4_b152
       free_cities:2 prop hamlet_4: washing_line at (-1013.5, 1063.6) stands loose, 9.0 m from settlement_hamlet_4_b181
       free_cities:2 prop hamlet_4: garden at (-1021.1, 1029.8) stands loose, 3.7 m from settlement_hamlet_4_b173
       free_cities:2 prop hamlet_4: garden at (-1013.4, 1029.5) stands loose, 3.7 m from settlement_hamlet_4_b186
       free_cities:2 prop hamlet_4: garden at (-922.8, 1094.6) stands loose, 3.7 m from settlement_hamlet_4_b240
       free_cities:2 prop hamlet_5: beehive_garden at (2.4, 2959.2) stands loose, 3.7 m from settlement_hamlet_5_b70
       free_cities:2 prop hamlet_5: washing_line at (-36.2, 2948.0) stands loose, 4.1 m from settlement_hamlet_5_b71
       free_cities:2 prop hamlet_5: garden at (4.4, 2947.9) stands loose, 8.5 m from settlement_hamlet_5_b72
       free_cities:3 prop hamlet_4: beehive_garden at (538.1, -1545.0) stands loose, 3.7 m from settlement_hamlet_4_b61
       free_cities:3 prop hamlet_4: garden at (559.9, -1550.5) stands loose, 3.7 m from settlement_hamlet_4_b68
       free_cities:3 prop hamlet_4: garden at (567.5, -1415.6) stands loose, 3.7 m from settlement_hamlet_4_b59
       free_cities:3 prop hamlet_4: washing_line at (566.9, -1411.9) stands loose, 9.0 m from settlement_hamlet_4_b59
       free_cities:3 prop hamlet_5: garden at (89.2, -2664.2) stands loose, 8.5 m from settlement_hamlet_5_b191
       free_cities:3 prop hamlet_5: garden at (56.8, -2541.9) stands loose, 3.8 m from settlement_hamlet_5_b101
       free_cities:3 prop hamlet_5: washing_line at (57.8, -2442.4) stands loose, 4.0 m from settlement_hamlet_5_b144
       free_cities:3 prop hamlet_5: washing_line at (53.0, -2441.5) stands loose, 8.9 m from settlement_hamlet_5_b144
       free_cities:3 prop hamlet_5: washing_line at (49.1, -2386.9) stands loose, 4.1 m from settlement_hamlet_5_b265
       free_cities:3 prop hamlet_5: garden at (26.5, -2578.1) stands loose, 3.8 m from settlement_hamlet_5_b117
       free_cities:3 prop hamlet_5: washing_line at (27.0, -2581.8) stands loose, 8.9 m from settlement_hamlet_5_b117
       free_cities:3 prop hamlet_5: beehive_garden at (17.4, -2583.2) stands loose, 8.5 m from settlement_hamlet_5_b127
       free_cities:3 prop hamlet_5: garden at (1.0, -2578.2) stands loose, 3.8 m from settlement_hamlet_5_b147
       free_cities:3 prop hamlet_5: garden at (0.8, -2531.8) stands loose, 3.8 m from settlement_hamlet_5_b59
       free_cities:3 prop hamlet_5: washing_line at (-3.0, -2581.9) stands loose, 8.9 m from settlement_hamlet_5_b147
       free_cities:3 prop hamlet_5: garden at (-12.0, -2576.4) stands loose, 3.7 m from settlement_hamlet_5_b174
       free_cities:3 prop hamlet_5: garden at (-9.6, -2543.9) stands loose, 3.7 m from settlement_hamlet_5_b171
       free_cities:3 prop hamlet_5: garden at (-17.2, -2543.8) stands loose, 3.7 m from settlement_hamlet_5_b198
       free_cities:3 prop hamlet_5: beehive_garden at (-26.2, -2543.1) stands loose, 3.7 m from settlement_hamlet_5_b213
       free_cities:3 prop hamlet_5: garden at (-34.4, -2543.5) stands loose, 3.7 m from settlement_hamlet_5_b225
       free_cities:3 prop hamlet_5: washing_line at (-45.5, -2539.6) stands loose, 9.0 m from settlement_hamlet_5_b253
       free_cities:3 prop hamlet_5: garden at (118.5, -2673.1) stands loose, 3.7 m from settlement_hamlet_5_b187
       free_cities:3 prop hamlet_5: garden at (151.4, -2543.9) stands loose, 3.7 m from settlement_hamlet_5_b76
       free_cities:3 prop hamlet_5: beehive_garden at (143.6, -2522.2) stands loose, 8.4 m from settlement_hamlet_5_b96
       free_cities:3 prop hamlet_5: washing_line at (169.2, -2575.0) stands loose, 4.1 m from settlement_hamlet_5_b87
       free_cities:3 prop hamlet_5: garden at (176.2, -2576.1) stands loose, 3.7 m from settlement_hamlet_5_b95
       free_cities:3 prop hamlet_5: washing_line at (176.1, -2579.9) stands loose, 9.0 m from settlement_hamlet_5_b95
       free_cities:3 prop hamlet_5: garden at (176.9, -2463.4) stands loose, 8.5 m from settlement_hamlet_5_b124
       free_cities:3 prop hamlet_5: garden at (215.2, -2576.1) stands loose, 3.7 m from settlement_hamlet_5_b122
       free_cities:3 prop hamlet_5: washing_line at (244.0, -2502.1) stands loose, 8.9 m from settlement_hamlet_5_b163
       free_cities:3 prop hamlet_5: garden at (279.6, -2581.5) stands loose, 8.5 m from settlement_hamlet_5_b248
       free_cities:4 prop hamlet_1: beehive_garden at (354.0, -441.1) stands loose, 3.7 m from settlement_hamlet_1_b65
       free_cities:4 prop hamlet_1: washing_line at (397.4, -520.2) stands loose, 8.9 m from settlement_hamlet_1_b47
       free_cities:4 prop hamlet_1: washing_line at (392.6, -530.9) stands loose, 4.0 m from settlement_hamlet_1_b59
       free_cities:4 prop hamlet_1: garden at (398.6, -531.5) stands loose, 8.5 m from settlement_hamlet_1_b59
       free_cities:4 prop hamlet_1: garden at (412.0, -466.6) stands loose, 3.7 m from settlement_hamlet_1_b73
       free_cities:4 prop hamlet_5: beehive_garden at (-482.0, -2858.9) stands loose, 3.7 m from settlement_hamlet_5_b135
       free_cities:4 prop hamlet_5: garden at (-480.1, -2673.1) stands loose, 3.8 m from settlement_hamlet_5_b131
       free_cities:4 prop hamlet_5: garden at (-405.5, -2902.1) stands loose, 3.7 m from settlement_hamlet_5_b181
       free_cities:4 prop hamlet_5: washing_line at (-369.5, -2892.0) stands loose, 4.1 m from settlement_hamlet_5_b68
       free_cities:4 prop hamlet_5: log_pile at (-363.2, -2604.9) stands loose, 24.6 m from settlement_hamlet_5_b183
       free_cities:4 prop hamlet_5: net_poles at (-367.5, -2608.2) stands loose, 28.5 m from settlement_hamlet_5_b183
       free_cities:4 prop hamlet_5: garden at (-349.0, -2847.4) stands loose, 3.7 m from settlement_hamlet_5_b157
       free_cities:4 prop hamlet_5: beehive_garden at (-335.2, -2847.8) stands loose, 3.7 m from settlement_hamlet_5_b167
       free_cities:4 prop hamlet_5: washing_line at (-332.0, -2812.1) stands loose, 4.1 m from settlement_hamlet_5_b170
       free_cities:4 prop hamlet_5: garden at (-346.0, -2881.5) stands loose, 3.7 m from settlement_hamlet_5_b67
       free_cities:4 prop hamlet_5: washing_line at (-323.1, -2584.2) stands loose, 4.1 m from settlement_hamlet_5_b185
       free_cities:4 prop hamlet_5: garden at (-315.0, -2723.6) stands loose, 8.5 m from settlement_hamlet_5_b160
       free_cities:4 prop hamlet_5: washing_line at (-320.1, -2570.0) stands loose, 4.1 m from settlement_hamlet_5_b186
PASS TW2 no twin gates: 0 faults
FAIL TW3 the wall ends at the water in a tower: 1 faults
       free_cities:1 Wilowyn: the wall ends at the water without a tower at (70.3, -1448.9)
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults
       free_cities:4 Drailbrook: the way to the gate at (1433.8, -120.4) is straight (4.6 m aside at most, 85 m long)
PASS TW6 no suburb in a row: 0 faults
PASS TW7 of the clans' homes 92 of 132 inside are tall, 0 of 4 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (3)
```

**test_towns_whole only=frontier_colonies:1 to :4**
```
     frontier_colonies:1 town Fenothas: ford, 66 houses, 5 quarters, 2 gates, 1 faults
     frontier_colonies:1 town Ashilwyn: harbour, 57 houses, 5 quarters, 0 gates, 5 faults
     frontier_colonies:2 town Halilmere: pass, 54 houses, 5 quarters, 3 gates, 2 faults
     frontier_colonies:2 town Elorthas: harbour, 63 houses, 5 quarters, 3 gates, 2 faults
     frontier_colonies:3 town Moraedor: crossroads, 53 houses, 5 quarters, 4 gates, 0 faults
     frontier_colonies:3 town Aliwick: harbour, 65 houses, 5 quarters, 3 gates, 1 faults
     frontier_colonies:4 town Ashebrook: harbour, 65 houses, 5 quarters, 3 gates, 2 faults
     frontier_colonies:4 town Belenwick: ford, 55 houses, 5 quarters, 0 gates, 4 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 13 faults
       frontier_colonies:1 prop hamlet_5: beehive_garden at (-331.1, 2700.5) stands loose, 8.5 m from settlement_hamlet_5_b30
       frontier_colonies:1 prop hamlet_5: garden at (-323.4, 2705.6) stands loose, 3.8 m from settlement_hamlet_5_b53
       frontier_colonies:1 prop hamlet_5: garden at (-354.4, 2837.1) stands loose, 8.5 m from settlement_hamlet_5_b41
       frontier_colonies:1 prop hamlet_5: beehive_garden at (-246.4, 2780.8) stands loose, 3.8 m from settlement_hamlet_5_b46
       frontier_colonies:1 prop hamlet_5: beehive_garden at (-265.4, 2834.8) stands loose, 3.7 m from settlement_hamlet_5_b55
       frontier_colonies:2 prop hamlet_4: garden at (1173.2, -836.8) stands loose, 3.7 m from settlement_hamlet_4_b35
       frontier_colonies:2 prop hamlet_4: washing_line at (1176.2, -833.0) stands loose, 8.9 m from settlement_hamlet_4_b35
       frontier_colonies:2 prop hamlet_5: beehive_garden at (-860.9, 2629.1) stands loose, 3.7 m from settlement_hamlet_5_b44
       frontier_colonies:4 prop hamlet_4: washing_line at (29.6, -1452.5) stands loose, 8.9 m from settlement_hamlet_4_b14
       frontier_colonies:4 prop hamlet_5: garden at (-486.6, -2701.9) stands loose, 8.5 m from settlement_hamlet_5_b52
       frontier_colonies:4 prop hamlet_5: beehive_garden at (-430.5, -2630.0) stands loose, 3.7 m from settlement_hamlet_5_b51
       frontier_colonies:4 prop hamlet_5: garden at (-441.8, -2636.2) stands loose, 3.7 m from settlement_hamlet_5_b54
       frontier_colonies:4 prop hamlet_5: garden at (-441.8, -2631.4) stands loose, 8.5 m from settlement_hamlet_5_b54
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 4 faults
       frontier_colonies:1 Fenothas: the way to the gate at (163.6, -1402.2) is straight (3.0 m aside at most, 79 m long)
       frontier_colonies:2 Elorthas: the way to the gate at (-755.0, 2539.2) is straight (3.5 m aside at most, 77 m long)
       frontier_colonies:3 Aliwick: the way to the gate at (-350.1, -3063.2) is straight (4.5 m aside at most, 85 m long)
       frontier_colonies:4 Ashebrook: the way to the gate at (14.5, -1518.5) is straight (1.6 m aside at most, 81 m long)
PASS TW6 no suburb in a row: 0 faults
PASS TW7 of the clans' homes 34 of 58 inside are tall, 0 of 2 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (2)
```

**test_towns_whole only=dark_age:1 to :4**
```
     dark_age:1 town Ashilwyn: mill, 58 houses, 6 quarters, 0 gates, 3 faults
     dark_age:1 city Wilowyn: harbour, 170 houses, 12 quarters, 6 gates, 7 faults
     dark_age:2 town Elorthas: shrine, 64 houses, 6 quarters, 3 gates, 2 faults
     dark_age:2 town Halilmere: ford, 69 houses, 6 quarters, 3 gates, 5 faults
     dark_age:3 city Zanodor: harbour, 210 houses, 14 quarters, 4 gates, 6 faults
     dark_age:3 town Yrestead: mill, 60 houses, 6 quarters, 2 gates, 0 faults
     dark_age:4 town Wilaethas: mill, 57 houses, 5 quarters, 2 gates, 4 faults
     dark_age:4 city Eliador: ford, 125 houses, 10 quarters, 2 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 24 faults
       dark_age:1 prop hamlet_4: garden at (-123.4, 1443.6) stands loose, 8.5 m from settlement_hamlet_4_b30
       dark_age:1 prop hamlet_4: garden at (-45.6, 1513.9) stands loose, 3.8 m from settlement_hamlet_4_b54
       dark_age:1 prop hamlet_4: washing_line at (-42.0, 1514.5) stands loose, 8.9 m from settlement_hamlet_4_b54
       dark_age:1 prop hamlet_5: garden at (-478.0, -2728.9) stands loose, 3.6 m from settlement_hamlet_5_b145
       dark_age:1 prop hamlet_5: washing_line at (-396.8, -2809.8) stands loose, 4.1 m from settlement_hamlet_5_b133
       dark_age:1 prop hamlet_5: washing_line at (-391.9, -2750.9) stands loose, 4.1 m from settlement_hamlet_5_b158
       dark_age:1 prop hamlet_5: garden at (-388.1, -2738.6) stands loose, 3.8 m from settlement_hamlet_5_b160
       dark_age:1 prop hamlet_5: beehive_garden at (-361.8, -2766.4) stands loose, 3.7 m from settlement_hamlet_5_b157
       dark_age:1 prop hamlet_5: garden at (-359.1, -2753.6) stands loose, 3.7 m from settlement_hamlet_5_b159
       dark_age:1 prop hamlet_5: garden at (-346.6, -2705.8) stands loose, 3.7 m from settlement_hamlet_5_b165
       dark_age:2 prop hamlet_4: garden at (-732.2, -1584.5) stands loose, 3.7 m from settlement_hamlet_4_b61
       dark_age:2 prop hamlet_5: washing_line at (-462.5, -3147.1) stands loose, 4.1 m from settlement_hamlet_5_b42
       dark_age:2 prop hamlet_5: garden at (-398.6, -3068.0) stands loose, 3.7 m from settlement_hamlet_5_b60
       dark_age:2 hamlet_5 square: 5 stalls, 6 are the least for a town
       dark_age:3 prop hamlet_4: washing_line at (-138.9, -1903.9) stands loose, 4.1 m from settlement_hamlet_4_b205
       dark_age:3 prop hamlet_4: garden at (-101.4, -1925.8) stands loose, 3.7 m from settlement_hamlet_4_b201
       dark_age:3 prop hamlet_4: garden at (-100.5, -1939.6) stands loose, 8.4 m from settlement_hamlet_4_b202
       dark_age:3 prop hamlet_4: garden at (-147.0, -1920.0) stands loose, 3.7 m from settlement_hamlet_4_b206
       dark_age:3 prop hamlet_4: garden at (-137.8, -1809.0) stands loose, 8.5 m from settlement_hamlet_4_b66
       dark_age:3 prop hamlet_4: garden at (-24.8, -1801.0) stands loose, 8.5 m from settlement_hamlet_4_b114
       dark_age:4 prop hamlet_4: washing_line at (-238.4, 1166.9) stands loose, 4.1 m from settlement_hamlet_4_b55
       dark_age:4 prop hamlet_4: washing_line at (-233.5, 1167.4) stands loose, 8.9 m from settlement_hamlet_4_b55
       dark_age:4 prop hamlet_4: beehive_garden at (-162.2, 1376.6) stands loose, 3.6 m from settlement_hamlet_4_b54
       dark_age:4 prop hamlet_4: garden at (-163.6, 1392.4) stands loose, 3.7 m from settlement_hamlet_4_b56
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 3 faults
       dark_age:2 Elorthas: the way to the gate at (-764.7, -1558.7) is straight (3.5 m aside at most, 87 m long)
       dark_age:2 Halilmere: the way to the gate at (-451.3, -3085.2) is straight (1.6 m aside at most, 75 m long)
       dark_age:2 Halilmere: the way to the gate at (-369.3, -3205.2) is straight (2.9 m aside at most, 73 m long)
PASS TW6 no suburb in a row: 0 faults
PASS TW7 of the clans' homes 192 of 279 inside are tall, 0 of 22 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (2)
```

**test_towns_whole only=shattered_provinces:1 to :4**
```
     shattered_provinces:1 city Zanuven: spring, 124 houses, 11 quarters, 2 gates, 1 faults
     shattered_provinces:1 town Bramilholt: mill, 62 houses, 6 quarters, 2 gates, 1 faults
     shattered_provinces:2 town Torilwick: pass, 66 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Elorthas: ford, 78 houses, 6 quarters, 4 gates, 2 faults
     shattered_provinces:3 city Norarwick: mill, 187 houses, 14 quarters, 3 gates, 3 faults
     shattered_provinces:3 town Zanodor: harbour, 69 houses, 6 quarters, 3 gates, 5 faults
     shattered_provinces:4 town Bramarmund: crossroads, 61 houses, 6 quarters, 3 gates, 2 faults
     shattered_provinces:4 city Ashebrook: harbour, 179 houses, 14 quarters, 5 gates, 2 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 13 faults
       shattered_provinces:1 prop hamlet_4: washing_line at (-1249.0, -1341.6) stands loose, 4.2 m from settlement_hamlet_4_b94
       shattered_provinces:1 prop hamlet_5: washing_line at (-482.4, 2491.5) stands loose, 4.1 m from settlement_hamlet_5_b39
       shattered_provinces:2 prop hamlet_5: beehive_garden at (-366.2, -2728.4) stands loose, 8.5 m from settlement_hamlet_5_b73
       shattered_provinces:3 prop hamlet_4: garden at (-148.2, -1858.0) stands loose, 3.7 m from settlement_hamlet_4_b49
       shattered_provinces:3 prop hamlet_4: washing_line at (-149.1, -1861.8) stands loose, 8.9 m from settlement_hamlet_4_b49
       shattered_provinces:3 prop hamlet_4: garden at (-141.4, -1888.0) stands loose, 3.7 m from settlement_hamlet_4_b175
       shattered_provinces:3 prop hamlet_5: garden at (529.1, 2963.2) stands loose, 3.7 m from settlement_hamlet_5_b67
       shattered_provinces:3 prop hamlet_5: washing_line at (525.5, 2963.5) stands loose, 8.9 m from settlement_hamlet_5_b67
       shattered_provinces:3 prop hamlet_5: garden at (613.6, 2953.2) stands loose, 3.7 m from settlement_hamlet_5_b61
       shattered_provinces:3 prop hamlet_5: garden at (602.5, 2958.6) stands loose, 8.6 m from settlement_hamlet_5_b57
       shattered_provinces:4 prop hamlet_4: garden at (-125.1, 1689.1) stands loose, 3.6 m from settlement_hamlet_4_b58
       shattered_provinces:4 prop hamlet_4: garden at (-132.1, 1663.8) stands loose, 3.7 m from settlement_hamlet_4_b60
       shattered_provinces:4 wall hamlet_5: a gap of 7.7 m at (-474, -2652)
PASS TW2 no twin gates: 0 faults
FAIL TW3 the wall ends at the water in a tower: 1 faults
       shattered_provinces:4 Ashebrook: the wall ends at the water without a tower at (-480.4, -2656.4)
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 2 faults
       shattered_provinces:2 Elorthas: the way to the gate at (-472.2, -2648.3) is straight (4.3 m aside at most, 80 m long)
       shattered_provinces:3 Zanodor: the way to the gate at (555.8, 2788.3) is straight (1.3 m aside at most, 95 m long)
PASS TW6 no suburb in a row: 0 faults
PASS TW7 of the clans' homes 107 of 165 inside are tall, 0 of 11 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
FAIL P3 planted: a wall's end without its tower is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (4)
```

**zz_plan_dump s:1:x s:2:x s:7:x**
```
  D q0: open at (-515.0, 71.5)
  D settlement_hamlet_5: hitching_rail at (-2671.375, 2009.0) stands on the bench
DUMP s:1:x settlement_hamlet_1  hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 85 m, water 92 m, walls 0, wealth 2
DUMP s:1:x settlement_hamlet_2  hamlet of clanfolk, 5 houses, 1 quarters, ruled by -, river 351 m, water 999 m, walls 0, wealth 0
DUMP s:1:x settlement_hamlet_3  hamlet of imperial, 6 houses, 1 quarters, ruled by -, river 39 m, water 39 m, walls 0, wealth 2
DUMP s:1:x settlement_hamlet_4  hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 63 m, water 63 m, walls 0, wealth 2
DUMP s:1:x settlement_hamlet_5  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 1987 m, water 753 m, walls 0, wealth 1
DUMP s:2:x settlement_hamlet_1  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 300 m, water 999 m, walls 0, wealth 2
DUMP s:2:x settlement_hamlet_2  hamlet of fenfolk, 7 houses, 1 quarters, ruled by -, river 359 m, water 999 m, walls 0, wealth 2
DUMP s:2:x settlement_hamlet_3  hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 293 m, water 999 m, walls 0, wealth 0
DUMP s:2:x settlement_hamlet_4  hamlet of fjordfolk, 5 houses, 1 quarters, ruled by -, river 1390 m, water 999 m, walls 0, wealth 1
DUMP s:2:x settlement_hamlet_5  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 66 m, water 66 m, walls 0, wealth 1
DUMP s:7:x settlement_hamlet_1  hamlet of fenfolk, 5 houses, 1 quarters, ruled by -, river 30 m, water 30 m, walls 0, wealth 0
DUMP s:7:x settlement_hamlet_2  hamlet of fjordfolk, 5 houses, 1 quarters, ruled by -, river 712 m, water 999 m, walls 0, wealth 2
DUMP s:7:x settlement_hamlet_3  hamlet of steppe_riders, 7 houses, 1 quarters, ruled by -, river 626 m, water 999 m, walls 0, wealth 0
DUMP s:7:x settlement_hamlet_4  hamlet of hearthfolk, 5 houses, 1 quarters, ruled by -, river 92 m, water 999 m, walls 0, wealth 1
DUMP s:7:x settlement_hamlet_5  hamlet of fjordfolk, 6 houses, 1 quarters, ruled by -, river 68 m, water 68 m, walls 0, wealth 0
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| zz_plan_dump | 94d2d137 | pass | 182 | 3.2 | 0 | 0 | 1 |
| test_towns_whole (only=old_empire:1 to :4) | 94d2d137 | **FAIL** rc=1 | 324 | 3.4 | 0 | 0 | 2 |
| test_towns_whole (only=free_cities:1 to :4) | 94d2d137 | **FAIL** rc=1 | 357 | 3.3 | 0 | 0 | 2 |
| test_towns_whole (only=frontier_colonies:1 to :4) | 94d2d137 | **FAIL** rc=1 | 310 | 3.3 | 0 | 0 | 2 |
| test_towns_whole (only=dark_age:1 to :4) | 94d2d137 | **FAIL** rc=1 | 357 | 3.4 | 0 | 0 | 2 |
| test_towns_whole (only=shattered_provinces:1 to :4) | 94d2d137 | **FAIL** rc=1 | 324 | 3.4 | 0 | 0 | 2 |

**test_towns_whole (only=old_empire:1 to :4)** @ 94d2d137 (rc=1, 324 s)
```
FAIL TW1 nothing askew, open or loose: 22 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults
test_towns_whole: FAIL (2)
```

**test_towns_whole (only=free_cities:1 to :4)** @ 94d2d137 (rc=1, 357 s)
```
FAIL TW1 nothing askew, open or loose: 95 faults
FAIL TW3 the wall ends at the water in a tower: 1 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults
test_towns_whole: FAIL (3)
```

**test_towns_whole (only=frontier_colonies:1 to :4)** @ 94d2d137 (rc=1, 310 s)
```
FAIL TW1 nothing askew, open or loose: 13 faults
FAIL TW5 nobody looks out of the town from the market: 4 faults
test_towns_whole: FAIL (2)
```

**test_towns_whole (only=dark_age:1 to :4)** @ 94d2d137 (rc=1, 357 s)
```
FAIL TW1 nothing askew, open or loose: 24 faults
FAIL TW5 nobody looks out of the town from the market: 3 faults
test_towns_whole: FAIL (2)
```

**test_towns_whole (only=shattered_provinces:1 to :4)** @ 94d2d137 (rc=1, 324 s)
```
FAIL TW1 nothing askew, open or loose: 13 faults
FAIL TW3 the wall ends at the water in a tower: 1 faults
FAIL TW5 nobody looks out of the town from the market: 2 faults
FAIL P3 planted: a wall's end without its tower is named
test_towns_whole: FAIL (4)
```
