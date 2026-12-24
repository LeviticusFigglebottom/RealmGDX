# Result 1224_024736_dungeons (closed, by GT8): the open parts are replaced by 1224_171936_dungeons, a newer commit of the branch
- branch: claude/prod-content@6536a63e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 100 | 0 | 0 |
| op_lint | 0 | 146 | 0 | 0 |

All 151 rows whole: `RES_1224_024736_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 100 s)
```
LOOP sewer           t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 100 of 172, doors gone round 104 of 176, way round median 44 m longest 53 m
DIGEST sewer t4 22b1944dabf1b3924979b44dc250dedb
LOOP sewer           t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 269 of 436, doors gone round 306 of 484, way round median 44 m longest 112 m
DIGEST siege_tunnel t1 ea629c2725e4938c3ab8964e4689c448
LOOP siege_tunnel    t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 74 of 140, doors gone round 77 of 148, way round median 44 m longest 74 m
DIGEST siege_tunnel t2 87c7f4cb6d56aaf5df98794db5b69bb8
LOOP siege_tunnel    t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 102 of 200, doors gone round 105 of 203, way round median 44 m longest 44 m
DIGEST siege_tunnel t4 f5333634de23de61532634c8facff1a4
LOOP siege_tunnel    t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 228 of 428, doors gone round 240 of 450, way round median 44 m longest 74 m
DIGEST smugglers_cove t1 e8c08604a01ffbd45f30e1c3ab740508
LOOP smugglers_cove  t1 { "hold": 9, "den": 3 } levels 12 (without a ring 3) rooms on a ring 41 of 110, doors gone round 48 of 114, way round median 45 m longest 99 m
DIGEST smugglers_cove t2 1aacbbcd27f1c326efc6630ab6b30e8c
LOOP smugglers_cove  t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 98 of 154, doors gone round 101 of 157, way round median 45 m longest 77 m
DIGEST smugglers_cove t4 c6518d357de490a375dcb483055e5b60
LOOP smugglers_cove  t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 221 of 411, doors gone round 263 of 458, way round median 45 m longest 78 m
DIGEST spire t1 9f45b1f3d1d183a4e32bb1ee44aca2c8
LOOP spire           t1 { "hold": 12 } levels 23 (without a ring 11) rooms on a ring 49 of 98, doors gone round 51 of 89, way round median 44 m longest 53 m
DIGEST spire t2 7aa491cce8d0c8fb60d52bd7ce57e113
LOOP spire           t2 { "hold": 12 } levels 17 (without a ring 4) rooms on a ring 52 of 69, doors gone round 52 of 65, way round median 44 m longest 53 m
DIGEST spire t4 f2191c97ac3b29f2735ac0c08cde7de8
LOOP spire           t4 { "delve": 12 } levels 96 (without a ring 71) rooms on a ring 105 of 382, doors gone round 113 of 319, way round median 44 m longest 53 m
DIGEST sunken_temple t1 2b0e34c6fe7aa5769727c71177ff26cf
LOOP sunken_temple   t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 54 of 124, doors gone round 55 of 125, way round median 44 m longest 74 m
DIGEST sunken_temple t2 79a4a33603d8dd60ceb97489847ea77a
LOOP sunken_temple   t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 110 of 186, doors gone round 110 of 188, way round median 44 m longest 74 m
DIGEST sunken_temple t4 70054bfb22a179bfb9bbdfbf1caa0e55
LOOP sunken_temple   t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 213 of 457, doors gone round 223 of 478, way round median 44 m longest 74 m
DIGEST vault_library t1 b6c17631cf11618bbe7e337683f573b5
LOOP vault_library   t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 59 of 126, doors gone round 65 of 133, way round median 43 m longest 100 m
DIGEST vault_library t2 0036b2665ffdf680ac5a1573cc685fc5
LOOP vault_library   t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 103 of 172, doors gone round 104 of 174, way round median 43 m longest 71 m
DIGEST vault_library t4 731ee227c917372e6635cf46124f99ab
LOOP vault_library   t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 233 of 421, doors gone round 259 of 456, way round median 43 m longest 110 m
DIGEST warren t1 3ff858d568b945f57dd146970207f7b7
LOOP warren          t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 63 of 128, doors gone round 68 of 135, way round median 44 m longest 74 m
DIGEST warren t2 b46ac82030294f4fe8e49b72ae598b26
LOOP warren          t2 { "hold": 12 } levels 24 (without a ring 4) rooms on a ring 92 of 156, doors gone round 96 of 157, way round median 44 m longest 76 m
DIGEST warren t4 0127ef2bdeffc24f0f06c0aa00185389
LOOP warren          t4 { "delve": 12 } levels 36 (without a ring 5) rooms on a ring 275 of 424, doors gone round 328 of 481, way round median 45 m longest 105 m
LOOP edge kinds { "open": 12892, "door": 2018, "secret": 1326, "lever_gate": 450, "oneway": 239, "crawl": 88, "bridge": 186, "flooded": 212, "collapse": 64 }
151 rows
```

**op_lint** (rc=0, 146 s)
```
78 passed in 19.73s
```

The loops lines of the last answer stand in RES_1224_013708_dungeons.md now: that part had not ended yet when you looked.

**A script error in the builder, found first: site_dungeon_builder.gd, `_skin_room`, the line `var ways: Array[PackedFloat32Array] = _arc_of(rm) if String(rm.shape) in ["round", "tower", "octagon"] else []`.** "Trying to assign an array of type "Array" to a variable of type "Array[PackedFloat32Array]"": the empty list of the `else` has no type, so in every room that comes to this line and is not round, tower or octagon `_skin_room` stops there and the rest of the room's skin is not laid. It came with 6536a63e5. A mend that works here: `var ways: Array[PackedFloat32Array] = []` and, on a line of its own, `if String(rm.shape) in [...]: ways = _arc_of(rm)`.
**Parts named REPAIRED_COPY run with that one mend in a local copy;** nothing of it is pushed. The runs as pushed were stopped once the error was seen (146 of them in test_site_kept alone), but for those that had ended.

There is no test_site_dungeon_walk, on this branch or any other. The walk (site_dungeon_walk.gd) is proved by test_site_dungeon_build, which was not asked for here; say so if you want it.

