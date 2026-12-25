# Result 1225_133000_perf-room1_gt3 (final, 15:03 UTC, by GT3)
- branch: claude/prod-perf-room-cmp @ 474d4878c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Countries 0 to 6: old and new search lay the SAME, byte for byte, all seven** (`diff -rq` said nothing, exit 0; both runs reached "CMP done"). Time to find the places, summed: old 74.9 s, new 35.5 s. One after the other as asked, with one or two other games beside.

**With 1225_133002 (7 to 12) and 1225_133004 (13 to 19), all on this machine: all twenty countries are the same; old 228 s, new 70 s together.**

test_place_asks and test_every_script_loads: green.

    == NEW 474d4878c
    CMP 0: old_empire , 31 and 36 places, 1 and 4 dens; made ready 44280 ms, places found 1481 ms
    CMP 1: dark_age deepwood, 30 and 35 places, 1 and 3 dens; made ready 61738 ms, places found 4153 ms
    CMP 2: free_cities highland_moor, 27 and 25 places, 1 and 3 dens; made ready 37575 ms, places found 11642 ms
    CMP 3: frontier_colonies steppe, 35 and 42 places, 1 and 3 dens; made ready 30320 ms, places found 1165 ms
    CMP 4: shattered_provinces taiga, 31 and 37 places, 1 and 3 dens; made ready 34557 ms, places found 10494 ms
    CMP 5: daggerfall_classic birch_hills, 33 and 42 places, 0 and 5 dens; made ready 36877 ms, places found 3518 ms
    CMP 6: old_empire olive_terraces, 35 and 42 places, 2 and 5 dens; made ready 35053 ms, places found 3066 ms
    CMP done
    == OLD, the two files of bed0d7cd34c2a201d8f72696513d288430aab986: game/world/pois/bodies/poi_body.gd game/world/wild/places/valley_places.gd
    CMP 0: old_empire , 31 and 36 places, 1 and 4 dens; made ready 45643 ms, places found 3931 ms
    CMP 1: dark_age deepwood, 30 and 35 places, 1 and 3 dens; made ready 51412 ms, places found 16838 ms
    CMP 2: free_cities highland_moor, 27 and 25 places, 1 and 3 dens; made ready 49784 ms, places found 21899 ms
    CMP 3: frontier_colonies steppe, 35 and 42 places, 1 and 3 dens; made ready 40309 ms, places found 1320 ms
    CMP 4: shattered_provinces taiga, 31 and 37 places, 1 and 3 dens; made ready 39443 ms, places found 20295 ms
    CMP 5: daggerfall_classic birch_hills, 33 and 42 places, 0 and 5 dens; made ready 41694 ms, places found 8288 ms
    CMP 6: old_empire olive_terraces, 35 and 42 places, 2 and 5 dens; made ready 32543 ms, places found 2334 ms
    CMP done
    == back: 0 files differ
    == diff
    diff exit 0
    1e91b1bbdf726763a2e04c4b7406e60d  old/one_0.txt
    67aead67c03b67ad81a5283ffe022d3c  old/one_1.txt
    a3fd3a4ea08bc34a66809ce95f41676c  old/one_2.txt
    65a669f69e701b55c073ba938cc4eacb  old/one_3.txt
    3b21fcbe858c7d5b1de07edc4e39b6af  old/one_4.txt
    e002ee8bc8cf780dd63c97bc38a3f83e  old/one_5.txt
    d1b11fc5cd27fafe6a85caefec015f6f  old/one_6.txt
    1e91b1bbdf726763a2e04c4b7406e60d  new/one_0.txt
    67aead67c03b67ad81a5283ffe022d3c  new/one_1.txt
    a3fd3a4ea08bc34a66809ce95f41676c  new/one_2.txt
    65a669f69e701b55c073ba938cc4eacb  new/one_3.txt
    3b21fcbe858c7d5b1de07edc4e39b6af  new/one_4.txt
    e002ee8bc8cf780dd63c97bc38a3f83e  new/one_5.txt
    d1b11fc5cd27fafe6a85caefec015f6f  new/one_6.txt
    84 new/one_0.txt
    85 new/one_1.txt
    71 new/one_2.txt
    93 new/one_3.txt
    83 new/one_4.txt
    92 new/one_5.txt
    96 new/one_6.txt
    604 total

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| plan_cmp_0_6 | PASS | 833 | 3.1 | 2 |
| test_every_script_loads | PASS | 122 | 3.0 | 2 |
| test_place_asks | PASS | 139 | 3.0 | 1 |
