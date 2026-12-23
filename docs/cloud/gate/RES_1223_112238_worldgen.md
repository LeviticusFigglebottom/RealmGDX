# Result 1223_112238_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-ways2 @ a7d32472b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**a7d32472, set=0, alone on the box (every other job of mine suspended): PASS, 0 places, 758 s; the longest wait for ground 57.6 s, a gate at (-460.0, -167.4).** Peak memory 6.5 GB.
Two waits ran out ("never came": road_8 at (-263.8, 58.2), 91 s, and road_13 at (266.3, -18.5), 69 s) and do not count against it: the test does not use the answer of `_come` there (test_ways_ridden.gd:299), it asks afterwards for the ground under the step, which was there. As I read it, both spots stand just outside Belorgard, and the wait asks for the ground 12 m further along the way too, which is already Belorgard's own and never the country's. If so it is no fault of the ground; it costs the test 2 1/2 minutes a run.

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
| test_ways_ridden_alone_set_0 | PASS | 758 | - | 1 |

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
       (60.0, -700.0), road_1, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 5 m off, prefabs owed 16 of 35; a site in state 0, its block 1, 5 m off, prefabs owed 3 of 8; steps in line 0, prefabs growing 1; after 20 s for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 6 of 35; steps in line 0, prefabs growing 1
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       (-263.8, 58.2), road_8, after 3 s it waited for: field ready, block state 3; steps in line 0, prefabs growing 1; after 20 s for: field ready, block state 3; steps in line 6, prefabs growing 1
       never came, 91 s, (-263.8, 58.2), road_8: field ready, block state 3; steps in line 0, prefabs growing 0
       (266.3, -18.5), road_13, after 3 s it waited for: field ready, block state 3; steps in line 17, prefabs growing 0; after 20 s for: field ready, block state 3; steps in line 0, prefabs growing 0
       never came, 69 s, (266.3, -18.5), road_13: field ready, block state 3; steps in line 0, prefabs growing 0
       (-180.0, 560.0), hamlet_3 street 1, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 20 m off, prefabs owed 0 of 30; a site in state 0, its block 1, 20 m off, prefabs owed 0 of 5; steps in line 30, prefabs growing 0; after 20 s for: field ready, block state 3; a site in state 2, its block 3, 20 m off, prefabs owed 0 of 30; a site in state 1, its block 3, 20 m off, prefabs owed 0 of 5; steps in line 245, prefabs growing 0
       (-27.8, -680.1), a gate, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 43 m off, prefabs owed 0 of 5; steps in line 50, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 43 m off, prefabs owed 0 of 5; steps in line 62, prefabs growing 0
ok   a rail at a horse's chest across a gate stops them going in and going out
ok   a beam at the rider's head across a gate stops them going in and going out
       (-460.0, -167.4), a gate, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 87, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 88, prefabs growing 0
       (-535.1, -410.2), a gate, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 55 m off, prefabs owed 0 of 14; steps in line 74, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 55 m off, prefabs owed 0 of 14; steps in line 58, prefabs growing 0
       (-149.0, 671.9), a gate, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 53 m off, prefabs owed 0 of 6; steps in line 87, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 53 m off, prefabs owed 0 of 6; steps in line 93, prefabs growing 0
ok   a gate stood clear for the planted beams (8 gates gone through)
       4548 m of way felt, three tracks
ok   every track felt was judged (136446 heights)
ok   a clear place was found for the planted sills
       cost, steps: _want_sites 98910 x, 41370 ms; _want_blocks 98910 x, 19661 ms; _want_pages 98910 x, 9669 ms; _step_flora_shapes 54398 x, 6058 ms; _step_free_body 52372 x, 3679 ms; _step_add_body 54428 x, 2499 ms; _step_site_shape 15013 x, 1862 ms; _step_site_set_down 22787 x, 1853 ms; _step_ground_quarter 3496 x, 593 ms
       cost, prefabs: 313 grown in 176788 ms; the longest structure|townhouse|102815|hearthfolk|mixed_forest|3|rosewas 7592, structure|shop_house|4912|hearthfolk|mixed_forest|2|rosewash 6632, structure|townhouse|9839|hearthfolk|mixed_forest|2|rosewash/ 6353, structure|townhouse|118246|hearthfolk|mixed_forest|3|plast/s 6337, structure|townhouse|10073|hearthfolk|mixed_forest|2|plast/th 6168, structure|townhouse|87124|hearthfolk|mixed_forest|3|rosewash 6167
       cost, block_job_ms: 473, in all 398622, the longest 2724
       cost, site_ms: 274, in all 2061, the longest 64
       cost, site_shape_us: 12585, in all 1763519, the longest 4161
       cost, site_step_us: 274, in all 50983, the longest 773
       (5000.0, 0.0), planted: outside the country, after 3 s it waited for: no block there; after 20 s for: no block there
       never came, 31 s, (5000.0, 0.0), planted: outside the country: no block there
ok   ground that never comes is told from ground that comes late
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS (the longest wait for ground 57.6 s: a gate at (-460.0, -167.4), after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 87, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 88, prefabs growing 0)
```
