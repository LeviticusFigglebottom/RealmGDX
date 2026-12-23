# Result 1223_140704_worldgen (part, 19 to come, 14:09 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 6c4a625e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

1 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| land_lint | PASS | 4 | 0 | 1 |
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
