# Result 1224_195612_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-water @ 3ff09c79; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 19:58 UTC: test_ways_ridden, all seven sets, each a run of its own.** What is not named here is not mine.

**Also taken by GT10, 20:40 UTC: test_every_script_loads, test_region_sweep**, which nobody had named.

**test_ways_ridden set 3: one place, and it is not the great water's own.** The same pine (`pine_a`) stands 0.9 m off the middle of road_3 at (418.1, -158.8) as on 0ba9f26c and on look-ground 3144d7e6; look-ground d0acc1be was green. The change lies in the country line between f9c0508b and 0ba9f26c (8436e257, dc86b066, 86450d4b, 0ba9f26c). Nothing by the water is in a rider's way in any set run so far.
Longest wait for ground in this set: 47.0 s under load (19.4 s on 0ba9f26c); a number, no verdict.

21:15 UTC: set 6, test_region_sweep and test_every_script_loads have not begun: tonight's bodies for the country go first on this box. They are free for whoever has room; what nobody takes GT10 runs afterwards.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ways_ridden -- set=5 | 3ff09c79 | pass | 390 | 3.7 | 0 |
| test_ways_ridden -- set=0 | 3ff09c79 | pass | 478 | 3.9 | 0 |
| test_ways_ridden -- set=1 | 3ff09c79 | pass | 549 | 3.9 | 0 |
| test_ways_ridden -- set=2 | 3ff09c79 | pass | 535 | 3.9 | 0 |
| test_ways_ridden -- set=3 | 3ff09c79 | **FAIL** rc=1 | 535 | 3.9 | 0 |
| test_ways_ridden -- set=4 | 3ff09c79 | pass | 443 | 3.6 | 0 |
| test_ways_ridden -- set=6 | 3ff09c79 | pass | 251 | 3.5 | 0 |
| test_every_script_loads | 3ff09c79 | pass | 149 | 2.2 | 0 |
| test_region_sweep | 3ff09c79 | pass | 804 | 3.4 | 0 |

**test_ways_ridden -- set=3** @ 3ff09c79 (rc=1, 535 s)
```
FAIL road: 1 places a cart would stop at
SUMMARY 1 FAILED (the longest wait for ground 47.0 s: road_2 at (-80.0, -580.0), 6651 frames, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 16 m off, prefabs owed 15 of 26; steps in line 0, prefabs growing 1; after 20 s and 2802 frames for: field ready, block state 3; a site in state 0, its block 3, 16 m off, prefabs owed 11 of 26; steps in line 0, prefabs growing 1)
```
