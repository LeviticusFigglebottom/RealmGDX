# Result 1224_184226_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-country @ 86450d4b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 19:14 UTC: test_ways_ridden (sets 0 to 6) and test_biome_flora**, the rows GT5 named as free. What is not named here is not mine. The toolchain is still building; the first suite begins right after it.

The branch moved to 0ba9f26c at 19:22 UTC (doors, culture_forms, settlement_rules.json) before any way was ridden, so test_ways_ridden runs there. test_biome_flora stays on 86450d4b: 0ba9f26c changes nothing about plants.

19:34 UTC: 1224_192911_look goes before these by the lead's order, so sets not yet begun here are free for whoever has room.

19:58 UTC: test_ways_ridden runs on claude/prod-worldgen-water 3ff09c79 instead, which holds this branch and was asked for in 1224_195612_worldgen (rows in RES_1224_195612_worldgen_gt10.md). Set 3 stays here, because it is red on look-ground 3144d7e6 (GT4).

**test_ways_ridden set 3 is red here as well as on look-ground 3144d7e6, so it is not look's own:** one place, a pine (`pine_a`, a convex body) stands 0.9 m off the middle of road_3 at (418.1, -158.8), beside the imperial timber hamlet at (480, -100), pine_upland. 4508 m of way felt, everything else in the set green. It is only a tree too near the road, not ground or a wall.

It was green on look-ground d0acc1be earlier today (1224_174545_look, 294 s), so it came after that commit's share of this line (f9c0508bc).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_biome_flora | 86450d4b | pass | 389 | 3.1 | 0 |
| test_ways_ridden -- set=3 | 0ba9f26c | **FAIL** rc=1 | 412 | 3.8 | 0 |

**test_ways_ridden -- set=3** @ 0ba9f26c (rc=1, 412 s)
```
FAIL road: 1 places a cart would stop at
SUMMARY 1 FAILED (the longest wait for ground 19.4 s: road_2 at (-80.0, -580.0), 2793 frames, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 16 m off, prefabs owed 15 of 26; steps in line 0, prefabs growing 1)
```
