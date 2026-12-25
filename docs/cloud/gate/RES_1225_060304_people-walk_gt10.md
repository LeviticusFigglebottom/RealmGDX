# Result 1225_060304_people-walk_gt10 (complete, by GT10)
- branch: claude/prod-people-walk @ 9e03991f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 06:04 UTC: test_every_script_loads, test_place_folk, test_place_folk_walk, test_land_dress.** What is not named here is free.

**test_place_folk, 144 of 145: PF8 toll_bridge on falling ground, and now it is known what bars the way: the stone way-in at the front, not the booth.** Traced (seed 213, the test's slope; heights in voxels of 0.125 m over the planned ground, `+` = there is a way from the front):
```
z 23.38   -8.  -8.  -7.  -3+  -6.  -6.
z 22.88   -8.  -8.  -7.   0+  -6+  -6.
z 22.38   -8.   1+   1+   1+   1+  -6+  -6.
z 21.88   -8.   1+   1+   1+   1+   1+  -6.
z 21.38   -8.  -8.  -7+   1+   1+   1.  -6.
z 20.88   -8.  -8.  -7.  -7.  -6.  -6.  -6.
```
- The front (0.06, -0.5, 23.56) lies on the slabs of the way-in. They stay near the planned level (0 to 1) while the land beside them has fallen to -6 and -7. A step down is 2 voxels at most (`max_drop`), so whoever begins on the slabs cannot leave them: **nothing else of the whole ground is come to**, the road (free and even all the way to the counter) as little as the booth.
- So my note on 89209f1f (the booth's side decides) told only what the six seeds showed; this is the cause for the one traced.
- toll_bridge.gd draws that way-in (`D.way(c, spec, 1.5)`) only where it has no water of the country's; over the country's own bridge the road is the way, and this does not arise there.
- Cures to choose from: the slabs follow the land as it falls, or the way is asked from the road beside them.

**test_place_folk_walk, 25 of 26: only FW9 at the windmill, and it is the minute the test reads him in.** The miller's work changes at 11.50. The test puts the clock 0.15 h before that, saves and loads him half way, waits, and reads: here the clock then stood at 11.50 to the minute, so he is "due" at the watch while he still stands, once and whole, at his work before it. On 3e2e1604 the same line read 11.49 and passed. So the load is right; the row wants a wider margin than 0.15 h (a slow box uses it up while it loads), or to let him walk there. The same row is green at the other two places. It runs once more (row `again`).

**The second run of test_place_folk_walk is let go:** its one red row (FW9, the minute the test reads him in) is explained above.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 9e03991f | pass | 124 | 3.0 | 0 |
| test_place_folk | 9e03991f | **FAIL** rc=1 | 102 | 3.1 | 0 |
| test_place_folk_walk | 9e03991f | **FAIL** rc=1 | 869 | 5.0 | 0 |
| test_land_dress | 9e03991f | pass | 44 | 3.1 | 0 |
| trace_gt10_toll (copy_that_tells_where_the_way_ends) | 9e03991f | (green so; no row for seen.py) | 38 | 3.1 | 0 |

**test_place_folk** @ 9e03991f (rc=1, 102 s)
```
FAIL PF8 toll_bridge 2: he is spoken to over his counter  [2.3 m; goal not reachable]
```

**test_place_folk_walk** @ 9e03991f (rc=1, 869 s)
```
FAIL FW9 windmill saved half way between two works, he is at his work after the load  [half way: true; at 11.50 due at watch (353.7942, 27.03, 325.0521), stands at (354.3942, 26.78, 319.5521)]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 44, "dropped": 34, "make_ms_max": 3618.285, "set_ms_max": 71.87, "faces": 30304 }]
```
