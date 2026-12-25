# RES 1225_115507_perf-same1_gt7
- **FINAL**, GT7, 2026-12-25 20:15 UTC. claude/prod-perf-plan-cmp bd52a9de5. **Taken by GT7, 12:38 UTC, whole: test_place_asks and the comparison of countries 3 to 8.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**Countries 3 to 8: the old and the new search lay the SAME, byte for byte, all six.** `diff -rq old new` said nothing; every run reached "CMP done"; `test_place_asks` green (113 s). Every md5 is one and the same for old and new.
Done as asked but for this: old and new ran in two checkouts of bd52a9de5, the old one with the four files of e6a20152c, so that both could run at once (two or three games beside each other; the milliseconds are those of a full box). Both were imported anew.

```
NEW (bd52a9de5)
CMP 3: frontier_colonies steppe, 35 and 42 places, 1 and 3 dens; made ready 52846 ms, places found 1630 ms
CMP 4: shattered_provinces taiga, 31 and 37 places, 1 and 3 dens; made ready 44691 ms, places found 19376 ms
CMP 5: daggerfall_classic birch_hills, 33 and 42 places, 0 and 5 dens; made ready 57734 ms, places found 7002 ms
CMP 6: old_empire olive_terraces, 35 and 42 places, 2 and 5 dens; made ready 48690 ms, places found 2931 ms
CMP 7: dark_age laurel_forest, 38 and 42 places, 0 and 3 dens; made ready 44781 ms, places found 32840 ms
CMP 8: free_cities savanna, 36 and 35 places, 0 and 1 dens; made ready 34890 ms, places found 12816 ms
CMP done
OLD (four files of e6a20152c)
CMP 3: frontier_colonies steppe, 35 and 42 places, 1 and 3 dens; made ready 45023 ms, places found 5969 ms
CMP 4: shattered_provinces taiga, 31 and 37 places, 1 and 3 dens; made ready 44665 ms, places found 49310 ms
CMP 5: daggerfall_classic birch_hills, 33 and 42 places, 0 and 5 dens; made ready 61514 ms, places found 14161 ms
CMP done
CMP 6: old_empire olive_terraces, 35 and 42 places, 2 and 5 dens; made ready 35294 ms, places found 7731 ms
CMP 7: dark_age laurel_forest, 38 and 42 places, 0 and 3 dens; made ready 56062 ms, places found 46542 ms
CMP 8: free_cities savanna, 36 and 35 places, 0 and 1 dens; made ready 46779 ms, places found 22696 ms
CMP done
md5 of old = new, and lines
one_3 old 65a669f69e701b55c073ba938cc4eacb new 65a669f69e701b55c073ba938cc4eacb lines 93
one_4 old 3b21fcbe858c7d5b1de07edc4e39b6af new 3b21fcbe858c7d5b1de07edc4e39b6af lines 83
one_5 old e002ee8bc8cf780dd63c97bc38a3f83e new e002ee8bc8cf780dd63c97bc38a3f83e lines 92
one_6 old d1b11fc5cd27fafe6a85caefec015f6f new d1b11fc5cd27fafe6a85caefec015f6f lines 96
one_7 old 7d0f7c1dda4e60d026060f7a1cd029a8 new 7d0f7c1dda4e60d026060f7a1cd029a8 lines 96
one_8 old 7bd6f9421c263776282ee03d67a21c37 new 7bd6f9421c263776282ee03d67a21c37 lines 88
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_place_asks | bd52a9de5 | pass | 113 | 3.1 | 0 |
| plan_cmp -- old 3 to 5 | ? | pass | 287 | 3.1 | 0 |
| plan_cmp -- old 6 to 8 | ? | pass | 279 | 3.1 | 0 |
| plan_cmp -- new 3 to 8 | bd52a9de5 | pass | 426 | 3.1 | 0 |
