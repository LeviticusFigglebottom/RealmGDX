# Result 1223_112252_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-ways-m-7c3fb50 @ daa9bd474; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**daa9bd47, set=0, alone on the box: PASS, 0 places, 699 s; the longest wait for ground 39.7 s, road_1 at (60.0, -700.0).** Two waits ran out without counting, road_8 105 s and road_13 68 s: why, stands in RES_1223_112238_worldgen.md.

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
| test_ways_ridden_alone_set_0 | PASS | 699 | - | 0 |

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
       (60.0, -700.0), road_1, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 5 m off, prefabs owed 16 of 35; a site in state 0, its block 1, 5 m off, prefabs owed 3 of 8; steps in line 0, prefabs growing 1; after 20 s for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 6 of 35; steps in line 1, prefabs growing 1
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       (-263.8, 58.2), road_8, after 3 s it waited for: field ready, block state 3; steps in line 1, prefabs growing 1; after 20 s for: field ready, block state 3; steps in line 1, prefabs growing 0
       never came, 105 s, (-263.8, 58.2), road_8: field ready, block state 3; steps in line 0, prefabs growing 0
       (266.3, -18.5), road_13, after 3 s it waited for: field ready, block state 3; steps in line 8, prefabs growing 0; after 20 s for: field ready, block state 3; steps in line 0, prefabs growing 0
       never came, 68 s, (266.3, -18.5), road_13: field ready, block state 3; steps in line 0, prefabs growing 0
       (-27.8, -680.1), a gate, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 43 m off, prefabs owed 0 of 5; steps in line 47, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 43 m off, prefabs owed 0 of 5; steps in line 59, prefabs growing 0
ok   a rail at a horse's chest across a gate stops them going in and going out
ok   a beam at the rider's head across a gate stops them going in and going out
       (-460.0, -167.4), a gate, after 3 s it waited for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 79, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 27 m off, prefabs owed 0 of 3; steps in line 80, prefabs growing 0
       (-149.0, 671.9), a gate, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 53 m off, prefabs owed 0 of 6; steps in line 88, prefabs growing 0; after 20 s for: field ready, block state 2; a site in state 0, its block 2, 53 m off, prefabs owed 0 of 6; steps in line 73, prefabs growing 0
ok   a gate stood clear for the planted beams (8 gates gone through)
       4548 m of way felt, three tracks
ok   every track felt was judged (136446 heights)
ok   a clear place was found for the planted sills
       cost, steps: _want_sites 91558 x, 34494 ms; _want_blocks 91558 x, 16131 ms; _want_pages 91558 x, 8535 ms; _step_flora_shapes 54257 x, 5750 ms; _step_free_body 52605 x, 3318 ms; _step_add_body 54286 x, 2250 ms; _step_site_set_down 22904 x, 1979 ms; _step_site_shape 15145 x, 1725 ms; _step_ground_quarter 3496 x, 572 ms
       cost, prefabs: 313 grown in 208554 ms; the longest structure|townhouse|9839|hearthfolk|mixed_forest|2|rosewash/ 9172, structure|townhouse|87124|hearthfolk|mixed_forest|3|rosewash 9066, structure|townhouse|5523|hearthfolk|mixed_forest|3|plast/shi 8750, structure|townhouse|10073|hearthfolk|mixed_forest|2|plast/th 8195, structure|townhouse|102815|hearthfolk|mixed_forest|3|rosewas 7880, structure|shop_house|100111|hearthfolk|mixed_forest|2|plast/ 7800
       cost, block_job_ms: 472, in all 383750, the longest 3548
       cost, site_ms: 281, in all 2109, the longest 104
       cost, site_shape_us: 12700, in all 1642897, the longest 7213
       cost, site_step_us: 281, in all 51374, the longest 2851
       never came, 18 s, (5000.0, 0.0), planted: outside the country: no block there
ok   ground that never comes is told from ground that comes late
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS (the longest wait for ground 39.7 s: road_1 at (60.0, -700.0), after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 5 m off, prefabs owed 16 of 35; a site in state 0, its block 1, 5 m off, prefabs owed 3 of 8; steps in line 0, prefabs growing 1; after 20 s for: field ready, block state 3; a site in state 0, its block 3, 5 m off, prefabs owed 6 of 35; steps in line 1, prefabs growing 1)
```
