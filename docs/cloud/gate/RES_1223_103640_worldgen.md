# Result 1223_103640_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 8fc3b4b54; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Against 7c1422a0 (100935): much better, not yet green.** Lands that never come: six over all sizes before, now only lakeland (and fen in huge). Medium 7 red rows (was 11), huge 5 (was 8). Huge now has more lands than medium: temperate and warm 7 to 9, hot 5 to 9 (7 wanted).
**Left:** frozen and cold worlds are still nearly the same set for every seed (2 to 4 sets in 40, 5 wanted by this commit's test); medium stays at 6 lands in temperate and warm and 4 to 6 in hot (7 wanted); smallest pieces 0.08 km2 (birch_hills, medium temperate, seed 31) and 0.09 (pine_upland, huge temperate, seed 25), 0.1 wanted. A world takes 0.8 to 1.0 s here with other jobs beside.

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands_fields_6_medium_huge | PASS | 163 | - | 4 |
| test_region_lands_seeds_40_huge | **red** | 255 | - | 4 |
| test_region_lands_seeds_40_medium | **red** | 264 | - | 4 |

test_region_lands_seeds_40_huge:
```
FAIL huge frozen: worlds differ (3 sets in 40)
FAIL huge cold: worlds differ (4 sets in 40)
FAIL huge hot: 5 lands and more (7 wanted)
FAIL every land that needs no coast comes somewhere; never: ["fen", "lakeland"]
FAIL the smallest land's whole piece is 0.09 km2 (pine_upland in huge temperate seed 25)
SUMMARY 5 FAILED (200 worlds)
```

test_region_lands_seeds_40_medium:
```
FAIL medium frozen: worlds differ (2 sets in 40)
FAIL medium cold: worlds differ (3 sets in 40)
FAIL medium temperate: 6 lands and more (7 wanted)
FAIL medium warm: 6 lands and more (7 wanted)
FAIL medium hot: 4 lands and more (7 wanted)
FAIL every land that needs no coast comes somewhere; never: ["lakeland"]
FAIL the smallest land's whole piece is 0.08 km2 (birch_hills in medium temperate seed 31)
SUMMARY 7 FAILED (200 worlds)
```

test_region_lands_fields_6_medium_huge, all L, T, W, Q and S lines:
```
Q medium frozen { "height": [52.16, 168.52, 266.16, 397.36, 612.7, 792.98], "warmth": [-20.29, -17.47, -15.32, -13.77, -11.68, -10.29], "rain": [0.18, 0.42, 0.58, 0.69, 0.9, 1.0], "to water": [10.15, 228.76, 472.59, 722.67, 1069.07, 1306.8] }
S medium frozen alpine [27, 30, 19, 32, 25, 28]
S medium frozen ashlands [0, 0, 0, 0, 0, 0]
S medium frozen badlands [0, 0, 0, 0, 0, 0]
S medium frozen birch_hills [0, 0, 0, 0, 0, 0]
S medium frozen blossom_vale [0, 0, 0, 0, 0, 0]
S medium frozen cactus_scrub [0, 0, 0, 0, 0, 0]
S medium frozen chalk_downs [0, 0, 0, 0, 0, 0]
S medium frozen crystal_barrens [33, 33, 99, 23, 98, 66]
S medium frozen deepwood [0, 0, 0, 0, 0, 0]
S medium frozen desert_dunes [0, 0, 0, 0, 0, 0]
S medium frozen fen [0, 0, 0, 0, 0, 0]
S medium frozen fungal_forest [0, 0, 0, 0, 0, 0]
S medium frozen glacier [78, 86, 67, 86, 66, 87]
S medium frozen highland_moor [0, 0, 0, 0, 0, 0]
S medium frozen jungle [0, 0, 0, 0, 0, 0]
S medium frozen karst [0, 0, 0, 0, 0, 0]
S medium frozen lakeland [0, 0, 0, 0, 0, 0]
S medium frozen laurel_forest [0, 0, 0, 0, 0, 0]
S medium frozen mixed_forest [0, 0, 0, 0, 0, 0]
S medium frozen necropolis_plain [0, 0, 0, 0, 0, 0]
S medium frozen obsidian_fields [0, 0, 0, 0, 0, 0]
S medium frozen olive_terraces [0, 0, 0, 0, 0, 0]
S medium frozen pine_upland [0, 0, 0, 0, 0, 0]
S medium frozen redrock_canyon [0, 0, 0, 0, 0, 0]
S medium frozen savanna [0, 0, 0, 0, 0, 0]
S medium frozen steppe [0, 0, 0, 0, 0, 0]
S medium frozen taiga [0, 0, 0, 0, 0, 0]
S medium frozen temperate_meadow [0, 0, 0, 0, 0, 0]
S medium frozen tundra [76, 76, 74, 77, 77, 79]
S medium frozen witchwood [0, 0, 0, 0, 0, 0]
Q medium cold { "height": [52.16, 168.52, 266.16, 397.36, 612.7, 792.98], "warmth": [-10.29, -7.47, -5.32, -3.77, -1.68, -0.29], "rain": [0.23, 0.47, 0.63, 0.74, 0.95, 1.0], "to water": [10.15, 228.76, 472.59, 722.67, 1069.07, 1306.8] }
S medium cold alpine [27, 34, 33, 38, 35, 37]
S medium cold ashlands [0, 0, 0, 0, 0, 0]
S medium cold badlands [0, 0, 0, 0, 0, 0]
S medium cold birch_hills [0, 0, 0, 0, 0, 0]
S medium cold blossom_vale [0, 0, 0, 0, 0, 0]
S medium cold cactus_scrub [0, 0, 0, 0, 0, 0]
S medium cold chalk_downs [0, 0, 0, 0, 0, 0]
S medium cold crystal_barrens [16, 21, 96, 13, 99, 59]
S medium cold deepwood [0, 0, 0, 0, 0, 0]
S medium cold desert_dunes [0, 0, 0, 0, 0, 0]
S medium cold fen [4, 7, 0, 3, 0, 0]
S medium cold fungal_forest [0, 0, 0, 0, 0, 0]
S medium cold glacier [67, 75, 72, 75, 69, 82]
S medium cold highland_moor [0, 0, 0, 0, 0, 0]
S medium cold jungle [0, 0, 0, 0, 0, 0]
S medium cold karst [0, 0, 0, 0, 0, 0]
S medium cold lakeland [2, 4, 0, 4, 0, 1]
S medium cold laurel_forest [0, 0, 0, 0, 0, 0]
S medium cold mixed_forest [0, 0, 0, 0, 0, 0]
S medium cold necropolis_plain [0, 0, 3, 0, 2, 0]
S medium cold obsidian_fields [0, 0, 0, 0, 0, 0]
S medium cold olive_terraces [0, 0, 0, 0, 0, 0]
S medium cold pine_upland [0, 0, 0, 0, 0, 0]
S medium cold redrock_canyon [0, 0, 0, 0, 0, 0]
S medium cold savanna [0, 0, 0, 0, 0, 0]
S medium cold steppe [0, 0, 0, 0, 0, 0]
S medium cold taiga [45, 46, 60, 52, 43, 55]
S medium cold temperate_meadow [0, 0, 0, 0, 0, 0]
S medium cold tundra [49, 42, 47, 43, 58, 59]
S medium cold witchwood [0, 0, 0, 0, 0, 0]
Q medium temperate { "height": [52.16, 168.52, 266.16, 397.36, 612.7, 792.98], "warmth": [2.71, 5.53, 7.68, 9.23, 11.32, 12.71], "rain": [0.31, 0.55, 0.71, 0.82, 1.0, 1.0], "to water": [10.15, 228.76, 472.59, 722.67, 1069.07, 1306.8] }
S medium temperate alpine [14, 22, 29, 25, 28, 26]
S medium temperate ashlands [2, 2, 74, 3, 88, 38]
S medium temperate badlands [0, 0, 0, 0, 8, 0]
S medium temperate birch_hills [28, 30, 74, 18, 59, 59]
S medium temperate blossom_vale [18, 12, 23, 20, 9, 12]
S medium temperate cactus_scrub [0, 0, 0, 0, 0, 0]
S medium temperate chalk_downs [0, 0, 40, 2, 36, 16]
S medium temperate crystal_barrens [6, 3, 81, 3, 97, 44]
S medium temperate deepwood [68, 62, 8, 59, 0, 30]
S medium temperate desert_dunes [0, 0, 0, 0, 0, 0]
S medium temperate fen [13, 11, 0, 8, 0, 4]
S medium temperate fungal_forest [59, 58, 8, 49, 0, 29]
S medium temperate glacier [0, 0, 0, 0, 0, 0]
S medium temperate highland_moor [45, 55, 31, 61, 17, 63]
S medium temperate jungle [0, 0, 0, 0, 0, 0]
S medium temperate karst [33, 32, 25, 39, 13, 26]
S medium temperate lakeland [6, 6, 3, 6, 0, 6]
S medium temperate laurel_forest [0, 0, 0, 0, 0, 0]
S medium temperate mixed_forest [50, 39, 38, 53, 21, 54]
S medium temperate necropolis_plain [4, 1, 76, 3, 95, 42]
S medium temperate obsidian_fields [0, 0, 49, 0, 72, 5]
S medium temperate olive_terraces [0, 0, 0, 0, 0, 0]
S medium temperate pine_upland [35, 42, 60, 40, 59, 58]
S medium temperate redrock_canyon [0, 0, 0, 0, 0, 0]
S medium temperate savanna [0, 0, 0, 0, 0, 0]
S medium temperate steppe [0, 0, 38, 0, 51, 1]
S medium temperate taiga [4, 3, 5, 1, 9, 6]
S medium temperate temperate_meadow [6, 1, 21, 6, 7, 11]
S medium temperate tundra [0, 0, 0, 0, 0, 0]
S medium temperate witchwood [60, 55, 62, 69, 42, 76]
Q medium warm { "height": [52.16, 168.52, 266.16, 397.36, 612.7, 792.98], "warmth": [11.71, 14.53, 16.68, 18.23, 20.32, 21.71], "rain": [0.23, 0.47, 0.63, 0.74, 0.95, 1.0], "to water": [10.15, 228.76, 472.59, 722.67, 1069.07, 1306.8] }
S medium warm alpine [0, 0, 0, 0, 0, 0]
S medium warm ashlands [13, 19, 95, 12, 99, 59]
S medium warm badlands [0, 0, 19, 0, 30, 0]
S medium warm birch_hills [0, 0, 0, 0, 0, 0]
S medium warm blossom_vale [11, 4, 3, 13, 1, 16]
S medium warm cactus_scrub [0, 0, 0, 0, 2, 0]
S medium warm chalk_downs [0, 0, 2, 0, 7, 2]
S medium warm crystal_barrens [16, 21, 96, 13, 99, 59]
S medium warm deepwood [8, 6, 0, 11, 0, 4]
S medium warm desert_dunes [0, 0, 0, 0, 0, 0]
S medium warm fen [0, 0, 0, 0, 0, 0]
S medium warm fungal_forest [69, 67, 1, 72, 0, 31]
S medium warm glacier [0, 0, 0, 0, 0, 0]
S medium warm highland_moor [0, 0, 0, 0, 0, 0]
S medium warm jungle [0, 0, 0, 0, 0, 0]
S medium warm karst [95, 99, 46, 100, 18, 92]
S medium warm lakeland [0, 0, 0, 0, 0, 0]
S medium warm laurel_forest [83, 79, 13, 81, 0, 40]
S medium warm mixed_forest [1, 0, 0, 1, 0, 2]
S medium warm necropolis_plain [12, 18, 82, 9, 88, 53]
S medium warm obsidian_fields [4, 1, 75, 1, 96, 33]
S medium warm olive_terraces [9, 13, 69, 13, 55, 40]
S medium warm pine_upland [0, 0, 0, 0, 0, 0]
S medium warm redrock_canyon [0, 0, 26, 0, 29, 1]
S medium warm savanna [2, 0, 17, 5, 11, 9]
S medium warm steppe [0, 0, 30, 0, 44, 4]
S medium warm taiga [0, 0, 0, 0, 0, 0]
S medium warm temperate_meadow [0, 0, 0, 0, 0, 0]
S medium warm tundra [0, 0, 0, 0, 0, 0]
S medium warm witchwood [0, 0, 0, 0, 0, 0]
Q medium hot { "height": [52.16, 168.52, 266.16, 397.36, 612.7, 792.98], "warmth": [20.71, 23.53, 25.68, 27.23, 29.32, 30.71], "rain": [0.18, 0.42, 0.58, 0.69, 0.9, 1.0], "to water": [10.15, 228.76, 472.59, 722.67, 1069.07, 1306.8] }
S medium hot alpine [0, 0, 0, 0, 0, 0]
S medium hot ashlands [19, 27, 59, 11, 68, 48]
S medium hot badlands [0, 0, 6, 0, 15, 1]
S medium hot birch_hills [0, 0, 0, 0, 0, 0]
S medium hot blossom_vale [0, 0, 0, 0, 0, 0]
S medium hot cactus_scrub [0, 0, 31, 0, 48, 1]
S medium hot chalk_downs [0, 0, 0, 0, 0, 0]
S medium hot crystal_barrens [29, 33, 84, 17, 90, 58]
S medium hot deepwood [0, 0, 0, 0, 0, 0]
S medium hot desert_dunes [0, 0, 0, 0, 5, 0]
S medium hot fen [0, 0, 0, 0, 0, 0]
S medium hot fungal_forest [0, 0, 0, 0, 0, 1]
S medium hot glacier [0, 0, 0, 0, 0, 0]
S medium hot highland_moor [0, 0, 0, 0, 0, 0]
S medium hot jungle [69, 65, 1, 77, 1, 32]
S medium hot karst [74, 72, 23, 65, 5, 62]
S medium hot lakeland [0, 0, 0, 0, 0, 0]
S medium hot laurel_forest [9, 12, 0, 14, 1, 10]
S medium hot mixed_forest [0, 0, 0, 0, 0, 0]
S medium hot necropolis_plain [0, 0, 0, 0, 0, 0]
S medium hot obsidian_fields [8, 5, 84, 6, 98, 49]
S medium hot olive_terraces [4, 2, 3, 1, 6, 4]
S medium hot pine_upland [0, 0, 0, 0, 0, 0]
S medium hot redrock_canyon [0, 0, 19, 0, 28, 3]
S medium hot savanna [51, 49, 80, 54, 67, 80]
S medium hot steppe [0, 0, 0, 0, 0, 0]
S medium hot taiga [0, 0, 0, 0, 0, 0]
S medium hot temperate_meadow [0, 0, 0, 0, 0, 0]
S medium hot tundra [0, 0, 0, 0, 0, 0]
S medium hot witchwood [0, 0, 0, 0, 0, 0]
Q huge frozen { "height": [55.06, 220.74, 347.88, 465.14, 678.98, 834.05], "warmth": [-21.37, -18.14, -15.72, -13.66, -11.13, -9.49], "rain": [0.18, 0.42, 0.57, 0.71, 0.9, 1.0], "to water": [18.35, 322.05, 667.89, 1019.27, 1466.8, 1860.92] }
S huge frozen alpine [37, 39, 27, 40, 30, 34]
S huge frozen ashlands [0, 0, 0, 0, 0, 0]
S huge frozen badlands [0, 0, 0, 0, 0, 0]
S huge frozen birch_hills [0, 0, 0, 0, 0, 0]
S huge frozen blossom_vale [0, 0, 0, 0, 0, 0]
S huge frozen cactus_scrub [0, 0, 0, 0, 0, 0]
S huge frozen chalk_downs [0, 0, 0, 0, 0, 0]
S huge frozen crystal_barrens [32, 42, 95, 34, 96, 69]
S huge frozen deepwood [0, 0, 0, 0, 0, 0]
S huge frozen desert_dunes [0, 0, 0, 0, 0, 0]
S huge frozen fen [0, 0, 0, 0, 0, 0]
S huge frozen fungal_forest [0, 0, 0, 0, 0, 0]
S huge frozen glacier [87, 87, 72, 90, 70, 91]
S huge frozen highland_moor [0, 0, 0, 0, 0, 0]
S huge frozen jungle [0, 0, 0, 0, 0, 0]
S huge frozen karst [0, 0, 0, 0, 0, 0]
S huge frozen lakeland [0, 0, 0, 0, 0, 0]
S huge frozen laurel_forest [0, 0, 0, 0, 0, 0]
S huge frozen mixed_forest [0, 0, 0, 0, 0, 0]
S huge frozen necropolis_plain [0, 0, 0, 0, 0, 0]
S huge frozen obsidian_fields [0, 0, 0, 0, 0, 0]
S huge frozen olive_terraces [0, 0, 0, 0, 0, 0]
S huge frozen pine_upland [0, 0, 0, 0, 0, 0]
S huge frozen redrock_canyon [0, 0, 0, 0, 0, 0]
S huge frozen savanna [0, 0, 0, 0, 0, 0]
S huge frozen steppe [0, 0, 0, 0, 0, 0]
S huge frozen taiga [0, 0, 0, 0, 0, 0]
S huge frozen temperate_meadow [0, 0, 0, 0, 0, 0]
S huge frozen tundra [67, 65, 70, 63, 66, 63]
S huge frozen witchwood [0, 0, 0, 0, 0, 0]
Q huge cold { "height": [55.06, 220.74, 347.88, 465.14, 678.98, 834.05], "warmth": [-11.37, -8.14, -5.72, -3.66, -1.13, 0.51], "rain": [0.23, 0.47, 0.62, 0.76, 0.95, 1.0], "to water": [18.35, 322.05, 667.89, 1019.27, 1466.8, 1860.92] }
S huge cold alpine [44, 46, 43, 50, 46, 52]
S huge cold ashlands [0, 0, 0, 0, 0, 0]
S huge cold badlands [0, 0, 0, 0, 0, 0]
S huge cold birch_hills [0, 0, 0, 0, 0, 0]
S huge cold blossom_vale [0, 0, 0, 0, 0, 0]
S huge cold cactus_scrub [0, 0, 0, 0, 0, 0]
S huge cold chalk_downs [0, 0, 0, 0, 0, 0]
S huge cold crystal_barrens [20, 29, 92, 26, 97, 64]
S huge cold deepwood [0, 0, 0, 0, 0, 0]
S huge cold desert_dunes [0, 0, 0, 0, 0, 0]
S huge cold fen [0, 0, 0, 2, 0, 0]
S huge cold fungal_forest [0, 0, 0, 0, 0, 0]
S huge cold glacier [74, 77, 72, 77, 70, 81]
S huge cold highland_moor [0, 0, 0, 0, 0, 0]
S huge cold jungle [0, 0, 0, 0, 0, 0]
S huge cold karst [0, 0, 0, 0, 0, 0]
S huge cold lakeland [2, 2, 0, 3, 0, 0]
S huge cold laurel_forest [0, 0, 0, 0, 0, 0]
S huge cold mixed_forest [0, 0, 0, 0, 0, 0]
S huge cold necropolis_plain [0, 1, 4, 1, 1, 3]
S huge cold obsidian_fields [0, 0, 0, 0, 0, 0]
S huge cold olive_terraces [0, 0, 0, 0, 0, 0]
S huge cold pine_upland [0, 0, 0, 0, 0, 0]
S huge cold redrock_canyon [0, 0, 0, 0, 0, 0]
S huge cold savanna [0, 0, 0, 0, 0, 0]
S huge cold steppe [0, 0, 0, 0, 0, 0]
S huge cold taiga [36, 42, 47, 39, 41, 45]
S huge cold temperate_meadow [0, 0, 0, 0, 0, 0]
S huge cold tundra [35, 43, 43, 35, 41, 39]
S huge cold witchwood [0, 0, 0, 0, 0, 0]
Q huge temperate { "height": [55.06, 220.74, 347.88, 465.14, 678.98, 834.05], "warmth": [1.63, 4.86, 7.28, 9.34, 11.87, 13.51], "rain": [0.31, 0.55, 0.7, 0.84, 1.0, 1.0], "to water": [18.35, 322.05, 667.89, 1019.27, 1466.8, 1860.92] }
S huge temperate alpine [26, 25, 35, 33, 36, 35]
S huge temperate ashlands [1, 10, 65, 11, 76, 33]
S huge temperate badlands [0, 0, 5, 0, 6, 0]
S huge temperate birch_hills [19, 28, 56, 20, 55, 47]
S huge temperate blossom_vale [16, 13, 16, 13, 15, 18]
S huge temperate cactus_scrub [0, 0, 0, 0, 0, 0]
S huge temperate chalk_downs [0, 0, 32, 1, 23, 13]
S huge temperate crystal_barrens [5, 15, 75, 13, 90, 41]
S huge temperate deepwood [58, 49, 8, 47, 4, 20]
S huge temperate desert_dunes [0, 0, 0, 0, 0, 0]
S huge temperate fen [5, 5, 0, 6, 0, 0]
S huge temperate fungal_forest [49, 40, 8, 43, 4, 18]
S huge temperate glacier [0, 0, 0, 0, 0, 0]
S huge temperate highland_moor [43, 57, 33, 59, 21, 58]
S huge temperate jungle [0, 0, 0, 0, 0, 0]
S huge temperate karst [27, 28, 23, 29, 23, 29]
S huge temperate lakeland [4, 4, 1, 4, 1, 2]
S huge temperate laurel_forest [0, 0, 0, 0, 0, 0]
S huge temperate mixed_forest [34, 31, 29, 35, 23, 36]
S huge temperate necropolis_plain [2, 12, 69, 10, 82, 37]
S huge temperate obsidian_fields [0, 3, 49, 1, 56, 9]
S huge temperate olive_terraces [0, 0, 0, 0, 0, 0]
S huge temperate pine_upland [30, 44, 62, 32, 52, 52]
S huge temperate redrock_canyon [0, 0, 0, 0, 0, 0]
S huge temperate savanna [0, 0, 0, 0, 0, 0]
S huge temperate steppe [0, 0, 34, 0, 43, 2]
S huge temperate taiga [6, 6, 10, 4, 12, 11]
S huge temperate temperate_meadow [11, 6, 12, 4, 8, 10]
S huge temperate tundra [0, 0, 0, 0, 0, 0]
S huge temperate witchwood [43, 50, 49, 48, 45, 54]
Q huge warm { "height": [55.06, 220.74, 347.88, 465.14, 678.98, 834.05], "warmth": [10.63, 13.86, 16.28, 18.34, 20.87, 22.51], "rain": [0.23, 0.47, 0.62, 0.76, 0.95, 1.0], "to water": [18.35, 322.05, 667.89, 1019.27, 1466.8, 1860.92] }
S huge warm alpine [0, 0, 0, 0, 0, 0]
S huge warm ashlands [18, 27, 90, 24, 97, 63]
S huge warm badlands [0, 0, 18, 0, 25, 0]
S huge warm birch_hills [0, 0, 0, 0, 0, 0]
S huge warm blossom_vale [6, 6, 2, 7, 0, 11]
S huge warm cactus_scrub [0, 0, 6, 0, 1, 0]
S huge warm chalk_downs [0, 1, 2, 0, 3, 4]
S huge warm crystal_barrens [20, 29, 92, 26, 97, 64]
S huge warm deepwood [6, 5, 0, 8, 0, 3]
S huge warm desert_dunes [0, 0, 0, 0, 0, 0]
S huge warm fen [0, 0, 0, 0, 0, 0]
S huge warm fungal_forest [60, 50, 1, 54, 0, 24]
S huge warm glacier [0, 0, 0, 0, 0, 0]
S huge warm highland_moor [0, 0, 0, 0, 0, 1]
S huge warm jungle [0, 2, 0, 2, 0, 0]
S huge warm karst [97, 91, 43, 97, 32, 84]
S huge warm lakeland [0, 0, 0, 0, 0, 0]
S huge warm laurel_forest [75, 68, 16, 65, 5, 30]
S huge warm mixed_forest [1, 1, 0, 1, 0, 4]
S huge warm necropolis_plain [10, 20, 66, 16, 78, 49]
S huge warm obsidian_fields [3, 12, 68, 10, 83, 32]
S huge warm olive_terraces [14, 17, 53, 17, 49, 40]
S huge warm pine_upland [0, 1, 0, 0, 0, 1]
S huge warm redrock_canyon [0, 0, 27, 0, 34, 1]
S huge warm savanna [10, 9, 17, 9, 21, 15]
S huge warm steppe [1, 1, 33, 0, 44, 7]
S huge warm taiga [0, 0, 0, 0, 0, 0]
S huge warm temperate_meadow [0, 0, 0, 0, 0, 0]
S huge warm tundra [0, 0, 0, 0, 0, 0]
S huge warm witchwood [1, 0, 0, 0, 1, 1]
Q huge hot { "height": [55.06, 220.74, 347.88, 465.14, 678.98, 834.05], "warmth": [19.63, 22.86, 25.28, 27.34, 29.87, 31.51], "rain": [0.18, 0.42, 0.57, 0.71, 0.9, 1.0], "to water": [18.35, 322.05, 667.89, 1019.27, 1466.8, 1860.92] }
S huge hot alpine [0, 0, 0, 0, 0, 0]
S huge hot ashlands [19, 25, 61, 21, 63, 44]
S huge hot badlands [0, 0, 5, 0, 12, 0]
S huge hot birch_hills [0, 0, 0, 0, 0, 0]
S huge hot blossom_vale [0, 0, 0, 0, 0, 0]
S huge hot cactus_scrub [0, 0, 31, 0, 38, 1]
S huge hot chalk_downs [0, 0, 0, 0, 0, 0]
S huge hot crystal_barrens [24, 34, 78, 26, 80, 56]
S huge hot deepwood [0, 0, 0, 0, 0, 0]
S huge hot desert_dunes [0, 0, 0, 0, 1, 0]
S huge hot fen [0, 0, 0, 0, 0, 0]
S huge hot fungal_forest [0, 1, 0, 0, 0, 1]
S huge hot glacier [0, 0, 0, 0, 0, 0]
S huge hot highland_moor [0, 0, 0, 0, 0, 0]
S huge hot jungle [62, 53, 2, 61, 0, 25]
S huge hot karst [71, 70, 29, 66, 9, 57]
S huge hot lakeland [0, 0, 0, 0, 0, 0]
S huge hot laurel_forest [15, 11, 2, 18, 1, 11]
S huge hot mixed_forest [0, 0, 0, 0, 0, 0]
S huge hot necropolis_plain [0, 0, 0, 0, 1, 0]
S huge hot obsidian_fields [6, 18, 79, 16, 93, 52]
S huge hot olive_terraces [5, 6, 9, 3, 9, 9]
S huge hot pine_upland [0, 0, 0, 0, 0, 0]
S huge hot redrock_canyon [0, 0, 25, 0, 31, 2]
S huge hot savanna [46, 54, 79, 45, 73, 74]
S huge hot steppe [0, 0, 0, 0, 0, 0]
S huge hot taiga [0, 0, 0, 0, 0, 0]
S huge hot temperate_meadow [0, 0, 0, 0, 0, 0]
S huge hot tundra [0, 0, 0, 0, 0, 0]
S huge hot witchwood [0, 0, 0, 0, 0, 0]
```

test_region_lands_seeds_40_huge, all L, T, W, Q and S lines:
```
L huge    frozen    lands 4 to 6, mean 4.7; 3 different sets in 40; smallest whole piece 0.15 km2; in every one: ["alpine", "glacier", "temperate_meadow", "tundra"] (848 ms a world)
L         { "alpine": 40, "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3 }
L huge    cold      lands 5 to 7, mean 5.8; 4 different sets in 40; smallest whole piece 0.13 km2; in every one: ["alpine", "glacier", "taiga", "temperate_meadow", "tundra"] (778 ms a world)
L         { "alpine": 40, "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "skyshard_reach": 3, "necropolis_plain": 1 }
L huge    temperate lands 7 to 9, mean 7.3; 38 different sets in 40; smallest whole piece 0.09 km2; in every one: ["temperate_meadow"] (956 ms a world)
L         { "alpine": 32, "birch_hills": 27, "deepwood": 8, "karst": 16, "mixed_forest": 26, "pine_upland": 38, "temperate_meadow": 40, "witchwood": 9, "fungal_forest": 7, "highland_moor": 28, "steppe": 18, "ashlands": 9, "crystal_barrens": 7, "necropolis_plain": 9, "blossom_vale": 6, "chalk_downs": 4, "taiga": 3, "skyshard_reach": 3, "obsidian_fields": 1 }
L huge    warm      lands 7 to 9, mean 7.3; 36 different sets in 40; smallest whole piece 0.13 km2; in every one: ["karst", "temperate_meadow"] (854 ms a world)
L         { "ashlands": 16, "blossom_vale": 11, "deepwood": 3, "fungal_forest": 14, "karst": 40, "laurel_forest": 27, "olive_terraces": 38, "temperate_meadow": 40, "crystal_barrens": 10, "savanna": 20, "badlands": 14, "redrock_canyon": 17, "steppe": 27, "necropolis_plain": 5, "obsidian_fields": 4, "cactus_scrub": 2, "skyshard_reach": 3 }
L huge    hot       lands 5 to 9, mean 6.8; 31 different sets in 40; smallest whole piece 0.20 km2; in every one: ["savanna", "temperate_meadow"] (811 ms a world)
L         { "ashlands": 15, "jungle": 21, "karst": 38, "laurel_forest": 19, "savanna": 40, "temperate_meadow": 40, "obsidian_fields": 11, "olive_terraces": 24, "cactus_scrub": 25, "redrock_canyon": 20, "crystal_barrens": 9, "desert_dunes": 5, "badlands": 4, "skyshard_reach": 3 }
T alpine             frozen 40  cold 40  temperate 32  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 16  hot 15
T badlands           frozen 0  cold 0  temperate 0  warm 14  hot 4
T birch_hills        frozen 0  cold 0  temperate 27  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 6  warm 11  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 2  hot 25
T chalk_downs        frozen 0  cold 0  temperate 4  warm 0  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 7  warm 10  hot 9
T deepwood           frozen 0  cold 0  temperate 8  warm 3  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 5
T fen                frozen 0  cold 0  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 7  warm 14  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 28  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 21
T karst              frozen 0  cold 0  temperate 16  warm 40  hot 38
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 27  hot 19
T mixed_forest       frozen 0  cold 0  temperate 26  warm 0  hot 0
T necropolis_plain   frozen 0  cold 1  temperate 9  warm 5  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 1  warm 4  hot 11
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 24
T pine_upland        frozen 0  cold 0  temperate 38  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 17  hot 20
T savanna            frozen 0  cold 0  temperate 0  warm 20  hot 40
T steppe             frozen 0  cold 0  temperate 18  warm 27  hot 0
T taiga              frozen 0  cold 40  temperate 3  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
```

test_region_lands_seeds_40_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 4 to 5, mean 4.7; 2 different sets in 40; smallest whole piece 0.12 km2; in every one: ["alpine", "glacier", "temperate_meadow", "tundra"] (818 ms a world)
L         { "alpine": 40, "crystal_barrens": 26, "glacier": 40, "temperate_meadow": 40, "tundra": 40 }
L medium  cold      lands 5 to 6, mean 5.7; 3 different sets in 40; smallest whole piece 0.10 km2; in every one: ["glacier", "taiga", "temperate_meadow", "tundra"] (826 ms a world)
L         { "alpine": 39, "crystal_barrens": 26, "glacier": 40, "taiga": 40, "temperate_meadow": 40, "tundra": 40, "fen": 1 }
L medium  temperate lands 6 to 6, mean 6.0; 40 different sets in 40; smallest whole piece 0.08 km2; in every one: ["temperate_meadow"] (867 ms a world)
L         { "alpine": 15, "birch_hills": 26, "deepwood": 7, "mixed_forest": 23, "temperate_meadow": 40, "witchwood": 8, "fungal_forest": 5, "highland_moor": 26, "karst": 10, "pine_upland": 30, "steppe": 16, "necropolis_plain": 6, "ashlands": 7, "blossom_vale": 9, "crystal_barrens": 5, "badlands": 1, "chalk_downs": 5, "taiga": 1 }
L medium  warm      lands 6 to 6, mean 6.0; 32 different sets in 40; smallest whole piece 0.10 km2; in every one: ["temperate_meadow"] (1048 ms a world)
L         { "ashlands": 12, "blossom_vale": 10, "fungal_forest": 12, "karst": 39, "laurel_forest": 22, "temperate_meadow": 40, "necropolis_plain": 5, "olive_terraces": 38, "redrock_canyon": 9, "savanna": 11, "steppe": 21, "obsidian_fields": 4, "crystal_barrens": 5, "cactus_scrub": 2, "badlands": 9, "deepwood": 1 }
L medium  hot       lands 4 to 6, mean 5.6; 26 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna", "temperate_meadow"] (939 ms a world)
L         { "ashlands": 8, "jungle": 20, "karst": 32, "laurel_forest": 11, "savanna": 40, "temperate_meadow": 40, "cactus_scrub": 17, "redrock_canyon": 20, "obsidian_fields": 11, "badlands": 4, "crystal_barrens": 7, "olive_terraces": 8, "desert_dunes": 5 }
T alpine             frozen 40  cold 39  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 7  warm 12  hot 8
T badlands           frozen 0  cold 0  temperate 1  warm 9  hot 4
T birch_hills        frozen 0  cold 0  temperate 26  warm 0  hot 0
T blossom_vale       frozen 0  cold 0  temperate 9  warm 10  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 2  hot 17
T chalk_downs        frozen 0  cold 0  temperate 5  warm 0  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 5  warm 5  hot 7
T deepwood           frozen 0  cold 0  temperate 7  warm 1  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 5
T fen                frozen 0  cold 1  temperate 0  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 5  warm 12  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 0  temperate 26  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 0  hot 20
T karst              frozen 0  cold 0  temperate 10  warm 39  hot 32
T lakeland           frozen 0  cold 0  temperate 0  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 22  hot 11
T mixed_forest       frozen 0  cold 0  temperate 23  warm 0  hot 0
T necropolis_plain   frozen 0  cold 0  temperate 6  warm 5  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 4  hot 11
T olive_terraces     frozen 0  cold 0  temperate 0  warm 38  hot 8
T pine_upland        frozen 0  cold 0  temperate 30  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 9  hot 20
T savanna            frozen 0  cold 0  temperate 0  warm 11  hot 40
T steppe             frozen 0  cold 0  temperate 16  warm 21  hot 0
T taiga              frozen 0  cold 40  temperate 1  warm 0  hot 0
T temperate_meadow   frozen 40  cold 40  temperate 40  warm 40  hot 40
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 8  warm 0  hot 0
```
