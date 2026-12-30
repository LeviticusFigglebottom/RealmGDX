# Result 1230_134206_worldgen_gt14 (complete, 13:51 UTC, by GT14)
- branch: claude/prod-worldgen-seatframe @ 3d0aea720; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **3 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**All 11 countries were laid; the game knows every one of the presets; no SCRIPT ERROR.** The tool prints no seconds of its own. From the whole jobs, start of the game included, one to two jobs side by side on 4 cores: 134 s for four countries, 160 s for four, 128 s for three, so **34 to 43 s a country**, no country timed by itself. The table's "suite" is the tool, its tag the arguments of each job.

Every line that begins with SEAT, raw, in the order asked:
```
SEAT old_empire s1 home Galormar tier 3, 40 places; capitals [rank, Chronicle distance, tier, people]: [[3, 9953, 3, 2028, "Fenothas", "", ""], [17, 29323, 2, 1438, "Wilowyn", "", ""], [31, 42687, 3, 4178, "Selomar", "", "own"], [37, 51483, 2, 713, "Wilaemere", "", ""]]
SEAT   city Fenothas tier 3 people 2028 capital true at 1733 m
SEAT   town Rosiador tier 2 people 735 capital false at 3334 m
SEAT   outline 180 m: 865 of 1468 spots within 18 m of relief, 1249 within 27 m, 1185 of those with a hill of 8 m or more; half 2920 m, cell 20
SEAT   outline 220 m: 619 of 1244 spots within 18 m of relief, 1016 within 27 m, 1007 of those with a hill of 8 m or more; half 2920 m, cell 20
SEAT   outline 260 m: 417 of 1244 spots within 18 m of relief, 907 within 27 m, 905 of those with a hill of 8 m or more; half 2920 m, cell 20
SEAT old_empire s3 home Draamere tier 3, 40 places; capitals [rank, Chronicle distance, tier, people]: [[9, 18279, 2, 1470, "Selaethas", "", ""], [15, 25208, 2, 1446, "Corigard", "", ""], [20, 29810, 3, 2361, "Ulormund", "", "own"], [22, 29985, 2, 1367, "Eluwyn", "", ""], [35, 43797, 2, 1371, "Zaniawyn", "", ""]]
SEAT   town Ulobrook tier 2 people 920 capital false at 1737 m
SEAT   city Zanodor tier 3 people 1904 capital false at 3397 m
SEAT   outline 180 m: 801 of 1244 spots within 18 m of relief, 1048 within 27 m, 978 of those with a hill of 8 m or more; half 2840 m, cell 20
SEAT   outline 220 m: 611 of 1012 spots within 18 m of relief, 851 within 27 m, 832 of those with a hill of 8 m or more; half 2840 m, cell 20
SEAT   outline 260 m: 429 of 1012 spots within 18 m of relief, 753 within 27 m, 751 of those with a hill of 8 m or more; half 2840 m, cell 20
SEAT old_empire s6 home Pellorstead tier 3, 40 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 3, 7083, "Pellorstead", "", "own"], [26, 37216, 3, 1571, "Wilarholt", "", ""], [27, 37498, 3, 2081, "Pellilwyn", "", ""], [34, 46767, 2, 571, "Yrunven", "", ""]]
SEAT   town Alargard tier 2 people 665 capital false at 1701 m
SEAT   city Zanaeias tier 3 people 1755 capital false at 3379 m
SEAT   outline 180 m: 1915 of 2956 spots within 18 m of relief, 2619 within 27 m, 2459 of those with a hill of 8 m or more; half 3800 m, cell 20
SEAT   outline 220 m: 1451 of 2956 spots within 18 m of relief, 2400 within 27 m, 2363 of those with a hill of 8 m or more; half 3800 m, cell 20
SEAT   outline 260 m: 1036 of 2956 spots within 18 m of relief, 2159 within 27 m, 2152 of those with a hill of 8 m or more; half 3800 m, cell 20
SEAT free_cities s1 home Fenothas tier 4, 14 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 4, 6391, "Fenothas", "", "own"], [1, 10736, 3, 1778, "Wilowyn", "", ""], [5, 15222, 3, 2440, "Ashilwyn", "", ""], [9, 21814, 1, 167, "Belildor", "", ""], [13, 29473, 2, 1431, "Draidor", "", ""]]
SEAT   city Wilowyn tier 3 people 1778 capital true at 1628 m
SEAT   town Fenunmere tier 2 people 624 capital false at 3159 m
SEAT   outline 180 m: 1521 of 2588 spots within 18 m of relief, 2173 within 27 m, 2059 of those with a hill of 8 m or more; half 3400 m, cell 20
SEAT   outline 220 m: 1150 of 2436 spots within 18 m of relief, 1872 within 27 m, 1852 of those with a hill of 8 m or more; half 3400 m, cell 20
SEAT   outline 260 m: 807 of 2436 spots within 18 m of relief, 1659 within 27 m, 1654 of those with a hill of 8 m or more; half 3400 m, cell 20
SEAT free_cities s6 home Pellorstead tier 4, 14 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 4, 7708, "Pellorstead", "", "own"], [1, 11243, 4, 5077, "Kelarwick", "", ""], [2, 14834, 4, 7366, "Toreric", "", ""], [9, 28912, 2, 1479, "Dunenwyn", "", ""], [12, 35075, 3, 1515, "Yrunven", "", ""]]
SEAT   city Kelarwick tier 4 people 5077 capital true at 1596 m
SEAT   town Alargard tier 2 people 499 capital false at 3204 m
SEAT   outline 180 m: 1800 of 2768 spots within 18 m of relief, 2375 within 27 m, 2210 of those with a hill of 8 m or more; half 3520 m, cell 20
SEAT   outline 220 m: 1364 of 2644 spots within 18 m of relief, 2155 within 27 m, 2125 of those with a hill of 8 m or more; half 3520 m, cell 20
SEAT   outline 260 m: 987 of 2644 spots within 18 m of relief, 1943 within 27 m, 1940 of those with a hill of 8 m or more; half 3520 m, cell 20
SEAT shattered_provinces s1 home Galormar tier 3, 48 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 3, 2776, "Galormar", "", "own"], [1, 10343, 1, 268, "Kelunbrook", "", ""], [17, 30647, 2, 1424, "Bramilholt", "", ""], [18, 32708, 1, 326, "Corarmere", "", ""], [19, 35505, 2, 1308, "Ashilwyn", "", ""]]
SEAT   city Zanuven tier 3 people 1612 capital false at 1733 m
SEAT   town Fenarfell tier 2 people 830 capital false at 3334 m
SEAT   outline 180 m: 1748 of 2936 spots within 18 m of relief, 2487 within 27 m, 2296 of those with a hill of 8 m or more; half 3760 m, cell 20
SEAT   outline 220 m: 1378 of 2936 spots within 18 m of relief, 2212 within 27 m, 2172 of those with a hill of 8 m or more; half 3760 m, cell 20
SEAT   outline 260 m: 1035 of 2936 spots within 18 m of relief, 1961 within 27 m, 1956 of those with a hill of 8 m or more; half 3760 m, cell 20
SEAT shattered_provinces s6 home Yrunven tier 1, 48 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 1, 292, "Yrunven", "", "own"], [1, 7554, 2, 666, "Wilomere", "", ""], [2, 10957, 1, 281, "Ashebrook", "", ""], [10, 21241, 1, 470, "Morumar", "", ""], [12, 24363, 3, 8169, "Toreric", "", ""]]
SEAT   town Wilomere tier 2 people 666 capital true at 1701 m
SEAT   city Toreric tier 3 people 8169 capital true at 3379 m
SEAT   outline 180 m: 1926 of 2956 spots within 18 m of relief, 2600 within 27 m, 2441 of those with a hill of 8 m or more; half 3720 m, cell 20
SEAT   outline 220 m: 1460 of 2916 spots within 18 m of relief, 2390 within 27 m, 2364 of those with a hill of 8 m or more; half 3720 m, cell 20
SEAT   outline 260 m: 1027 of 2916 spots within 18 m of relief, 2120 within 27 m, 2117 of those with a hill of 8 m or more; half 3720 m, cell 20
SEAT dark_age s1 home Uliias tier 1, 20 places; capitals [rank, Chronicle distance, tier, people]: [[2, 11375, 3, 1688, "Fenothas", "", ""], [8, 23489, 1, 236, "Bramilholt", "", ""], [12, 28336, 3, 1529, "Wilowyn", "", "own"]]
SEAT   city Fenothas tier 3 people 1688 capital true at 1733 m
SEAT   town Ashilwyn tier 2 people 1022 capital false at 3334 m
SEAT   outline 180 m: 1720 of 2868 spots within 18 m of relief, 2364 within 27 m, 2212 of those with a hill of 8 m or more; half 3600 m, cell 20
SEAT   outline 220 m: 1317 of 2768 spots within 18 m of relief, 2065 within 27 m, 2038 of those with a hill of 8 m or more; half 3600 m, cell 20
SEAT   outline 260 m: 965 of 2768 spots within 18 m of relief, 1840 within 27 m, 1837 of those with a hill of 8 m or more; half 3600 m, cell 20
SEAT dark_age s6 home Gwynigard tier 1, 20 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 1, 288, "Gwynigard", "", "own"], [5, 25702, 3, 5840, "Pellorstead", "", ""], [9, 36463, 3, 7653, "Toreric", "", ""], [13, 45713, 1, 230, "Ashoford", "", ""]]
SEAT   town Zanaeias tier 2 people 504 capital false at 1701 m
SEAT   city Pellorstead tier 3 people 5840 capital true at 3379 m
SEAT   outline 180 m: 1848 of 2836 spots within 18 m of relief, 2444 within 27 m, 2272 of those with a hill of 8 m or more; half 3560 m, cell 20
SEAT   outline 220 m: 1395 of 2724 spots within 18 m of relief, 2223 within 27 m, 2190 of those with a hill of 8 m or more; half 3560 m, cell 20
SEAT   outline 260 m: 1010 of 2724 spots within 18 m of relief, 2005 within 27 m, 2002 of those with a hill of 8 m or more; half 3560 m, cell 20
SEAT frontier_colonies s1 home Selomar tier 2, 28 places; capitals [rank, Chronicle distance, tier, people]: [[3, 10634, 2, 1727, "Fenothas", "", "own"], [5, 16109, 1, 375, "Belofell", "", ""], [6, 16686, 0, 82, "Halorford", "", ""], [7, 19773, 2, 633, "Wilaemere", "", ""], [11, 23334, 1, 356, "Draidor", "", ""]]
SEAT   city Fenothas tier 2 people 1727 capital true at 1733 m
SEAT   town Wilaemere tier 2 people 633 capital true at 3334 m
SEAT   outline 180 m: 1550 of 2644 spots within 18 m of relief, 2226 within 27 m, 2118 of those with a hill of 8 m or more; half 3440 m, cell 20
SEAT   outline 220 m: 1161 of 2504 spots within 18 m of relief, 1913 within 27 m, 1894 of those with a hill of 8 m or more; half 3440 m, cell 20
SEAT   outline 260 m: 829 of 2504 spots within 18 m of relief, 1689 within 27 m, 1685 of those with a hill of 8 m or more; half 3440 m, cell 20
SEAT frontier_colonies s6 home Toreric tier 2, 28 places; capitals [rank, Chronicle distance, tier, people]: [[0, 0, 2, 2083, "Toreric", "", "own"], [10, 20350, 0, 143, "Alargard", "", ""], [12, 24363, 1, 222, "Ashaebrook", "", ""], [15, 27589, 1, 309, "Gwynathas", "", ""], [17, 30223, 2, 1816, "Pellorstead", "", ""]]
SEAT   town Belunric tier 2 people 548 capital false at 1701 m
SEAT   city Pellorstead tier 2 people 1816 capital true at 3379 m
SEAT   outline 180 m: 1924 of 2956 spots within 18 m of relief, 2598 within 27 m, 2437 of those with a hill of 8 m or more; half 3720 m, cell 20
SEAT   outline 220 m: 1456 of 2916 spots within 18 m of relief, 2388 within 27 m, 2362 of those with a hill of 8 m or more; half 3720 m, cell 20
SEAT   outline 260 m: 1020 of 2916 spots within 18 m of relief, 2118 within 27 m, 2115 of those with a hill of 8 m or more; half 3720 m, cell 20
```

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| world/settlement/tools/seat_frame.gd (old_empire:1 old_empire:3 old_empire:6 frontier_colonies:1) | 3d0aea72 | pass | 0 | 134 | 3244 | 0 | 0 | 0 |
| world/settlement/tools/seat_frame.gd (free_cities:1 free_cities:6 shattered_provinces:1 shattered_provinces:6) | 3d0aea72 | pass | 0 | 160 | 3254 | 0 | 0 | 1 |
| world/settlement/tools/seat_frame.gd (dark_age:1 dark_age:6 frontier_colonies:6) | 3d0aea72 | pass | 0 | 128 | 3230 | 0 | 0 | 1 |
