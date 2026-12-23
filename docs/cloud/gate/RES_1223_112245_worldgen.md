# Result 1223_112245_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-ways-m-05c7bd3 @ c81b5789d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**c81b5789, set=0, alone on the box (my other jobs suspended or not begun): PASS, 0 places, 776 s; the longest wait for ground 47.4 s, road_1 at (60.0, -700.0).** For comparison a7d32472: PASS, 758 s, longest wait 57.6 s (a gate). The same two waits ran out without counting, road_8 at (-263.8, 58.2) 124 s and road_13 at (266.3, -18.5) 74 s: see RES_1223_112238_worldgen.md.

**The three commits side by side (test_ways_ridden set=0, one after another, alone on a 4-core box; one run each, so small differences say nothing):**

| commit | verdict | places | run, s | longest wait for ground | waits over 20 s that are printed | block jobs, in all / longest ms | prefabs grown, s |
|---|---|---|---|---|---|---|---|
| a7d32472 (ways2) | PASS | 0 | 758 | 57.6 s, a gate at (-460, -167) | 10 | 399 s / 2724 | 177 |
| c81b5789 (ways-m-05c7bd3) | PASS | 0 | 776 | 47.4 s, road_1 at (60, -700) | 10 | 194 s / 650 | 220 |
| daa9bd47 (ways-m-7c3fb50) | PASS | 0 | 699 | 39.7 s, road_1 at (60, -700) | 7 | 384 s / 3548 | 209 |

In the block jobs c81b5789 stands apart: half the time in all and no job over 0.7 s. The printed waits include the two that ran out by the test's own look-ahead (road_8, road_13) and the planted one.

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ways_ridden_alone_set_0 | PASS | 776 | - | 1 |

test_ways_ridden_alone_set_0, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "" at (60, -700): fish, green round market, 86 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round market, 94 buildings, fjordfolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, strand round market, 34 buildings, clanfolk, temperate_meadow
ok   set 0: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
ok   no mouth and no farmstead stands in a road
ok   entrance_site_1 put back on its road is caught
ok   entrance_site_2 put back on its road is caught
ok   entrance_site_3 put back on its road is caught
       ["town:hearthfolk", "town:fjordfolk", "village:clanfolk"]; 8 gates, 1 bridges
       (60.0, -700.0), road_1, after 3 s it waited for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 16 of 35; a site in state 0, its block 3, 5 m off, prefabs owed 3 of 8; steps in line 0, prefabs growing 1; after 20 s for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 7 of 35; steps in line 0, prefabs growing 1
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       (-263.8, 58.2), road_8, after 3 s it waited for: field ready, block state 3; steps in line 1, prefabs growing 1; after 20 s for: field ready, block state 3; steps in line 0, prefabs growing 1
       never came, 124 s, (-263.8, 58.2), road_8: field ready, block state 3; steps in line 0, prefabs growing 0
       (620.0, 220.0), road_13, after 3 s it waited for: field ready, block state 2; steps in line 79, prefabs growing 0; after 20 s for: field ready, block state 2; steps in line 103, prefabs growing 0
       (266.3, -18.5), road_13, after 3 s it waited for: field ready, block state 3; steps in line 55, prefabs growing 0; after 20 s for: field ready, block state 3; steps in line 0, prefabs growing 0
       never came, 74 s, (266.3, -18.5), road_13: field ready, block state 3; steps in line 0, prefabs growing 0
       (-480.0, -300.0), hamlet_2 street 1, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 37 m off, prefabs owed 0 of 23; a site in state 0, its block 2, 37 m off, prefabs owed 0 of 6; steps in line 59, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 37 m off, prefabs owed 0 of 23; a site in state 0, its block 2, 37 m off, prefabs owed 0 of 6; steps in line 66, prefabs growing 0
       (-180.0, 560.0), hamlet_3 street 1, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 20 m off, prefabs owed 0 of 30; a site in state 0, its block 2, 20 m off, prefabs owed 0 of 5; steps in line 93, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 20 m off, prefabs owed 0 of 30; a site in state 0, its block 2, 20 m off, prefabs owed 0 of 5; steps in line 86, prefabs growing 0
       (-27.8, -680.1), a gate, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 43 m off, prefabs owed 0 of 5; steps in line 84, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 43 m off, prefabs owed 0 of 5; steps in line 99, prefabs growing 0
ok   a rail at a horse's chest across a gate stops them going in and going out
ok   a beam at the rider's head across a gate stops them going in and going out
       (-460.0, -167.4), a gate, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 89, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 77, prefabs growing 0
       (-149.0, 671.9), a gate, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 53 m off, prefabs owed 0 of 6; steps in line 91, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 53 m off, prefabs owed 0 of 6; steps in line 75, prefabs growing 0
ok   a gate stood clear for the planted beams (8 gates gone through)
       4548 m of way felt, three tracks
ok   every track felt was judged (136446 heights)
ok   a clear place was found for the planted sills
       cost, steps: _want_sites 97319 x, 41411 ms; _want_blocks 97319 x, 19608 ms; _want_pages 97319 x, 10133 ms; _step_flora_shapes 29482 x, 3524 ms; _step_free_body 28856 x, 2511 ms; _step_site_set_down 23283 x, 2324 ms; _step_site_shape 17063 x, 2133 ms; _step_add_body 29519 x, 1536 ms; _step_ground_quarter 4480 x, 725 ms
       cost, prefabs: 313 grown in 219569 ms; the longest structure|shop_house|4912|hearthfolk|mixed_forest|2|rosewash 9625, structure|shop_house|100111|hearthfolk|mixed_forest|2|plast/ 8822, structure|townhouse|118246|hearthfolk|mixed_forest|3|plast/s 8570, structure|townhouse|102815|hearthfolk|mixed_forest|3|rosewas 8487, structure|townhouse|100046|hearthfolk|mixed_forest|2|ochre/t 8211, structure|shop_house|7447|hearthfolk|mixed_forest|2|plast/sh 7885
       cost, block_job_ms: 595, in all 194004, the longest 650
       cost, site_ms: 306, in all 2441, the longest 78
       cost, site_shape_us: 13773, in all 2010770, the longest 4787
       cost, site_step_us: 306, in all 52289, the longest 973
       never came, 17 s, (5000.0, 0.0), planted: outside the country: no block there
ok   ground that never comes is told from ground that comes late
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS (the longest wait for ground 47.4 s: road_1 at (60.0, -700.0), after 3 s it waited for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 16 of 35; a site in state 0, its block 3, 5 m off, prefabs owed 3 of 8; steps in line 0, prefabs growing 1; after 20 s for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 7 of 35; steps in line 0, prefabs growing 1)
```
