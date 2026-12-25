# Result 1225_133004_perf-room3_gt3 (final, 13:54 UTC, by GT3)
- branch: claude/prod-perf-room-cmp @ 474d4878c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Countries 13 to 19: old and new search lay the SAME, byte for byte, all seven** (`diff -rq` said nothing, exit 0; both runs reached "CMP done"). Time to find the places, summed: old 45.7 s, new 19.7 s (57 of 100 less). One after the other as asked, but with two other games beside both halves, so the times are rough.

For whoever compares with 1225_115602_perf-same3 (bd52a9de5): 15 to 18 have the same sums there, 19 has not (f609136d there, 83240a25 here, old and new alike). So something between the two bases lays country 19 otherwise, not this search.

test_wild_scenic: green.

    == NEW 474d4878c
    CMP 13: dark_age steppe, 29 and 37 places, 1 and 5 dens; made ready 49530 ms, places found 3688 ms
    CMP 14: free_cities taiga, 29 and 29 places, 0 and 1 dens; made ready 55931 ms, places found 2349 ms
    CMP 15: frontier_colonies birch_hills, 35 and 40 places, 1 and 4 dens; made ready 51540 ms, places found 1671 ms
    CMP 16: shattered_provinces olive_terraces, 30 and 38 places, 0 and 3 dens; made ready 46311 ms, places found 1787 ms
    CMP 17: daggerfall_classic laurel_forest, 34 and 40 places, 1 and 4 dens; made ready 60947 ms, places found 5286 ms
    CMP 18: old_empire savanna, 30 and 37 places, 0 and 3 dens; made ready 39217 ms, places found 1352 ms
    CMP 19: dark_age cactus_scrub, 30 and 35 places, 1 and 4 dens; made ready 39666 ms, places found 3578 ms
    CMP done
    == OLD, the two files of bed0d7cd34c2a201d8f72696513d288430aab986: game/world/pois/bodies/poi_body.gd game/world/wild/places/valley_places.gd
    CMP 13: dark_age steppe, 29 and 37 places, 1 and 5 dens; made ready 42938 ms, places found 5023 ms
    CMP 14: free_cities taiga, 29 and 29 places, 0 and 1 dens; made ready 50318 ms, places found 7833 ms
    CMP 15: frontier_colonies birch_hills, 35 and 40 places, 1 and 4 dens; made ready 35977 ms, places found 5282 ms
    CMP 16: shattered_provinces olive_terraces, 30 and 38 places, 0 and 3 dens; made ready 31797 ms, places found 2768 ms
    CMP 17: daggerfall_classic laurel_forest, 34 and 40 places, 1 and 4 dens; made ready 38771 ms, places found 7561 ms
    CMP 18: old_empire savanna, 30 and 37 places, 0 and 3 dens; made ready 29572 ms, places found 1644 ms
    CMP 19: dark_age cactus_scrub, 30 and 35 places, 1 and 4 dens; made ready 36092 ms, places found 15637 ms
    CMP done
    == back: 0 files differ
    == diff
    diff exit 0
    02fca779cc9465aaf95f624d1d1e9200  old/one_13.txt
    c7029a95d3cee49f961f27f3c0c72e09  old/one_14.txt
    ad06723cf75b815af4ba6c4cc28fa776  old/one_15.txt
    c76a68d84b1c2667f370ff50206b4f78  old/one_16.txt
    86fa89b20452201e34c9256dc55b6095  old/one_17.txt
    7375eeae9a6f8323afe6b669ead6772d  old/one_18.txt
    83240a257ad9bb44fa21d759c531bec7  old/one_19.txt
    02fca779cc9465aaf95f624d1d1e9200  new/one_13.txt
    c7029a95d3cee49f961f27f3c0c72e09  new/one_14.txt
    ad06723cf75b815af4ba6c4cc28fa776  new/one_15.txt
    c76a68d84b1c2667f370ff50206b4f78  new/one_16.txt
    86fa89b20452201e34c9256dc55b6095  new/one_17.txt
    7375eeae9a6f8323afe6b669ead6772d  new/one_18.txt
    83240a257ad9bb44fa21d759c531bec7  new/one_19.txt
    84 new/one_13.txt
    76 new/one_14.txt
    90 new/one_15.txt
    82 new/one_16.txt
    92 new/one_17.txt
    82 new/one_18.txt
    83 new/one_19.txt
    589 total

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| plan_cmp_13_19 | PASS | 829 | 3.1 | 2 |
| test_wild_scenic | PASS | 41 | 3.0 | 1 |
