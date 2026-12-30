# Result 1230_190032_worldgen_gt4 (final)
- branch: claude/prod-worldgen-five-try6; run on 3791fd3b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

**No. In none of the twenty plans does a road of number 2 or 3 lie in the river off its bridges.** 0 WET lines, 0 lines of the validator, 0 SCRIPT ERROR; ten journeys done of each.

- What was looked at: number 2, 372 roads and 20 bridges over the ten; number 3, 370 roads and 21 bridges. Each plan has 1 to 3 bridges, so there was a river to fall into in all of them.
- The same check does find one where it is: number 5 of try4, dark_age:3, road_99 (1230_180823).
- Its bound: it looks at the roads' points, not at the ground between two of them.

Number 2, whole:
```
SURVEY old_empire:1:2 stats { "lands_fit": 13, "biomes_patched": 1, "hamlets": 4, "roads": 34, "bridges": 2, "sites": 12, "biomes": 9 }
SURVEY old_empire:1:2 done 4 facts
SURVEY old_empire:2:2 stats { "lands_fit": 12, "hamlets": 4, "roads": 40, "bridges": 2, "sites": 12, "biomes": 9 }
SURVEY old_empire:2:2 done 4 facts
SURVEY free_cities:1:2 stats { "lands_fit": 6, "biomes_patched": 3, "lands_worn": 1, "hamlets": 4, "roads": 28, "bridges": 2, "sites": 6, "biomes": 7 }
SURVEY free_cities:1:2 done 4 facts
SURVEY free_cities:2:2 stats { "lands_fit": 6, "hamlets": 4, "roads": 26, "bridges": 1, "sites": 6, "biomes": 7 }
SURVEY free_cities:2:2 done 4 facts
SURVEY frontier_colonies:1:2 stats { "lands_fit": 12, "biomes_patched": 4, "hamlets": 4, "roads": 40, "bridges": 3, "sites": 14, "biomes": 9 }
SURVEY frontier_colonies:1:2 done 4 facts
SURVEY frontier_colonies:2:2 stats { "lands_fit": 11, "hamlets": 4, "roads": 39, "bridges": 1, "sites": 14, "biomes": 9 }
SURVEY frontier_colonies:2:2 done 4 facts
SURVEY dark_age:1:2 stats { "lands_fit": 8, "overlays": 1, "hamlets": 4, "roads": 49, "bridges": 3, "sites": 18, "biomes": 8 }
SURVEY dark_age:1:2 done 4 facts
SURVEY dark_age:2:2 stats { "lands_fit": 9, "overlays": 1, "hamlets": 4, "roads": 43, "bridges": 1, "sites": 18, "biomes": 9 }
SURVEY dark_age:2:2 done 4 facts
SURVEY shattered_provinces:1:2 stats { "lands_fit": 12, "hamlets": 4, "roads": 36, "bridges": 3, "sites": 12, "biomes": 9 }
SURVEY shattered_provinces:1:2 done 4 facts
SURVEY shattered_provinces:3:2 stats { "lands_fit": 15, "hamlets": 4, "roads": 37, "bridges": 2, "sites": 12, "biomes": 8 }
SURVEY shattered_provinces:3:2 done 4 facts
```

Number 3, whole:
```
SURVEY old_empire:1:3 stats { "lands_fit": 13, "biomes_patched": 1, "hamlets": 4, "roads": 33, "bridges": 2, "sites": 12, "biomes": 9 }
SURVEY old_empire:1:3 done 4 facts
SURVEY old_empire:2:3 stats { "lands_fit": 12, "hamlets": 4, "roads": 39, "bridges": 2, "sites": 12, "biomes": 9 }
SURVEY old_empire:2:3 done 4 facts
SURVEY free_cities:1:3 stats { "lands_fit": 6, "biomes_patched": 3, "lands_worn": 1, "hamlets": 4, "roads": 28, "bridges": 2, "sites": 6, "biomes": 7 }
SURVEY free_cities:1:3 done 4 facts
SURVEY free_cities:2:3 stats { "lands_fit": 6, "hamlets": 4, "roads": 24, "bridges": 1, "sites": 6, "biomes": 7 }
SURVEY free_cities:2:3 done 4 facts
SURVEY frontier_colonies:1:3 stats { "lands_fit": 12, "biomes_patched": 4, "hamlets": 4, "roads": 41, "bridges": 3, "sites": 14, "biomes": 9 }
SURVEY frontier_colonies:1:3 done 4 facts
SURVEY frontier_colonies:2:3 stats { "lands_fit": 11, "hamlets": 4, "roads": 38, "bridges": 1, "sites": 14, "biomes": 9 }
SURVEY frontier_colonies:2:3 done 4 facts
SURVEY dark_age:1:3 stats { "lands_fit": 8, "overlays": 1, "hamlets": 4, "roads": 49, "bridges": 3, "sites": 18, "biomes": 8 }
SURVEY dark_age:1:3 done 4 facts
SURVEY dark_age:2:3 stats { "lands_fit": 9, "overlays": 1, "hamlets": 4, "roads": 46, "bridges": 2, "sites": 18, "biomes": 9 }
SURVEY dark_age:2:3 done 4 facts
SURVEY shattered_provinces:1:3 stats { "lands_fit": 12, "hamlets": 4, "roads": 35, "bridges": 3, "sites": 12, "biomes": 9 }
SURVEY shattered_provinces:1:3 done 4 facts
SURVEY shattered_provinces:3:3 stats { "lands_fit": 15, "hamlets": 4, "roads": 37, "bridges": 2, "sites": 12, "biomes": 8 }
SURVEY shattered_provinces:3:3 done 4 facts
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey number 2 | old_empire:1:2 old_empire:2:2 free_cities:1:2 free_cities:2:2 frontier_colonies:1:2 frontier_colonies:2:2 dark_age:1:2 dark_age:2:2 shattered_provinces:1:2 shattered_provinces:3:2 | PASS | 255 | 3.2 | 0 | - | 3791fd3b |
| zz_survey number 3 | old_empire:1:3 old_empire:2:3 free_cities:1:3 free_cities:2:3 frontier_colonies:1:3 frontier_colonies:2:3 dark_age:1:3 dark_age:2:3 shattered_provinces:1:3 shattered_provinces:3:3 | PASS | 261 | 3.2 | 0 | - | 3791fd3b |
