# Result 1225_115602_perf-same3_gt3 (final, 13:00 UTC, by GT3)
- branch: claude/prod-perf-plan-cmp @ bd52a9de5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Countries 15 to 19: old and new search lay the SAME, byte for byte, all five.** `diff -rq` said nothing (exit 0); both runs reached "CMP done"; places and dens are the same in number too.

Time to find the places, summed over the five: old 74.2 s, new 41.7 s (44 of 100 less; country by country 13.2 to 5.7, 5.4 to 4.2, 17.4 to 9.8, 9.1 to 2.1, 29.0 to 19.9). "Made ready" is not touched by the change and is the bigger part here: 165 s old, 195 s new, which I put down to load (not measured): one other game ran beside both halves, so take the times as rough and the sums as exact.

test_place_asks: not run: green on 2834b2d2, nothing that reaches it changed (seen.py: SAME).

    == NEW bd52a9de5
    CMP 15: frontier_colonies birch_hills, 35 and 40 places, 1 and 4 dens; made ready 27400 ms, places found 5748 ms
    CMP 16: shattered_provinces olive_terraces, 30 and 38 places, 0 and 3 dens; made ready 34038 ms, places found 4189 ms
    CMP 17: daggerfall_classic laurel_forest, 34 and 40 places, 1 and 4 dens; made ready 48530 ms, places found 9810 ms
    CMP 18: old_empire savanna, 30 and 37 places, 0 and 3 dens; made ready 42173 ms, places found 2130 ms
    CMP 19: dark_age cactus_scrub, 30 and 35 places, 1 and 4 dens; made ready 42365 ms, places found 19865 ms
    CMP done
    == OLD, the four files of e6a20152c: game/world/pois/bodies/poi_body.gd game/world/region/region_design.gd game/world/wild/places/wild_country.gd game/world/wild/places/wild_places.gd 
    CMP 15: frontier_colonies birch_hills, 35 and 40 places, 1 and 4 dens; made ready 27099 ms, places found 13189 ms
    CMP 16: shattered_provinces olive_terraces, 30 and 38 places, 0 and 3 dens; made ready 25633 ms, places found 5415 ms
    CMP 17: daggerfall_classic laurel_forest, 34 and 40 places, 1 and 4 dens; made ready 45313 ms, places found 17424 ms
    CMP 18: old_empire savanna, 30 and 37 places, 0 and 3 dens; made ready 29534 ms, places found 9124 ms
    CMP 19: dark_age cactus_scrub, 30 and 35 places, 1 and 4 dens; made ready 37519 ms, places found 29015 ms
    CMP done
    == back: 0 files differ
    == diff
    diff exit 0
    ad06723cf75b815af4ba6c4cc28fa776  old/one_15.txt
    c76a68d84b1c2667f370ff50206b4f78  old/one_16.txt
    86fa89b20452201e34c9256dc55b6095  old/one_17.txt
    7375eeae9a6f8323afe6b669ead6772d  old/one_18.txt
    f609136d9cf1f0cf21389dc1f845a26c  old/one_19.txt
    ad06723cf75b815af4ba6c4cc28fa776  new/one_15.txt
    c76a68d84b1c2667f370ff50206b4f78  new/one_16.txt
    86fa89b20452201e34c9256dc55b6095  new/one_17.txt
    7375eeae9a6f8323afe6b669ead6772d  new/one_18.txt
    f609136d9cf1f0cf21389dc1f845a26c  new/one_19.txt
        90 new/one_15.txt
        82 new/one_16.txt
        92 new/one_17.txt
        82 new/one_18.txt
        83 new/one_19.txt
       429 total

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| plan_cmp_15_19 | PASS | 605 | 3.1 | 1 |
