# Result 1225_133002_perf-room2_gt3 (final, 14:40 UTC, by GT3)
- branch: claude/prod-perf-room-cmp @ 474d4878c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Countries 7 to 12: old and new search lay the SAME, byte for byte, all six** (`diff -rq` said nothing, exit 0; both runs reached "CMP done"). Time to find the places, summed: old 107.3 s, new 14.5 s. One after the other as asked, with two other games beside both halves.

test_places_apart: green, 4 of 4.

    == NEW 474d4878c
    CMP 7: dark_age laurel_forest, 38 and 42 places, 0 and 3 dens; made ready 50870 ms, places found 1910 ms
    CMP 8: free_cities savanna, 36 and 35 places, 0 and 1 dens; made ready 41329 ms, places found 1961 ms
    CMP 9: frontier_colonies cactus_scrub, 30 and 37 places, 1 and 5 dens; made ready 37767 ms, places found 1190 ms
    CMP 10: shattered_provinces , 34 and 45 places, 1 and 3 dens; made ready 35101 ms, places found 2072 ms
    CMP 11: daggerfall_classic deepwood, 35 and 38 places, 1 and 3 dens; made ready 42642 ms, places found 5531 ms
    CMP 12: old_empire highland_moor, 36 and 38 places, 1 and 3 dens; made ready 33404 ms, places found 1819 ms
    CMP done
    == OLD, the two files of bed0d7cd34c2a201d8f72696513d288430aab986: game/world/pois/bodies/poi_body.gd game/world/wild/places/valley_places.gd
    CMP 7: dark_age laurel_forest, 38 and 42 places, 0 and 3 dens; made ready 44030 ms, places found 37278 ms
    CMP 8: free_cities savanna, 36 and 35 places, 0 and 1 dens; made ready 38028 ms, places found 10162 ms
    CMP 9: frontier_colonies cactus_scrub, 30 and 37 places, 1 and 5 dens; made ready 34608 ms, places found 1714 ms
    CMP 10: shattered_provinces , 34 and 45 places, 1 and 3 dens; made ready 35108 ms, places found 25840 ms
    CMP 11: daggerfall_classic deepwood, 35 and 38 places, 1 and 3 dens; made ready 44680 ms, places found 30115 ms
    CMP 12: old_empire highland_moor, 36 and 38 places, 1 and 3 dens; made ready 33936 ms, places found 2143 ms
    CMP done
    == back: 0 files differ
    == diff
    diff exit 0
    9233f604db895a7165d628b8530a21d0  old/one_10.txt
    7c6b623881913c4e0ba89b994ee360ae  old/one_11.txt
    81610dbc975a375e4ede31dfe48b2d2b  old/one_12.txt
    7d0f7c1dda4e60d026060f7a1cd029a8  old/one_7.txt
    7bd6f9421c263776282ee03d67a21c37  old/one_8.txt
    1ffa2104bba4bad0b84b470e79cd5fa5  old/one_9.txt
    9233f604db895a7165d628b8530a21d0  new/one_10.txt
    7c6b623881913c4e0ba89b994ee360ae  new/one_11.txt
    81610dbc975a375e4ede31dfe48b2d2b  new/one_12.txt
    7d0f7c1dda4e60d026060f7a1cd029a8  new/one_7.txt
    7bd6f9421c263776282ee03d67a21c37  new/one_8.txt
    1ffa2104bba4bad0b84b470e79cd5fa5  new/one_9.txt
    97 new/one_10.txt
    92 new/one_11.txt
    91 new/one_12.txt
    96 new/one_7.txt
    88 new/one_8.txt
    87 new/one_9.txt
    551 total

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| plan_cmp_7_12 | PASS | 709 | 3.1 | 2 |
| test_places_apart | PASS | 179 | 3.1 | 2 |
