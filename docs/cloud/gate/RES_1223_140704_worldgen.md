# Result 1223_140704_worldgen (part, 17 to come, 14:11 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 6c4a625e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**theme_lint: 8 findings groups in 6 files, the same files as on 83245ec2, none new by this commit:** `nature/plant_meshes.gd` (9 "dwarf", 2 "iron", 5 colours), `nature/cave_plants.gd` 16 to 27 (9 colours), `foliage/voxel_flora_bank.gd:47` ("witch"), `grammar/valley_site_plan.gd` (one "barrow" over its baseline), `region_biome_look.gd` 186 and 249, `region_pager.gd` 3091 and 3120. land_lint is green.

3 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| land_lint | PASS | 4 | 0 | 1 |
| op_lint | PASS | 83 | 1.2 | 0 |
| test_settlement_people | PASS | 75 | 1.9 | 3 |
| theme_lint | **red** | 5 | 0.0 | 2 |

theme_lint:
```
ERROR   T01 game/world/nature/plant_meshes.gd:225: rule 'iron' (2 rule findings, baseline 0). a fantasy rule (coin, metal, feudal rank, wheel...) in code: make it a theme data entry read through ThemeData.table() (game/themes/theme_data.gd), or key the code off a neutral role id. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:1000: rule 'iron' (2 rule findings, baseline 0). a fantasy rule (coin, metal, feudal rank, wheel...) in code: make it a theme data entry read through ThemeData.table() (game/themes/theme_data.gd), or key the code off a neutral role id. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:556: palette '#8a9a88' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:587: palette '#8a9a58' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:595: palette '#7a8a4a' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:691: palette '#a08a40' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/nature/plant_meshes.gd:732: palette '#a0ac8c' (5 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_biome_look.gd:186: palette 'Color(1.0, 0.0, 0.0, 0.0)' (10 palette findings, baseline 8). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_biome_look.gd:249: palette '#5a5048' (10 palette findings, baseline 8). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_pager.gd:3091: palette 'Color(1, 0, 0)' (5 palette findings, baseline 3). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
ERROR   T01 game/world/region/region_pager.gd:3120: palette 'Color(1.0 if on else 0.0, float(b.cover_)' (5 palette findings, baseline 3). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false positive (save key, compiled token): end the line with '# theme-lint: ok (<reason>)'
8 T01 errors, 0 T02 errors; 13074 findings in 215 files (baseline 13043)
```
